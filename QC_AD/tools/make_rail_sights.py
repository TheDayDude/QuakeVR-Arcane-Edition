"""Build rail attachments with UV-mapped details from the existing weapon skins."""
import math
import importlib.util
from PIL import Image
from make_tome_model import ROOT, mdl, write_mesh


# Normalized crops from the shipped HD skins. All surface artwork comes from
# these three weapons, including the small red and blue emitter panels.
MATERIALS = [
    ("advr_base_nail", (.66,.01,.99,.095)),       # vented blue receiver
    ("advr_widowmaker", (.01,.25,.32,.335)),      # worn barrel band
    ("advr_widowmaker", (.73,.01,.99,.065)),      # machined silver edge
    ("advr_plasma", (.29,.025,.53,.095)),         # inset service panel
    ("advr_base_nail", (.005,.115,.204,.302)),    # brass ventilation plate
    ("advr_plasma", (.094,.184,.116,.206)),       # red indicator
    ("advr_plasma", (.718,.419,.734,.507)),       # blue energy strip
    ("advr_widowmaker", (.345,.65,.485,.775)),    # engraved receiver
]


def texture_atlas(kind, dest):
    materials = MATERIALS.copy()
    if kind == "scope":
        materials[0] = ("advr_widowmaker", (.012,.52,.138,.98))
    elif kind == "holo":
        materials[0] = ("advr_plasma", (.285,.373,.47,.44))
    elif kind == "launcher":
        materials[1] = ("advr_plasma", (.572,.62,.799,.722))
        materials[4] = ("advr_plasma", (.562,.215,.633,.403))
    atlas = Image.new("RGB", (512,256))
    glow = Image.new("RGB", atlas.size)
    for i,(name,box) in enumerate(materials):
        source = Image.open(dest / (name + ".mdl_0.png")).convert("RGB")
        crop = source.crop(tuple(round(v*source.size[k%2]) for k,v in enumerate(box)))
        patch = crop.resize((112,112), Image.Resampling.LANCZOS)
        # Edge padding prevents adjacent luminous tiles bleeding into metal.
        tile = patch.resize((128,128), Image.Resampling.NEAREST)
        tile.paste(patch,(8,8))
        for y in range(128):
            for x in range(128):
                if x<8 or x>=120 or y<8 or y>=120:
                    tile.putpixel((x,y),patch.getpixel((min(111,max(0,x-8)),min(111,max(0,y-8)))))
        at = ((i%4)*128,(i//4)*128)
        atlas.paste(tile,at)
        if i in (5,6):
            glow.paste(tile,at)
    spec = importlib.util.spec_from_file_location("qpal", ROOT/"Misc/quakevr/blender/addons/quakevr_models/qpal.py")
    qpal = importlib.util.module_from_spec(spec)
    spec.loader.exec_module(qpal)
    # Embed the same artwork as an indexed fallback. Only emitters use fullbrights.
    palette = Image.new("P",(1,1))
    palette.putpalette([c for rgb in qpal.PALETTE[:224]+[qpal.PALETTE[0]]*32 for c in rgb])
    indices = bytearray(atlas.quantize(palette=palette,dither=Image.Dither.NONE).tobytes())
    for material in (5,6):
        ox,oy=(material%4)*128,(material//4)*128
        cache={}
        for y in range(oy,oy+128):
            for x in range(ox,ox+128):
                rgb=atlas.getpixel((x,y))
                if rgb not in cache:
                    cache[rgb]=min(range(224,255),key=lambda j:sum((qpal.PALETTE[j][c]-rgb[c])**2 for c in range(3)))
                indices[y*512+x]=cache[rgb]
    return atlas,glow,bytes(indices)


def build(kind):
    dest = ROOT / "QC_AD/runtime/progs"
    model = mdl.Model((dest / "advr_base_shot.mdl").read_bytes())
    model.st, model.tris, points = [], [], []
    atlas, glow, indexed = texture_atlas(kind, dest)
    model.h[13:15] = list(atlas.size)
    model.skins = [[0, b"", [indexed]]]

    def uv(material, u, v):
        # Eight 128px tiles, with replicated gutters for mip filtering.
        return (0, (material % 4)*128 + 8 + round(u*111),
                   (material // 4)*128 + 8 + round(v*111))

    def quad(corners, material, coords=((0,0),(1,0),(1,1),(0,1))):
        first = len(points)
        points.extend(corners)
        model.st.extend(uv(material, u, v) for u,v in coords)
        model.tris.extend(((1,first,first+1,first+2),(1,first,first+2,first+3)))

    def block(x0, x1, y0, y1, z0, z1, material):
        corners = [(x,y,z) for z in (z0,z1)
                   for x,y in ((x0,y0),(x1,y0),(x1,y1),(x0,y1))]
        for face in ((0,1,2,3), (7,6,5,4), (4,5,1,0), (5,6,2,1),
                     (6,7,3,2), (7,4,0,3)):
            quad([corners[i] for i in face], material)

    block(-.65,.65,-.52,.52,0,.25,1)
    for sign in (-1,1):
        y = sign*.46
        block(-.65,.65,y-.10,y+.10,-.13,.10,2)
    if kind == "laser":
        block(-1.27,1.23,-.43,.43,.25,1.03,0)
        for x in (-1.12,-.91,-.70,.78,1.05):
            block(x,x+.10,-.47,.47,.23,1.06,2)
        block(1.21,1.30,-.32,.32,.38,.91,3)
        block(1.30,1.33,-.14,.14,.52,.78,5)
        block(-.42,.35,-.27,.27,1.02,1.13,4)
    elif kind == "reflex":
        block(-.97,.91,-.87,.87,.25,.61,0)
        block(-.90,-.45,-.55,.55,.61,.79,1)
        for y in (-.79,.79):
            block(.29,.6,y-.09,y+.09,.61,1.87,2)
        block(.29,.6,-.88,.88,1.74,1.89,1)
    elif kind == "scope":
        # Continuous annular shell: leave a clear bore through both stepped bells.
        profile = [(-2.15,.72),(-2.15,.94),(-1.58,.94),(-1.35,.73),
                   (1.02,.73),(1.44,1.02),(2.15,1.02),(2.15,.84)]
        segments = 24
        def ring_point(row, col):
            x, radius = profile[row % len(profile)]
            angle = math.tau*col/segments
            return (x, radius*math.cos(angle), 1.48+radius*math.sin(angle))
        for j in range(len(profile)):
            material = 2 if j in (1,5,6) else 0
            for i in range(segments):
                # Six segments per panel keep the source metal readable around the tube.
                u0, u1 = (i % 6)/6, (i % 6+1)/6
                quad([ring_point(j,i),ring_point(j+1,i),ring_point(j+1,i+1),ring_point(j,i+1)],
                     material, ((u0,0),(u0,1),(u1,1),(u1,0)))
        for x in (-.62,.62):
            block(x-.17,x+.17,-.42,.42,.24,.91,2)
        block(-.29,.29,-.27,.27,2.16,2.40,1)
    elif kind == "holo":
        block(-1.12,1.12,-.62,.62,.25,.58,0)
        block(-.78,.66,-.39,.39,.58,.70,2)
        for side in (-1,1):
            y=side*.53
            block(-.49,.78,y-.12,y+.12,.57,.92,1)
            block(.20,.72,y-.10,y+.10,.91,1.08,6)
            block(-.86,-.65,y-.10,y+.10,.58,.76,6)
        block(.21,.70,-.29,.29,.70,.79,6)
    elif kind == "launcher":
        block(-1.36,1.36,-.46,.46,.25,.98,1)
        for x in (-1.22,-.70,-.18,.34,.86):
            block(x,x+.22,-.54,.54,.32,1.06,4)
            block(x+.05,x+.17,-.24,.24,1.06,1.10,6)
        block(1.31,1.56,-.41,.41,.36,.94,3)
        block(1.56,1.60,-.22,.22,.49,.81,6)
    write_mesh(model, points)
    model.frames.append(model.frames[0])
    name = "advr_rail_" + kind + ".mdl"
    (dest / name).write_bytes(model.to_bytes())
    atlas.save(dest / (name + "_0.png"))
    glow.save(dest / (name + "_0_glow.png"))


if __name__ == "__main__":
    for name in ("reflex", "laser", "scope", "holo", "launcher"):
        build(name)
