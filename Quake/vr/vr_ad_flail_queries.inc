bool flailHead(int client, int hand, glm::vec3& pos, glm::quat& rot, glm::vec3& anchor)
{
    using namespace adflail;
    if(!world || client < 1 || client > MAX_SCOREBOARD || hand < 0 || hand > 1 || !sameWorld(flails.world, world->id))
    {
        return false;
    }
    const Head& h = flails.heads[client][hand];
    if(B3_IS_NULL(h.head) || !b3Body_IsValid(h.head))
    {
        return false;
    }
    pos = h.pos;
    rot = h.rot;
    anchor = h.anchorAt;
    return true;
}

bool flailHeadAt(int client, int hand, double time, glm::vec3& off, glm::quat& rot)
{
    using namespace adflail;
    if(!world || client < 1 || client > MAX_SCOREBOARD || hand < 0 || hand > 1 || !sameWorld(flails.world, world->id))
    {
        return false;
    }
    const Head& h = flails.heads[client][hand];
    if(B3_IS_NULL(h.head) || !b3Body_IsValid(h.head))
    {
        return false;
    }
    // The samples newest first; the two about `time` (none newer: the newest; none older: the oldest).
    const Head::Sample* s[3];
    int n = 0;
    for(int k = 0; k < 3; k++)
    {
        const Head::Sample& one = h.samples[(h.newest + 3 - k) % 3];
        if(one.time < 0.0 || (n > 0 && one.time >= s[n - 1]->time))
        {
            break;
        }
        s[n++] = &one;
    }
    if(n == 0)
    {
        return false;
    }
    const Head::Sample* a = s[0];
    const Head::Sample* b = s[0];
    for(int k = 1; k < n && time < a->time; k++)
    {
        b = a;
        a = s[k];
    }
    const double span = b->time - a->time;
    const float t = span > 1e-6 ? static_cast<float>(za::clamp((time - a->time) / span, 0.0, 1.0)) : 1.f;
    off = glm::mix(a->off, b->off, t);
    rot = glm::slerp(a->rot, b->rot, t);
    return true;
}
