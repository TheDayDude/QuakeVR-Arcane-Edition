// Reuse the Pyro's animated flame sprite and Arcane Edition's burn status.
void() ADVR_FlamethrowerTouch = {
    if(other==self.owner || other.solid==SOLID_TRIGGER)return;
    if(other.takedamage && other.health>0 && !ADVR_FireWet(other)) {
        T_Damage(other,self,self.owner,4,DAMARMOR);
        ADVR_Ignite(other,self.owner);
    }
    remove(self);
};

void() ADVR_FlamethrowerThink = {
    if(pointcontents(self.origin)<=CONTENT_WATER){remove(self);return;}
    pyroflame_think();
};

void(float h, float pressed) ADVR_FlamethrowerFire = {
    local entity r,flame;
    local vector at,muzzle,forward,aim;
    r=ADVR_Hand(h);
    if(!pressed || r.wi_clip<1 || time<r.advr_cooldown || ADVR_FireWet(self))return;
    r.advr_cooldown=time+0.1;
    if(h)aim=self.shotrot;else aim=self.offshotrot;
    makevectors(aim);
    forward=v_forward;
    at=ADVR_Pos(h);
    muzzle=at+forward*22;
    traceline(self.origin+self.view_ofs,muzzle,TRUE,self);
    if(trace_fraction<1 || pointcontents(muzzle)<=CONTENT_WATER)return;

    r.wi_clip=r.wi_clip-1;
    flame=spawn();
    flame.classname="advr_flamethrower_flame";
    flame.owner=self;
    flame.movetype=MOVETYPE_FLYMISSILE;
    flame.solid=SOLID_BBOX;
    flame.movedir=forward*480;
    flame.velocity=flame.movedir+v_right*crandom()*24+v_up*crandom()*24;
    flame.think=ADVR_FlamethrowerThink;
    flame.nextthink=time+0.07;
    flame.touch=ADVR_FlamethrowerTouch;
    setmodel(flame,SBURST_FLAME);
    setsize(flame,'-2 -2 -2','2 2 2');
    setorigin(flame,muzzle);
    haptic(h,0,0.07,60,0.25);
};

void(float h) ADVR_FlamethrowerAudio = {
    local entity r;
    local float active,channel;
    r=ADVR_Hand(h);
    active=r.advr_kind==ADVR_FLAMETHROWER && r.wi_clip>=1 && self.health>0 &&
        !intermission_running && !cinematic_running && !self.advr_fg_rearm[h] &&
        !ADVR_FireWet(self) && ((h && self.button0) || (!h && self.button3));
    channel=CHAN_WEAPON;
    if(!h)channel=CHAN_BODY;
    if(active && !self.advr_flame_audio[h])sound(self,channel,"enforcer/pyro_flameon.wav",1,ATTN_NORM);
    // Stop the firing loop silently when the trigger is released.
    if(!active && self.advr_flame_audio[h])sound(self,channel,"misc/null.wav",1,ATTN_NORM);
    self.advr_flame_audio[h]=active;
};

