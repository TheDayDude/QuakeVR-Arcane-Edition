// Death Sergeant flail rendering, adapted from QuakeVR next (GPL-2.0).
#pragma once
#include "vr_coil.hpp"
#include "vr_hands.hpp"
namespace qvr::flail
{
[[nodiscard]] coil::Style chainStyle();
// Called after the held weapon transforms have been resolved.
void frame(const hands::State& s);
void drawOpaque();
}
