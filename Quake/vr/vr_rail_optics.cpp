#include "vr_rail_optics.hpp"
#include "vr_gfx.hpp"
#include "vr_haze.hpp"
#include "vr_hands.hpp"
#include "vr_trace.hpp"
#include "vr_rails.hpp"
#include "vr_weapons.hpp"
#include "vr_weaponfx.hpp"
#include <cstring>
#include <cmath>

namespace qvr::railoptics
{
enum class Optic { None, Laser, Reflex, Scope, Holo, Launcher };

static Optic opticModel(const qmodel_t* model)
{
    if(!model || std::strncmp(model->name, "progs/advr_rail_", 16)) return Optic::None;
    const char* name = model->name + 16;
    if(!std::strcmp(name,"laser.mdl")) return Optic::Laser;
    if(!std::strcmp(name,"reflex.mdl")) return Optic::Reflex;
    if(!std::strcmp(name,"scope.mdl")) return Optic::Scope;
    if(!std::strcmp(name,"holo.mdl")) return Optic::Holo;
    if(!std::strcmp(name,"launcher.mdl")) return Optic::Launcher;
    return Optic::None;
}

// QC owns pickup and attachment state. Use the current rendered weapon pose
// between server ticks so the optic stays seated during recoil and wrist turns.
void align()
{
    if(!sv.active || cls.state != ca_connected || cls.signon != SIGNONS) return;
    for(int i = 0; i < cl_numvisedicts; ++i)
    {
        entity_t& e = *cl_visedicts[i];
        if(opticModel(e.model) == Optic::None || &e < cl_entities || &e >= cl_entities + cl.num_entities) continue;
        const int number = static_cast<int>(&e-cl_entities);
        if(number >= sv.qcvm.num_edicts) continue;
        qcvm_t* previous;
        PR_PushQCVM(&sv.qcvm, &previous);
        edict_t* serverSight = EDICT_NUM(number);
        const auto* parent = GetEdictFieldValueByName(serverSight, "advr_sight_record");
        const auto* offset = GetEdictFieldValueByName(serverSight, "advr_slide");
        const view::ViewEntity* held = nullptr;
        const entity_t* gun = nullptr;
        if(!serverSight->free && parent && parent->edict && offset)
        {
            for(int h = 0; h < 2; ++h)
            {
                const auto* hand = GetEdictFieldValueByName(EDICT_NUM(1), h ? "advr_main" : "advr_off");
                if(hand && hand->edict == parent->edict)
                {
                    held = view::heldWeapon(h);
                    if(held && held->visible) gun = &held->ent;
                    break;
                }
            }
            if(!gun)
            {
                const auto* ground = GetEdictFieldValueByName(serverSight, "advr_sight_ground");
                const int n = ground ? NUM_FOR_EDICT(PROG_TO_EDICT(ground->edict)) : 0;
                if(n > 0 && n < cl.num_entities) gun = &cl_entities[n];
            }
        }
        if(const auto* rail = gun ? rails::find(gun->model) : nullptr)
        {
            const auto pos = rails::pose(*gun, held && held->mirrored, held != nullptr, *rail, offset->_float, false);
            const auto ang = rails::pose(*gun, held && held->mirrored, held != nullptr, *rail, offset->_float, true);
            for(int j = 0; j < 3; ++j) { e.origin[j] = pos[j]; e.angles[j] = ang[j]; }
        }
        PR_PopQCVM(previous);
    }
}

// The body and aperture share the interpolated network entity transform.
// Frame one is the mounted model. Loose items and previews use frame zero.
static void dot(glm::vec3 pos, glm::vec3 side, glm::vec3 up, float radius)
{
    gfx::Vertex vertices[36];
    gfx::State state;
    state.blend = gfx::Blend::Additive;
    // Soft red halo and a hot centre remain legible against bright surfaces.
    for(int layer = 0; layer < 2; ++layer)
    {
        state.blend = layer == 0 ? gfx::Blend::Additive : gfx::Blend::Alpha;
        const float size = radius * (layer == 0 ? 2.2f : 1.f);
        const glm::vec4 center = layer == 0 ? glm::vec4{1.f,.04f,.01f,.65f}
                                          : glm::vec4{1.f,.65f,.40f,1.f};
        const glm::vec4 edge = layer == 0 ? glm::vec4{1.f,.01f,0.f,0.f}
                                        : glm::vec4{1.f,.12f,.03f,.9f};
        for(int i = 0; i < 12; ++i)
        {
            const auto rim = [&](int j) {
                const float a = j * 6.2831853f / 12;
                return pos + size * (side * std::cos(a) + up * std::sin(a));
            };
            vertices[i*3] = {pos, {}, center};
            vertices[i*3+1] = {rim(i), {}, edge};
            vertices[i*3+2] = {rim(i+1), {}, edge};
        }
        gfx::draw(vertices, gfx::sceneViewProjection(), state);
    }
}

// Put each crosshair stroke in the sight's own plane, including roll.
static void stroke(glm::vec3 a, glm::vec3 b, glm::vec3 halfWidth, glm::vec4 color)
{
    const gfx::Vertex quad[] = {
        {a-halfWidth,{},color},{b-halfWidth,{},color},{b+halfWidth,{},color},
        {a-halfWidth,{},color},{b+halfWidth,{},color},{a+halfWidth,{},color}
    };
    gfx::draw(quad,gfx::sceneViewProjection(),gfx::State{});
}

static void crosshair(glm::vec3 center, glm::vec3 r, glm::vec3 u, float gap,
                      float radius, float width, glm::vec4 color)
{
    for(float sign : {-1.f,1.f})
    {
        stroke(center+sign*gap*r,center+sign*radius*r,width*u,color);
        stroke(center+sign*gap*u,center+sign*radius*u,width*r,color);
    }
}

static void hologram(glm::vec3 center, glm::vec3 r, glm::vec3 u, float scale)
{
    const glm::vec4 cyan{.14f,1.f,.94f,.96f};
    crosshair(center,r,u,.13f*scale,.65f*scale,.026f*scale,cyan);
    // Four broken arcs surround the fine point projected above the emitter.
    gfx::Vertex arcs[4*8*6];
    int count=0;
    for(int quadrant=0;quadrant<4;++quadrant)
    {
        for(int i=0;i<8;++i)
        {
            const auto ray = [&](int step) {
                const float angle=glm::radians(90.f*quadrant+14.f+62.f*step/8.f);
                return (r*std::cos(angle)+u*std::sin(angle))*scale;
            };
            const auto a=ray(i), b=ray(i+1);
            for(auto off : {a*.39f,b*.39f,b*.43f,a*.39f,b*.43f,a*.43f})
                arcs[count++]={center+off,{},cyan};
        }
    }
    gfx::draw(arcs,gfx::sceneViewProjection(),gfx::State{});
    stroke(center-.037f*r*scale,center+.037f*r*scale,.037f*u*scale,cyan);
}

static void scope(glm::vec3 lens, glm::vec3 eye, glm::vec3 f, glm::vec3 r, glm::vec3 u, float scale)
{
    const float depth=glm::dot(lens-eye,f);
    if(depth<.18f*scale || depth>55.f*scale) return;
    const auto axis=eye+depth*f;
    if(glm::distance(axis,lens)>.62f*scale) return;

    const auto vp=gfx::sceneViewProjection();
    const auto project=[&](glm::vec3 p, glm::vec2& uv) {
        const auto clip=vp*glm::vec4{p,1.f};
        if(clip.w<=.01f) return false;
        uv=.5f+.5f*glm::vec2(clip)/clip.w;
        return true;
    };
    glm::vec2 axisUV;
    if(!project(axis,axisUV)) return;
    glm::vec2 lo{1.f},hi{0.f};
    constexpr int sides=32;
    gfx::Vertex fan[sides*3];
    for(int i=0;i<sides;++i)
    {
        const auto rim=[&](int j) {
            const float angle=j*6.2831853f/sides;
            return lens+(.72f*scale)*(r*std::cos(angle)+u*std::sin(angle));
        };
        int index=i*3;
        for(auto pos : {lens,rim(i),rim(i+1)})
        {
            glm::vec2 uv;
            if(!project(pos,uv)) return;
            // Half the scene's angular image extent fills the entire eyepiece.
            uv=glm::mix(axisUV,uv,.5f);
            lo=glm::min(lo,uv); hi=glm::max(hi,uv);
            fan[index++]={pos,uv,{1.f,1.f,1.f,1.f}};
        }
    }
    const auto texture=haze::copySceneRegion(lo.x,lo.y,hi.x,hi.y);
    if(!texture) return;
    gfx::State state;
    state.shade=gfx::Shade::Texture; state.blend=gfx::Blend::Opaque;
    gfx::draw(fan,vp,state,texture);
    const float remaining=.72f*scale-glm::distance(lens,axis);
    crosshair(axis-.006f*scale*f,r,u,.016f*scale,glm::min(.35f*scale,remaining),
              .012f*scale,{.065f,.055f,.04f,1.f});
}

// Resolve the same muzzle, calibrated shot angles and recoil used by the VR move.
static glm::vec3 shotTarget(const entity_t& sight, glm::vec3 fallback)
{
    if(!sv.active || cls.state != ca_connected || cls.signon != SIGNONS ||
       &sight < cl_entities || &sight >= cl_entities + cl.num_entities) return fallback;
    const int number = static_cast<int>(&sight-cl_entities);
    if(number >= sv.qcvm.num_edicts) return fallback;
    qcvm_t* previous;
    PR_PushQCVM(&sv.qcvm, &previous);
    const auto* parent = GetEdictFieldValueByName(EDICT_NUM(number), "advr_sight_record");
    int hand = -1;
    for(int h = 0; parent && parent->edict && h < 2; ++h)
    {
        const auto* record = GetEdictFieldValueByName(EDICT_NUM(1), h ? "advr_main" : "advr_off");
        if(record && record->edict == parent->edict) hand = h;
    }
    PR_PopQCVM(previous);
    view::WeaponMount mount;
    if(hand < 0 || !view::weaponMount(hand, mount)) return fallback;
    const auto& handsNow = hands::current();
    const auto angles = weapons::shotAngles(handsNow.rot[hand], weapons::heldSlot(hand), hand == 0)
                        + weaponfx::aimOffset(hand);
    const auto muzzle = handsNow.muzzleValid[hand] ? handsNow.muzzle[hand] : mount.muzzle;
    const auto end = muzzle + hands::forward(angles)*8192.f;
    auto hit = worldtrace::move(muzzle, {}, {}, end, MOVE_NORMAL);
    if(!hit) hit.emplace(worldtrace::world(muzzle, end));
    return hit->startsolid ? end : worldtrace::endPos(*hit);
}

void draw()
{
    glm::vec3 eye, right, up;
    gfx::sceneCamera(eye, right, up);
    for(int i = 0; i < cl_numvisedicts; ++i)
    {
        const entity_t& e = *cl_visedicts[i];
        if(e.frame != 1 || !e.model) continue;
        const Optic optic=opticModel(e.model);
        if(optic==Optic::None || optic==Optic::Launcher) continue;
        glm::vec3 f, r, u;
        hands::angleVectors({-e.angles[0], e.angles[1], e.angles[2]}, f, r, u);
        const glm::vec3 origin{e.origin[0], e.origin[1], e.origin[2]};
        const float scale = ENTSCALE_DECODE(e.scale);
        if(optic==Optic::Laser)
        {
            const auto start = origin + (1.35f*f + .65f*u) * scale;
            const auto end = start + f*8192.f;
            auto hit = worldtrace::move(start, {}, {}, end, MOVE_NORMAL);
            if(!hit) hit.emplace(worldtrace::world(start, end));
            if(hit->fraction < 1.f && !hit->startsolid)
            {
                const auto point = worldtrace::endPos(*hit) + .08f*worldtrace::normal(*hit);
                const float radius = glm::max(.32f*scale, glm::distance(eye,point)*.0012f);
                dot(point, right, up, radius);
            }
        }
        else if(optic==Optic::Scope)
            scope(origin+scale*(1.48f*u-2.155f*f),eye,f,r,u,scale);
        else if(optic==Optic::Holo)
        {
            const auto center = origin+scale*(1.65f*u+.45f*f);
            const auto target = shotTarget(e,origin+f*8192.f);
            const auto sightline = target-eye;
            const float depth = glm::dot(center-eye,f);
            const float forward = glm::dot(sightline,f);
            if(depth <= 0.f || forward <= depth) continue;
            // Project the actual shot destination onto the hologram's plane.
            const auto point = eye+sightline*(depth/forward);
            const auto offset = point-center;
            if(std::abs(glm::dot(offset,r)) < 1.1f*scale &&
               std::abs(glm::dot(offset,u)) < .85f*scale)
                hologram(point,r,u,scale);
        }
        else
        {
            const auto center = origin + (f*.45f + u*1.18f) * scale;
            const float depth = glm::dot(center-eye, f);
            if(depth <= 0) continue;
            const auto point = eye + depth*f;
            const auto offset = point-center;
            if(std::abs(glm::dot(offset,r)) < .70f*scale && std::abs(glm::dot(offset,u)) < .55f*scale)
                dot(point, right, up, glm::clamp(depth*.0018f, .025f*scale, .09f*scale));
        }
    }
}
}

