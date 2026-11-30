"""Recolor AD's health flask blue without changing its mesh or animation.

Usage: python QC_AD/tools/make_mana_potion.py GAME/ad GAME/id1
"""
from pathlib import Path
import sys
from make_tome_model import asset, mdl


def build(ad, id1):
    model = mdl.Model(asset(ad, 'progs/health_25.mdl'))
    palette = asset(id1, 'gfx/palette.lmp')
    colors = [tuple(palette[i:i + 3]) for i in range(0, 768, 3)]
    table = list(range(256))
    for i, (red, green, blue) in enumerate(colors):
        if red > green * 1.25 and red > blue * 1.25:
            target = (blue, green, red)
            # Avoid Quake's fullbright palette entries.
            table[i] = min(range(224), key=lambda j: sum(
                (colors[j][k] - target[k]) ** 2 for k in range(3)))
    for skin in model.skins:
        skin[2][:] = [bytes(table[pixel] for pixel in frame) for frame in skin[2]]
    output = Path(__file__).resolve().parents[1] / 'runtime/progs/advr_mana_potion.mdl'
    output.write_bytes(model.to_bytes())
    return output


if __name__ == '__main__':
    print(build(*map(Path, sys.argv[1:3])))
