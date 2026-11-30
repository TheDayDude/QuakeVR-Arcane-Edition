// Base-six digits 1..5 are outward spells in loading order, oldest digit first.
float(entity launcher) ADVR_LauncherCount = {
    local float queue,n;
    queue=launcher.advr_spell_queue;
    while(queue>0){queue=floor(queue/6);n=n+1;}
    return n;
};

// The queue and an eleven-bit rail position fit exactly in a spawn parameter.
float(entity r) ADVR_LauncherPack = {
    local entity p;p=r.advr_mounted[4];
    if(!p)return 0;
    return p.advr_spell_queue*2048+1+rint(p.advr_slide*2046);
};
void(entity r,float packed) ADVR_LauncherRestore = {
    local entity p;
    if(!r || !packed)return;
    p=spawn();p.classname="advr_rail_sight";p.advr_kind=5;
    p.advr_sight_record=r;r.advr_mounted[4]=p;
    p.advr_slide=(mod(packed,2048)-1)/2046;p.advr_spell_queue=floor(packed/2048);
    p.frame=1;p.scale=max(.1,cvar("vr_world_scale"));
};

float(float hand) ADVR_LauncherButton = {
    local entity launcher;local float spell;local vector at,dir,end;
    launcher=ADVR_Hand(hand).advr_mounted[4];
    if(!launcher || !ADVR_Tracked() || self.health<=0)return 0;
    if(!launcher.advr_spell_queue){sprint(self,"Spell Launcher empty.\n");return 0;}
    if(hand){at=self.muzzlepos;makevectors(self.shotrot);}
    else {at=self.offmuzzlepos;makevectors(self.offshotrot);}
    dir=v_forward;
    traceline(ADVR_Head(self),at,TRUE,self);
    if(trace_fraction<1 || pointcontents(at)==CONTENT_SOLID)return 0;
    traceline(at,at+dir*5,TRUE,self);
    if(trace_fraction<1 || pointcontents(trace_endpos)==CONTENT_SOLID)return 0;
    at=trace_endpos;spell=mod(launcher.advr_spell_queue,6);
    if(spell==2){
        end=ADVR_BeamLine(launcher,at,dir,hand);
        self.advr_lightning_cast=1;
        PlayerLightningDamage(at,end+dir*4,self,60*ADVR_MagicMultiplier());
        self.advr_lightning_cast=0;
    }else{
        newmis=world;
        if(spell==1)Launch_Missile(at,dir,'0 0 0',CT_PROJ_FIRETOP,550);
        else if(spell==3)ADVR_FrostLaunch(at,dir);
        else if(spell==4)ADVR_AcidLaunch(at,dir);
        else if(spell==5)ADVR_VoidLaunch(at,dir,dir);
        if(!newmis)return 0;
        newmis.advr_fireball=spell==1;newmis.advr_magic_damage=ADVR_MagicMultiplier();
        newmis.poisonous=0;setsize(newmis,'-4 -4 -4','4 4 4');
    }
    launcher.advr_spell_queue=floor(launcher.advr_spell_queue/6);
    haptic(hand,0,.10,100,.65);
    sound(self,CHAN_WEAPON,"skullwiz/attack.wav",.8,ATTN_NORM);
    sprint(self,sprintf("Spell Launcher: %g/5.\n",ADVR_LauncherCount(launcher)));
    return 1;
};
