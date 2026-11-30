#pragma once
#include "vr_render.hpp"
#include "vr_hands.hpp"
#include <cstring>

namespace qvr::rails
{
struct Rail
{
    const char* model;
    glm::vec3 torch;
    float rear, front;
};

// Top of the fixed receiver in unscaled alias-model coordinates (+X forward).
inline const Rail* find(const qmodel_t* model)
{
    static constexpr Rail rails[] = {
        {"progs/advr_base_shot.mdl", {10.5f, -.02f, -.5115f}, 6.24f, 15.05f},
        {"progs/advr_widowmaker.mdl", {5.5f, -.02f, 2.5712f}, 1.1f, 9.87f},
        {"progs/advr_base_nail.mdl", {3.f, -.02f, 1.7953f}, 1.99f, 5.4f},
        {"progs/advr_base_nail2.mdl", {5.3f, -.02f, 2.4462f}, 2.06f, 10.63f},
        {"progs/advr_plasma.mdl", {9.5f, -.02f, .8638f}, 6.34f, 13.23f},
    };
    if(model)
        for(const auto& rail : rails)
            if(!std::strcmp(model->name, rail.model)) return &rail;
    return nullptr;
}

// Transform the two contacts with the exact alias matrix, including a loose
// weapon's network scale and a held weapon's hand mirror.
inline glm::vec3 pose(const entity_t& gun, bool mirrored, bool held, const Rail& rail, float slide, bool angles)
{
    float m[16];
    render::entityMatrix(gun, mirrored, held ? ENTSCALE_DEFAULT : gun.scale, {}, m);
    const glm::vec3 forward{m[0],m[1],m[2]}, left{m[4],m[5],m[6]}, up{m[8],m[9],m[10]};
    if(angles)
    {
        auto a = hands::anglesFromVectors(glm::normalize(forward), glm::normalize(up));
        a.x = -a.x;
        return a;
    }
    const auto* hdr = static_cast<const aliashdr_t*>(Mod_Extradata(gun.model));
    return glm::vec3{m[12],m[13],m[14]} +
        forward*((glm::mix(rail.rear, rail.front, slide)-hdr->scale_origin[0])/hdr->scale[0]) +
        left*((rail.torch.y-hdr->scale_origin[1])/hdr->scale[1]) +
        up*((rail.torch.z-hdr->scale_origin[2])/hdr->scale[2]);
}
}
