// Selective port of QuakeVR immersive reloading (76e28be1), adapted to AD's
// total-including-clips accounting. A physical round is NEVER part of that total.
// Insert/refund adds its count back; extraction/ejection removes it immediately.
float(entity r) ADVR_ManualType = {
    if(!r || ADVR_IsTome(r) || (r.advr_kind==ADVR_SAW || r.advr_kind==ADVR_FLAMETHROWER))return 0;
    if(r.advr_kind==ADVR_CROSSBOW)return 5;
    return ADVR_AmmoType(r.advr_weapon);
};
float(entity r) ADVR_ManualSsg = {return r && r.advr_weapon==IT_SUPER_SHOTGUN && !r.advr_kind && cvar("vr_reload_mode")==3;};
float(entity r) ADVR_ManualMagazine = {return r.advr_kind==ADVR_WIDOWMAKER || ADVR_ManualType(r)==2 || ADVR_ManualType(r)==4;};
vector(float h) ADVR_ManualPort = {if(h)return self.loadportpos;return self.offloadportpos;};
void() ADVR_ManualPrecache = {
    precache_model("progs/advr_reload_hand.mdl");
    precache_model(MODEL_PROJ_NG);
    precache_model("progs/advr_charge_handle.mdl");
    precache_sound("vr/bolt_pull.wav");precache_sound("vr/bolt_release.wav");
    precache_model("progs/advr_base_mag_nail.mdl");precache_model("progs/advr_base_mag_nail2.mdl");precache_model("progs/advr_base_mag_light.mdl");
    precache_model("progs/advr_mag_shell.mdl");precache_model("progs/vr_shell.mdl");
    precache_sound("vr/reload_ssg_open.wav");precache_sound("vr/reload_ssg_close.wav");precache_sound("vr/reload_ssg_eject.wav");
    precache_model("progs/vr_shell_live.mdl");precache_model("progs/vr_shell_pair.mdl");
    precache_model("progs/vr_mag_nail.mdl");precache_model("progs/vr_mag_snail.mdl");
    precache_model("progs/vr_mag_light.mdl");precache_model("progs/vr_round_rocket.mdl");
    precache_model("progs/vrpouch_ammo.mdl");precache_model("progs/grenade.mdl");
    precache_model("progs/advr_reload_bolt.mdl");
    precache_model("progs/advr_handgrenade.mdl");
    precache_sound("vr/grenade_pin.wav");precache_sound("vr/grenade_fuse.wav");precache_sound("vr/grenade_tick.wav");precache_sound("vr/grenade_pouch.wav");
    precache_sound("vr/reload_shell_in.wav");precache_sound("vr/reload_pouch.wav");
    precache_sound("vr/reload_mag_out.wav");precache_sound("vr/reload_mag_in.wav");
    precache_sound("gunclick.wav");precache_sound("vr/reload_full.wav");precache_sound("vr/reload_empty.wav");
};
void(entity p) ADVR_ManualModel = {
    if(p.advr_round_kind==ADVR_WIDOWMAKER)setmodel(p,"progs/advr_mag_shell.mdl");
    else if(p.advr_round_type==1){
        if(p.advr_round_count>1)setmodel(p,"progs/vr_shell_pair.mdl");
        else setmodel(p,"progs/vr_shell_live.mdl");
    }else if(p.advr_round_type==ADVR_LOOSE_NAIL)setmodel(p,MODEL_PROJ_NG);
    else if(p.advr_round_type==2){
        if(p.advr_round_weapon==IT_SUPER_NAILGUN)setmodel(p,"progs/advr_base_mag_nail2.mdl");
        else setmodel(p,"progs/advr_base_mag_nail.mdl");
    }else if(p.advr_round_type==4){if(p.advr_round_kind==ADVR_PLASMA)setmodel(p,"progs/vr_mag_light.mdl");else setmodel(p,"progs/advr_base_mag_light.mdl");}
    else if(p.advr_round_type==5)setmodel(p,"progs/advr_reload_bolt.mdl");
    else if(p.advr_round_weapon==IT_ROCKET_LAUNCHER)setmodel(p,"progs/vr_round_rocket.mdl");
    else setmodel(p,"progs/advr_handgrenade.mdl");
    setsize(p,'-2 -2 -2','2 2 2');
};
void() ADVR_ManualThink = {
    if(self.advr_round_holder || self.advr_grenade)return;
    if(time>=self.advr_round_expire){remove(self);return;}
    self.nextthink=time+1;
};
entity(entity r,float n) ADVR_ManualProp = {
    local entity p,e,old;local float count;
    // Bound abandoned props without ever deleting something held or force-pulled.
    e=find(world,classname,"advr_reload_round");
    while(e){if(!e.advr_round_holder && !e.fg_state && !e.advr_grenade_fuse){count=count+1;if(!old || e.advr_round_expire<old.advr_round_expire)old=e;}e=find(e,classname,"advr_reload_round");}
    if(count>=48 && old)remove(old);
    p=spawn();p.classname="advr_reload_round";p.advr_round_count=n;
    p.advr_round_kind=r.advr_kind;
    p.advr_round_type=ADVR_ManualType(r);p.advr_round_weapon=r.advr_weapon;
    p.advr_round_expire=time+180;p.think=ADVR_ManualThink;p.nextthink=time+1;
    p.movetype=MOVETYPE_BOUNCE;p.solid=SOLID_BBOX;p.vr_rigid=1;p.gravity=1;
    ADVR_ManualModel(p);
    if(p.advr_round_type==3 && p.advr_round_weapon==IT_GRENADE_LAUNCHER)ADVR_GrenadeSetup(p,0);
    return p;
};
void(entity p,float h) ADVR_ManualCatch = {
    if(!p || !p.modelindex || p.state==STATE_DISABLED || p.classname!="advr_reload_round")return;
    if(self.health<=0 || self.advr_elder_until>time || (self.advr_magic_book && self.advr_magic_hand==h))return;
    if(ADVR_Hand(h) || ADVR_HandBusy(h) || p.advr_round_holder)return;
    self.advr_round[h]=p;self.advr_round_grip[h]=ADVR_Grip(h);p.advr_round_holder=self;p.owner=self;
    p.movetype=MOVETYPE_NONE;p.solid=SOLID_NOT;p.vr_rigid=0;
    p.velocity=p.avelocity=p.vr_spin='0 0 0';p.nextthink=0;
    setorigin(p,ADVR_Pos(h));p.angles=ADVR_Angles(h);p.angles_x=-p.angles_x;
    if(p.advr_grenade)ADVR_GrenadeCaught(p,h);
    haptic(h,0,0.05,70,0.35);
};
void(float h,float refund) ADVR_ManualRelease = {
    local entity p;local vector vel;
    p=self.advr_round[h];if(!p)return;
    self.advr_round[h]=world;self.advr_round_guard[h]=time+0.2;
    p.advr_round_holder=world;
    if(p.advr_grenade_fuse>0)refund=0;
    if(refund)refund=ADVR_AmmoStore(p);
    if(refund){
        if(p.advr_round_type==5)self.advr_bolts=self.advr_bolts+p.advr_round_count;
        else ADVR_SetAmmo(p.advr_round_weapon,ADVR_Ammo(p.advr_round_weapon)+p.advr_round_count);
        remove(p);return;
    }
    p.movetype=MOVETYPE_BOUNCE;p.solid=SOLID_BBOX;p.vr_rigid=1;
    p.advr_round_expire=time+180;p.advr_cooldown=time+0.3;
    if(h){vel=self.handthrowvel;p.vr_spin=self.handavel;}else{vel=self.offhandthrowvel;p.vr_spin=self.offhandavel;}
    p.velocity=vel*26.246719*max(0.01,cvar("vr_world_scale"));p.avelocity=p.vr_spin*57.29578;
    p.think=ADVR_ManualThink;p.nextthink=time+1;setorigin(p,p.origin);
    if(p.advr_grenade)ADVR_GrenadeReleased(p);
};
void() ADVR_ManualRefund = {
    self.advr_mag_pull_record[0]=self.advr_mag_pull_record[1]=world;
    ADVR_ManualRelease(0,1);ADVR_ManualRelease(1,1);
};
// Tome selection describes a package without allocating a loaded weapon record.
void(entity r) ADVR_PouchDescriptor = {
    local float k;k=self.advr_pouch_selection;
    r.advr_kind=0;r.advr_weapon=IT_SHOTGUN;
    if(k==1)r.advr_weapon=IT_SUPER_SHOTGUN;
    if(k==2)r.advr_weapon=IT_NAILGUN;
    if(k==3)r.advr_weapon=IT_SUPER_NAILGUN;
    if(k==4)r.advr_weapon=IT_GRENADE_LAUNCHER;
    if(k==5)r.advr_weapon=IT_ROCKET_LAUNCHER;
    if(k==6 || k==7)r.advr_weapon=IT_LIGHTNING;
    if(k==7)r.advr_kind=ADVR_PLASMA;
    if(k==8){r.advr_weapon=IT_SUPER_SHOTGUN;r.advr_kind=ADVR_WIDOWMAKER;}
    if(k==9)r.advr_kind=ADVR_CROSSBOW;
};
void() ADVR_PouchCycle = {
    local string label;local float k;
    k=mod(self.advr_pouch_selection+1,10);self.advr_pouch_selection=k;
    label="Shotgun shells";
    if(k==1)label="Super shotgun shell pair";
    if(k==2)label="Nailgun magazine";
    if(k==3)label="Super nailgun magazine";
    if(k==4)label="Grenade";if(k==5)label="Rocket";
    if(k==6)label="Thunderbolt cell";if(k==7)label="Plasma cell";
    if(k==8)label="Widowmaker magazine";if(k==9)label="Crossbow bolt";
    centerprint(self,strcat("Ammo pouch: ",label,"\n"));
};
void(entity r,float h) ADVR_ManualTakeRecord = {
    local entity p;local float n,available,t;
    t=ADVR_ManualType(r);
    if(!t || ADVR_Hand(h) || ADVR_HandBusy(h))return;
    if(t==5)available=self.advr_bolts;
    else available=max(0,ADVR_Ammo(r.advr_weapon)-ADVR_Loaded(r.advr_weapon));
    n=1;if(t==1 && r.advr_weapon==IT_SUPER_SHOTGUN)n=2;
    if(ADVR_ManualMagazine(r))n=ADVR_RecordCapacity(r);
    n=min(n,available);
    if(n<=0){sound(self,CHAN_AUTO,"vr/reload_empty.wav",0.4,ATTN_NORM);return;}
    p=ADVR_ManualProp(r,n);ADVR_AmmoTake(r,p,available);n=p.advr_round_count;
    if(n<=0){remove(p);return;}ADVR_ManualModel(p);
    if(t==5)self.advr_bolts=self.advr_bolts-n;
    else ADVR_SetAmmo(r.advr_weapon,ADVR_Ammo(r.advr_weapon)-n);
    ADVR_ManualCatch(p,h);sound(self,CHAN_AUTO,"vr/reload_pouch.wav",0.45,ATTN_NORM);
};
void(float h) ADVR_ManualTake = {
    local entity r;r=ADVR_Hand(1-h);
    if(ADVR_IsTome(r)){
        r=spawn();ADVR_PouchDescriptor(r);ADVR_ManualTakeRecord(r,h);remove(r);
    }else ADVR_ManualTakeRecord(r,h);
};
void() ADVR_TestPouchSelection = {
    local entity book,r,p;local float h,k,before;
    book=spawn();book.advr_kind=ADVR_TOME;r=spawn();
    self.health=100;self.vrbits0=16384;self.advr_magic_book=world;
    for(k=0;k<10;k=k+1)ADVR_PouchSet(k,"");
    for(h=0;h<2;h=h+1){
        self.advr_main=self.advr_off=world;
        if(h)self.advr_off=book;else self.advr_main=book;
        self.advr_pouch_selection=9;self.advr_magic_oldsticks=0;self.advr_magic_sticks=pow(2,1-h);
        ADVR_MagicFrame();ADVR_Assert(self.advr_pouch_selection==0,"tome hand click wraps pouch selection");
        ADVR_MagicFrame();ADVR_Assert(self.advr_pouch_selection==0,"held tome stick cycles only once");
        self.advr_magic_sticks=0;ADVR_MagicFrame();
        for(k=0;k<10;k=k+1){
            self.advr_pouch_selection=k;ADVR_PouchDescriptor(r);
            self.ammo_shells=self.ammo_nails=self.ammo_rockets=self.ammo_cells=self.advr_bolts=100;
            ADVR_PouchSet(k,ADVR_AmmoEntry(1,3,1.1));
            self.advr_round_guard[h]=0;ADVR_ManualTake(h);p=self.advr_round[h];
            ADVR_Assert(p && ADVR_AmmoKey(p)==k && p.advr_round_count==1 && p.advr_enchant_type==3,"tome draws selected enchanted package in either hand");
            ADVR_ManualRelease(h,1);
            ADVR_Assert(self.advr_pouch[k]==ADVR_AmmoEntry(1,3,1.1),"tome returns enchanted package to same stack");
            ADVR_PouchSet(k,"");
        }
    }
    self.advr_main=self.advr_off=world;self.advr_pouch_selection=0;
    // Leave a permanent physical shell for the engine visual-code probe.
    r.advr_weapon=IT_SHOTGUN;r.advr_kind=0;p=ADVR_ManualProp(r,1);
    p.advr_enchant_type=3;p.advr_enchant_scale=1;p.advr_enchant_until=0;
    setorigin(p,self.origin+'0 0 24');
    remove(r);remove(book);dprint("ADVR TOME POUCH PASS\n");
};
void() ADVR_TestPouchPreview = {
    local entity book,r,p;local float k,i,a,b,c,expected;
    ADVR_Reset();self.advr_initialized=1;self.health=100;self.vrbits0=16384;
    book=spawn();book.advr_kind=ADVR_DEBUGTOME;book.advr_weapon=IT_AXE;self.advr_main=book;
    self.advr_known=1791;self.mana=30;
    r=spawn();
    for(k=0;k<10;k=k+1){
        self.advr_pouch_selection=k;ADVR_PouchDescriptor(r);
        self.ammo_shells=self.ammo_nails=self.ammo_rockets=self.ammo_cells=self.advr_bolts=100;
        ADVR_PouchSet(k,strcat(ADVR_AmmoEntry(1,1,1),ADVR_AmmoEntry(1,3,1),ADVR_AmmoEntry(1,5,1)));
        ADVR_PouchPreview();a=self.advr_pouch_preview0;b=self.advr_pouch_preview1;c=self.advr_pouch_preview2;
        ADVR_Assert(self.advr_pouch_preview_key==k+1 && a==257 && b==769 && c==1281,"preview names selected ammo and preserves element order");
        self.advr_off=r;self.advr_pouch_selection=mod(k+1,10);ADVR_PouchPreview();
        ADVR_Assert(self.advr_pouch_preview_key==k+1,"held weapon takes precedence over tome selection");
        self.advr_off=world;self.advr_pouch_selection=k;
        for(i=0;i<3;i=i+1){
            expected=a;if(i==1)expected=b;if(i==2)expected=c;
            self.advr_round_guard[0]=0;ADVR_ManualTake(0);p=self.advr_round[0];
            ADVR_Assert(p && ADVR_AmmoKey(p)==k && p.advr_round_count+256*p.advr_enchant_type==expected,"preview matches actual next package");
            self.advr_round[0]=world;remove(p);
        }
        ADVR_PouchSet(k,"");
    }
    // Stored super-nail magazines may not appear as ordinary nailgun reserve.
    self.advr_pouch_selection=2;self.ammo_nails=36;ADVR_PouchSet(3,ADVR_AmmoEntry(36,2,1));
    ADVR_PouchPreview();ADVR_Assert(!self.advr_pouch_preview0,"preview excludes other weapon's reserved ammo");ADVR_PouchSet(3,"");
    self.advr_pouch_selection=bound(0,cvar("temp1"),9);k=self.advr_pouch_selection;
    self.ammo_shells=self.ammo_nails=self.ammo_rockets=self.ammo_cells=self.advr_bolts=100;
    ADVR_PouchSet(k,strcat(ADVR_AmmoEntry(1,1,1),ADVR_AmmoEntry(1,3,1),ADVR_AmmoEntry(1,5,1)));
    remove(r);ADVR_Sync();dprint("ADVR POUCH PREVIEW PASS\n");
};
// Plasma cells leave through the upward-facing socket, including empty cells.
void(entity p,entity r,float h) ADVR_PlaceEjectedMagazine = {
    p.advr_eject_player=self;p.advr_eject_uid=r.wi_uid;p.advr_eject_until=time+3;
    setorigin(p,ADVR_ManualPort(h));p.angles=ADVR_Angles(h);
    makevectors(p.angles);p.velocity='0 0 -35';
    if(r.advr_kind==ADVR_PLASMA){
        p.velocity=v_up*65;
        p.angles_x=-p.angles_x; // alias model pitch follows the held ammunition convention
    }
};
// Magazine presence is independent of its remaining ammunition.
entity(float h) ADVR_ManualEject = {
    local entity r,p;local float n,chunk,index,chamber;local string retained;
    r=ADVR_Hand(h);if(!ADVR_ManualType(r) || r.advr_reload_ghost || time<r.advr_reload_until)return world;
    ADVR_ClampClip(r);n=r.wi_clip;
    if(ADVR_ManualMagazine(r)){if(r.advr_mag_absent)return world;r.advr_mag_absent=1;
        if(!r.advr_needs_charge)chamber=min(n,ADVR_ChamberCapacity(r));
        n=n-chamber;
        if(n<=0){p=ADVR_ManualProp(r,0);ADVR_PlaceEjectedMagazine(p,r,h);p.owner=self;p.advr_cooldown=time+0.15;}
    }else if(n<=0)return world;
    ADVR_AmmoNormalize(r);
    while(index<chamber){
        retained=strcat(retained,ADVR_AmmoEntry(1,ADVR_AmmoDigit(r.advr_ammo,2),1+.05*ADVR_AmmoDigit(r.advr_ammo,3)));
        ADVR_AmmoConsume(r,1);
        index=index+1;
    }
    if(chamber)retained=strzone(retained);
    index=0;
    r.wi_clip=chamber;r.advr_mag_absent=1;
    if(!chamber && (ADVR_ManualMagazine(r) || r.advr_weapon==IT_SHOTGUN))r.advr_needs_charge=1;
    if(ADVR_ManualType(r)!=5)ADVR_SetAmmo(r.advr_weapon,max(0,ADVR_Ammo(r.advr_weapon)-n));
    while(n>0){
        chunk=n;if(!ADVR_ManualMagazine(r))chunk=min(n,1);
        p=ADVR_ManualProp(r,chunk);n=n-chunk;
        p.advr_enchant_type=ADVR_AmmoDigit(r.advr_ammo,2);p.advr_enchant_scale=1+.05*ADVR_AmmoDigit(r.advr_ammo,3);
        ADVR_AmmoConsume(r,chunk);
        ADVR_PlaceEjectedMagazine(p,r,h);
        if(r.advr_kind!=ADVR_PLASMA)p.velocity=p.velocity+v_right*(index-1)*4;
        p.owner=self;p.advr_cooldown=time+0.15;index=index+1;
    }
    if(chamber){ADVR_AmmoSet(r,retained);strunzone(retained);}
    r.advr_reload_until=time+0.25;r.advr_cooldown=max(r.advr_cooldown,r.advr_reload_until);
    sound(self,CHAN_AUTO,"vr/reload_mag_out.wav",0.45,ATTN_NORM);haptic(h,0,0.05,70,0.4);
    return p;
};
void(float h) ADVR_SsgToggle = {
    local entity r,p;local float i;
    r=ADVR_Hand(h);
    if(!ADVR_ManualSsg(r) || r.advr_reload_ghost || time<r.advr_reload_until || time<r.advr_cooldown || r.advr_animtime>0)return;
    if(r.advr_ssg_open){
        r.advr_ssg_open=0;sound(self,CHAN_AUTO,"vr/reload_ssg_close.wav",0.5,ATTN_NORM);
    }else{
        ADVR_ManualEject(h);
        for(i=0;i<r.advr_ssg_spent;i=i+1){
            p=spawn();p.classname="advr_spent_shell";setmodel(p,"progs/vr_shell.mdl");
            setsize(p,'-1 -1 -1','1 1 1');setorigin(p,ADVR_ManualPort(h));
            p.angles=ADVR_Angles(h);makevectors(p.angles);
            p.velocity=-v_forward*65+v_up*45+v_right*(i*2-1)*15;
            p.movetype=MOVETYPE_BOUNCE;p.solid=SOLID_NOT;p.avelocity='100 200 50';
            p.think=SUB_Remove;p.nextthink=time+15;
        }
        if(r.advr_ssg_spent)sound(self,CHAN_AUTO,"vr/reload_ssg_eject.wav",0.45,ATTN_NORM);
        r.advr_ssg_spent=0;r.advr_ssg_open=1;
        sound(self,CHAN_AUTO,"vr/reload_ssg_open.wav",0.5,ATTN_NORM);
    }
    r.advr_reload_until=time+0.35;self.advr_fg_rearm[h]=1;haptic(h,0,0.06,75,0.4);
};
float(float h) ADVR_ManualInsert = {
    local entity r,p;local float n,t;
    p=self.advr_round[h];r=ADVR_Hand(1-h);t=ADVR_ManualType(r);
    if(!p || r.advr_reload_ghost || p.advr_grenade_fuse>0 || !t || p.advr_round_type!=t || time<r.advr_reload_until)return 0;
    if(ADVR_ManualSsg(r) && !r.advr_ssg_open)return 0;
    if(t==1 && ((r.advr_kind==ADVR_WIDOWMAKER)!=(p.advr_round_kind==ADVR_WIDOWMAKER)))return 0;
    // Magazines and launcher rounds have different shapes and are not interchangeable.
    // Plasma and thunderbolt intentionally share energy cells, but their capacities differ.
    if((t==2 || t==3) && p.advr_round_weapon!=r.advr_weapon)return 0;
    if(ADVR_ManualMagazine(r) && !r.advr_mag_absent)return 0;
    n=ADVR_RecordCapacity(r);
    if(!ADVR_ManualMagazine(r))n=n-r.wi_clip;
    n=min(p.advr_round_count,n);if(n<=0)return 0;
    // Only an empty tube reload needs a manual cycle; topping up does not.
    if((r.advr_weapon==IT_SHOTGUN || ADVR_ManualMagazine(r)) && r.wi_clip==0)r.advr_needs_charge=1;
    ADVR_AmmoInsert(r,p,n);
    r.wi_clip=r.wi_clip+n;r.advr_mag_absent=0;
    if(t!=5)ADVR_SetAmmo(r.advr_weapon,ADVR_Ammo(r.advr_weapon)+n);
    p.advr_round_count=p.advr_round_count-n;
    r.advr_reload_until=time+0.22;r.advr_cooldown=max(r.advr_cooldown,r.advr_reload_until);
    // Require release of a trigger held while loading before the gun can shoot.
    self.advr_fg_rearm[1-h]=1;
    if(ADVR_ManualMagazine(r))sound(self,CHAN_AUTO,"vr/reload_mag_in.wav",0.5,ATTN_NORM);
    else sound(self,CHAN_AUTO,"vr/reload_shell_in.wav",0.5,ATTN_NORM);
    haptic(h,0,0.06,90,0.45);haptic(1-h,0,0.06,90,0.35);
    if(p.advr_round_count<=0){self.advr_round[h]=world;self.advr_round_guard[h]=time+0.2;remove(p);}
    else ADVR_ManualModel(p);
    return n;
};
// Ejected live rounds use the same grab, pouch and enchantment paths as reload ammo.
void(entity r,float h,vector port) ADVR_EjectChamber = {
    local entity p;
    ADVR_ClampClip(r);
    if(!r.wi_clip || r.advr_needs_charge || ADVR_ManualType(r)==4)return;
    ADVR_AmmoNormalize(r);
    p=ADVR_ManualProp(r,1);
    if(ADVR_ManualType(r)==2)p.advr_round_type=ADVR_LOOSE_NAIL; // Loose nail, incompatible with magazine ports.
    else {p.advr_round_kind=0;p.advr_round_weapon=IT_SHOTGUN;}
    ADVR_ManualModel(p);
    p.advr_enchant_type=ADVR_AmmoDigit(r.advr_ammo,2);p.advr_enchant_scale=1+.05*ADVR_AmmoDigit(r.advr_ammo,3);
    ADVR_AmmoConsume(r,1);
    r.wi_clip=r.wi_clip-1;
    ADVR_SetAmmo(r.advr_weapon,ADVR_Ammo(r.advr_weapon)-1);
    ADVR_PlaceEjectedMagazine(p,r,h);
    setorigin(p,port);p.velocity=v_right*35+v_up*28;
    p.owner=self;p.advr_cooldown=time+.15;
};
// The charging grip is independent of the supporting grip and of ammunition.
// Measure against the moving gun's rail: walking or moving both hands together
// cannot cock it. A full rearward pull followed by release closes the action.
void(float h,float grip,float old) ADVR_ChargeFrame = {
    local entity r;local vector home,back,axis,delta;local float length,along,lateral,release,pump,closed,supporting;
    r=ADVR_Hand(1-h);
    if(h){home=self.offchargehome;back=self.offchargeback;}
    else{home=self.chargehome;back=self.chargeback;}
    pump=(r.advr_weapon==IT_SHOTGUN);
    supporting=(ADVR_Grip(h) || weaponanygrip(self,h)>0);
    axis=back-home;length=vlen(axis);
    if(self.advr_charge_guard[h] && (self.advr_charge_guard[h]!=r || vlen(ADVR_Pos(h)-(home+back)*.5)>6*max(.5,cvar("vr_world_scale"))))self.advr_charge_guard[h]=world;
    if(cvar("vr_reload_mode")!=3 || !r || r.advr_reload_ghost || (pump && !supporting) || (!ADVR_ManualMagazine(r) && !pump) || ADVR_Hand(h) || self.health<=0 || self.advr_elder_until>time || length<1){
        if(self.advr_charge_record[h])self.advr_charge_record[h].advr_charge_pull=0;
        self.advr_charge_record[h]=world;return;
    }
    axis=axis/length;delta=ADVR_Pos(h)-home;along=delta*axis;
    if(self.advr_charge_record[h] && self.advr_charge_record[h]!=r){self.advr_charge_record[h].advr_charge_pull=0;self.advr_charge_record[h]=world;}
    if(!self.advr_charge_record[h]){
        if(!grip || old || self.advr_round[h] || self.advr_round_guard[h]>time || (ADVR_HandBusy(h) && !(pump && weaponanygrip(self,h)>0)) || self.advr_magic_book || ADVR_FGPulled(h) || ragdollheld(self,h)>0)return;
        if(vlen(delta)>3*max(.5,cvar("vr_world_scale")))return;
        if(!pump && (self.advr_mag_pull_record[h] ||
            (!r.advr_mag_absent && vlen(ADVR_Pos(h)-ADVR_ManualPort(1-h))<vlen(delta))))return;
        self.advr_charge_record[h]=r;self.advr_charge_start[h]=along;self.advr_charge_full[h]=0;r.advr_bolt_sound=0;
        haptic(h,0,.035,70,.25);
    }
    lateral=vlen(delta-axis*along);
    r.advr_charge_pull=bound(0,(along-self.advr_charge_start[h])/length,1);
    if(ADVR_IntegratedBolt(r) && r.advr_charge_pull>.05 && !r.advr_bolt_sound){
        r.advr_bolt_sound=1;sound(self,CHAN_AUTO,"vr/bolt_pull.wav",.5,ATTN_NORM);
    }
    if(r.advr_charge_pull>=.85 && lateral<3*max(.5,cvar("vr_world_scale")) && !self.advr_charge_full[h]){
        self.advr_charge_full[h]=1;haptic(h,0,.06,90,.45);
        ADVR_EjectChamber(r,1-h,back);
        if(pump)r.advr_needs_charge=1;
    }
    closed=(pump && grip && self.advr_charge_full[h] && r.advr_charge_pull<=.15 && lateral<3*max(.5,cvar("vr_world_scale")));
    release=(!grip && old);
    if(closed)release=1;
    // Charging handles always follow trigger hold/release, independent of sticky grip.
    if(lateral>7*max(.5,cvar("vr_world_scale")))release=1;
    if(release){
        if(ADVR_IntegratedBolt(r) && r.advr_bolt_sound)sound(self,CHAN_AUTO,"vr/bolt_release.wav",.5,ATTN_NORM);
        if(self.advr_charge_full[h] && (!pump || closed)){
            if(pump || !r.advr_mag_absent || !r.wi_clip)r.advr_needs_charge=(r.wi_clip==0);
            self.advr_fg_rearm[1-h]=1;
            if(!ADVR_IntegratedBolt(r))sound(self,CHAN_AUTO,"vr/reload_full.wav",.5,ATTN_NORM);haptic(1-h,0,.045,80,.3);
        }
        r.advr_charge_pull=0;self.advr_charge_record[h]=world;self.advr_charge_guard[h]=r;self.advr_round_guard[h]=time+.15;
    }
};

// Keep the magazine seated until the hand moves clear of the moving socket.
float(float h,float trigger,float old) ADVR_MagazinePull = {
    local entity r,p,latched;
    local vector pos,port;
    local float distance,scale;
    r=ADVR_Hand(1-h);
    latched=self.advr_mag_pull_record[h];
    if(!trigger || cvar("vr_reload_mode")!=3 || !r || !ADVR_ManualMagazine(r) ||
       r.advr_reload_ghost || r.advr_mag_absent || time<r.advr_reload_until ||
       ADVR_Hand(h) || self.advr_round[h] || self.advr_magic_book ||
       self.health<=0 || self.advr_elder_until>time || (latched && latched!=r)){
        self.advr_mag_pull_record[h]=world;
        return 0;
    }

    pos=ADVR_Pos(h);port=ADVR_ManualPort(1-h);
    distance=vlen(pos-port);scale=max(.5,cvar("vr_world_scale"));
    if(!latched){
        if(old || distance>4*scale || ADVR_HandBusy(h) || ADVR_FGPulled(h) || ragdollheld(self,h)>0)return 0;
        traceline(pos,port,TRUE,self);
        if(trace_fraction<1)return 0;
        self.advr_mag_pull_record[h]=r;
        self.advr_mag_pull_start[h]=distance;
        haptic(h,0,.035,70,.25);
        return 1;
    }

    if(distance<max(2,cvar("vr_ad_reload_port_reach")) ||
       distance-self.advr_mag_pull_start[h]<4*scale)return 1;
    self.advr_mag_pull_record[h]=world;
    traceline(pos,port,TRUE,self);
    if(trace_fraction<1 || ADVR_HandBusy(h) || ADVR_FGPulled(h) || ragdollheld(self,h)>0)return 0;
    p=ADVR_ManualEject(1-h);
    ADVR_ManualCatch(p,h);
    return 1;
};

void() ADVR_ManualFrame = {
    local float h,near,grip,old,release,secondary,flick,reach,trigger,oldtrigger,launcherY;local entity p;local vector pos;
    launcherY=(self.vrbits0 & 524288)!=0 && (self.advr_main.advr_mounted[4] || self.advr_off.advr_mounted[4]);
    if(launcherY && !self.advr_round_secondary[0])
        ADVR_LauncherButton(self.advr_main.advr_mounted[4]!=world);
    // Hand grenades remain available with either reload mode.
    if(cvar("vr_reload_mode")!=3){for(h=0;h<2;h=h+1)if(self.advr_round[h] && !self.advr_round[h].advr_grenade)ADVR_ManualRelease(h,1);}
    for(h=0;h<2;h=h+1){
        if(h)secondary=(self.vrbits0 & 1048576)!=0;else secondary=(self.vrbits0 & 524288)!=0;
        if(!h && self.impulse==44)secondary=1;
        if(h)flick=(self.vrbits0 & 4096) && !(self.vrbits0 & 8192);
        else flick=(self.vrbits0 & 1024) && !(self.vrbits0 & 2048);
        if((h || !launcherY) && cvar("vr_reload_mode")==3){
            if(ADVR_ManualSsg(ADVR_Hand(h))){
                if((ADVR_Hand(h).advr_ssg_open && flick) || (!ADVR_Hand(h).advr_ssg_open && secondary && !self.advr_round_secondary[h]))ADVR_SsgToggle(h);
            }else if(secondary && !self.advr_round_secondary[h])ADVR_ManualEject(h);
        }
        self.advr_round_secondary[h]=secondary;
        pos=ADVR_Pos(h);grip=ADVR_Grip(h);old=self.advr_round_grip[h];self.advr_round_grip[h]=grip;
        trigger=(h ? self.button0 : self.button3);
        oldtrigger=self.advr_charge_trigger[h];self.advr_charge_trigger[h]=trigger;
        if(ADVR_SightInput(h,grip,trigger,oldtrigger))continue;
        if(!self.advr_mag_pull_record[h])ADVR_ChargeFrame(h,trigger,oldtrigger);
        if(self.advr_charge_record[h] || ADVR_MagazinePull(h,trigger,oldtrigger))continue;
        near=(cvar("vr_reload_mode")==3 && vlen(pos-self.ammopouchpos)<max(2,cvar("vr_ad_reload_pouch_reach")));
        if((h && self.mainhand_hotspot==11) || (!h && self.offhand_hotspot==11))near=2;
        if(grip && !old){dprint("RELOAD GRIP h=");dprint(ftos(h));dprint(" distance=");dprint(ftos(vlen(pos-self.ammopouchpos)));dprint(" busy=");dprint(ftos(ADVR_HandBusy(h)));dprint(" gun=");dprint(ftos(ADVR_ManualType(ADVR_Hand(1-h))));dprint("\n");}
        p=self.advr_round[h];
        if(p){
            makevectors(ADVR_Angles(h));setorigin(p,pos);p.angles=ADVR_Angles(h);p.angles_x=-p.angles_x;
            if(p.advr_grenade)ADVR_GrenadeHeld(p,h);
            release=0;
            if(cvar("vr_weapon_grip_mode")==1){if(grip && !old)release=1;}
            else if(!grip && old)release=1;
            if(release && near && !p.advr_grenade_fuse){ADVR_ManualRelease(h,1);sound(self,CHAN_AUTO,"vr/reload_pouch.wav",0.4,ATTN_NORM);}
            else {
                traceline(pos,ADVR_ManualPort(1-h),TRUE,self);
                reach=max(2,cvar("vr_ad_reload_port_reach"));
                // A single shotgun shell must reach the receiver, not its broad magazine pickup radius.
                if(ADVR_Hand(1-h).advr_weapon==IT_SHOTGUN)reach=2;
                if(trace_fraction==1 && vlen(pos-ADVR_ManualPort(1-h))<reach)ADVR_ManualInsert(h);
                if(self.advr_round[h] && release)ADVR_ManualRelease(h,0);
            }
        }else if(near && !ADVR_Hand(h) && !ADVR_HandBusy(h) && !self.advr_magic_book && !ADVR_FGPulled(h) && ragdollheld(self,h)<=0){
            if(!self.advr_round_hover[h] && (near==2 || ADVR_ManualType(ADVR_Hand(1-h)) || ADVR_IsTome(ADVR_Hand(1-h))))haptic(h,0,0.04,65,0.25);
            if(grip && !old){if(near==2)ADVR_GrenadeTake(h);else ADVR_ManualTake(h);}
        }
        self.advr_round_hover[h]=near;
    }
};

void() ADVR_TestCharging = {
    local entity r,p;local float h,i,w,k,before,mode,sticky,reserve;
    mode=cvar("vr_reload_mode");sticky=cvar("vr_weapon_grip_mode");
    cvar_set("vr_reload_mode","3");self.health=100;self.advr_main=self.advr_off=world;
    self.advr_magic_book=world;self.advr_elder_until=0;self.vrbits0=16384;
    for(h=0;h<2;h=h+1)for(i=0;i<5;i=i+1){
        cvar_set("vr_weapon_grip_mode","0");self.advr_round_guard[h]=0;
        w=IT_NAILGUN;k=0;if(i==1)w=IT_SUPER_NAILGUN;
        if(i==2 || i==3)w=IT_LIGHTNING;if(i==3)k=ADVR_PLASMA;
        if(i==4){w=IT_SUPER_SHOTGUN;k=ADVR_WIDOWMAKER;}
        r=ADVR_Record(w);r.advr_kind=k;r.wi_clip=0;r.advr_mag_absent=1;
        ADVR_SetHand(1-h,r);ADVR_SetAmmo(w,100);
        p=ADVR_ManualProp(r,ADVR_RecordCapacity(r));self.advr_round[h]=p;
        ADVR_Assert(ADVR_ManualInsert(h)>0 && r.advr_needs_charge,"new magazine requires cocking");
        r.advr_reload_until=r.advr_cooldown=0;self.advr_fg_rearm[1-h]=0;
        self.button0=self.button3=1;before=r.wi_clip;ADVR_Fire(1-h);
        ADVR_Assert(r.wi_clip==before && r.advr_dry_next>time,"uncocked gun clicks without firing");self.button0=self.button3=0;
        self.chargehome=self.offchargehome='100 100 100';self.chargeback=self.offchargeback='97 100 100';
        self.handpos=self.offhandpos='100 100 100';self.advr_round_guard[h]=0;
        ADVR_ChargeFrame(h,1,0);ADVR_Assert(self.advr_charge_record[h]==r,"free hand grips charging handle");
        self.handpos=self.offhandpos='99 100 100';ADVR_ChargeFrame(h,1,1);ADVR_ChargeFrame(h,0,1);
        ADVR_Assert(r.advr_needs_charge && !self.advr_charge_record[h],"short pull does not cock gun");
        self.advr_round_guard[h]=0;self.handpos=self.offhandpos='100 100 100';ADVR_ChargeFrame(h,1,0);
        // Move the gun and free hand together: no relative rail travel.
        self.chargehome=self.offchargehome='110 100 100';self.chargeback=self.offchargeback='107 100 100';self.handpos=self.offhandpos='110 100 100';
        ADVR_ChargeFrame(h,1,1);ADVR_Assert(!self.advr_charge_full[h],"body motion cannot cock weapon");
        self.handpos=self.offhandpos='107 100 100';ADVR_ChargeFrame(h,1,1);
        ADVR_Assert(self.advr_charge_full[h] && r.advr_needs_charge,"full pull waits for release");ADVR_ChargeFrame(h,0,1);
        ADVR_Assert(!r.advr_needs_charge && !self.advr_charge_record[h] && r.wi_clip==before,"release chambers without creating ammo");
        if(ADVR_IntegratedBolt(r)){
            r.advr_reload_until=r.advr_cooldown=0;self.advr_fg_rearm[1-h]=0;
            self.button0=self.button3=1;ADVR_Fire(1-h);self.button0=self.button3=0;
            ADVR_Assert(r.wi_clip<before && r.advr_pump_until>time,"shot starts integrated bolt cycle");
            before=r.wi_clip;
            r.advr_pump_until=time+.045;ADVR_Assert(ADVR_PumpPull(r)>.99,"automatic bolt reaches rear");
            r.advr_pump_until=time;ADVR_Assert(ADVR_PumpPull(r)==0,"automatic bolt returns home");
        }
        self.advr_charge_guard[h]=world;ADVR_Unload(1-h);
        ADVR_Assert(!r.advr_mag_absent && r.wi_clip==before,"red button cannot eject magazine");
        // Sticky grip must not change the trigger-based charging gesture.
        cvar_set("vr_weapon_grip_mode","1");r.advr_needs_charge=1;self.advr_round_guard[h]=0;self.handpos=self.offhandpos='110 100 100';
        ADVR_ChargeFrame(h,1,0);self.handpos=self.offhandpos='107 100 100';ADVR_ChargeFrame(h,1,1);ADVR_ChargeFrame(h,0,1);
        ADVR_Assert(!r.advr_needs_charge && !self.advr_charge_record[h],"trigger release chambers even with sticky grip");
        before=r.wi_clip;self.advr_round_guard[h]=0;self.handpos=self.offhandpos='110 100 100';
        ADVR_ChargeFrame(h,1,0);self.handpos=self.offhandpos='107 100 100';ADVR_ChargeFrame(h,1,1);ADVR_ChargeFrame(h,0,1);
        ADVR_Assert(r.wi_clip==before-(w!=IT_LIGHTNING) && !r.advr_needs_charge,"re-rack ejects one live round from mechanical guns only");
        if(ADVR_ManualType(r)==2){
            p=find(world,classname,"advr_reload_round");
            while(p && p.advr_eject_uid!=r.wi_uid)p=find(p,classname,"advr_reload_round");
            ADVR_Assert(p.advr_round_type==ADVR_LOOSE_NAIL && p.advr_round_count==1,"racking drops a grabbable loose nail");
            reserve=self.ammo_nails;self.advr_round_guard[h]=0;ADVR_ManualCatch(p,h);ADVR_ManualRelease(h,1);
            ADVR_Assert(self.ammo_nails==reserve+1 && !self.advr_round[h],"pouch recovers exactly one loose nail");
        }
        r.advr_reload_until=0;p=ADVR_ManualEject(1-h);
        ADVR_Assert(r.wi_clip==ADVR_ChamberCapacity(r) && p.advr_round_count+r.wi_clip==before-(w!=IT_LIGHTNING),"magazine removal leaves one shot");
        self.advr_round[h]=p;r.advr_reload_until=0;
        ADVR_Assert(ADVR_ManualInsert(h)>0 && !r.advr_needs_charge,"swapping a magazine keeps the chamber ready");
        r.advr_reload_until=0;p=ADVR_ManualEject(1-h);
        r.advr_reload_until=r.advr_cooldown=r.advr_animtime=0;self.advr_fg_rearm[1-h]=0;
        self.button0=self.button3=1;ADVR_Fire(1-h);self.button0=self.button3=0;
        ADVR_Assert(!r.wi_clip && r.advr_mag_absent,"last shot fires without a magazine");
        self.advr_round[h]=p;r.advr_reload_until=0;
        ADVR_Assert(ADVR_ManualInsert(h)>0 && r.advr_needs_charge,"after firing the last shot a replacement needs charging");
        ADVR_SetHand(1-h,world);remove(r);
    }
    // The shotgun action must complete both halves of its stroke, in either hand.
    for(h=0;h<2;h=h+1){
        self.vrbits0=16384|8|2;
        r=ADVR_Record(IT_SHOTGUN);r.wi_clip=0;ADVR_SetHand(1-h,r);ADVR_SetAmmo(IT_SHOTGUN,20);
        self.advr_round_guard[h]=0;p=ADVR_ManualProp(r,1);self.advr_round[h]=p;
        ADVR_Assert(ADVR_ManualInsert(h)==1 && r.advr_needs_charge,"empty shotgun reload requires pump");
        before=r.wi_clip;r.advr_reload_until=r.advr_cooldown=0;self.advr_fg_rearm[1-h]=0;
        self.button0=self.button3=1;ADVR_Fire(1-h);
        ADVR_Assert(r.wi_clip==before && r.advr_dry_next>time,"un-pumped shotgun cannot fire");self.button0=self.button3=0;
        self.chargehome=self.offchargehome='100 100 100';self.chargeback=self.offchargeback='97 100 100';
        self.handpos=self.offhandpos='100 100 100';self.advr_round_guard[h]=0;
        if(r.advr_weapon==IT_SHOTGUN){
            self.vrbits0=16384;ADVR_ChargeFrame(h,1,0);
            ADVR_Assert(!self.advr_charge_record[h],"trigger alone cannot move shotgun pump");
            self.vrbits0=16384|8|2;
        }
        ADVR_ChargeFrame(h,1,0);self.handpos=self.offhandpos='97 100 100';ADVR_ChargeFrame(h,1,1);ADVR_ChargeFrame(h,0,1);
        ADVR_Assert(r.advr_needs_charge,"releasing pump at rear does not chamber");
        self.advr_round_guard[h]=0;self.handpos=self.offhandpos='100 100 100';ADVR_ChargeFrame(h,1,0);
        self.handpos=self.offhandpos='97 100 100';ADVR_ChargeFrame(h,1,1);
        ADVR_Assert(r.advr_charge_pull==1 && r.advr_needs_charge,"pump remains open at rear");
        self.handpos=self.offhandpos='100 100 100';ADVR_ChargeFrame(h,1,1);
        ADVR_Assert(!r.advr_needs_charge && !self.advr_charge_record[h] && r.wi_clip==before,"forward stroke chambers without changing ammo");
        r.advr_reload_until=0;self.advr_round_guard[h]=0;p=ADVR_ManualProp(r,1);self.advr_round[h]=p;
        ADVR_Assert(ADVR_ManualInsert(h)==1 && !r.advr_needs_charge,"partial shotgun top-up does not require pump");
        before=self.ammo_shells;self.advr_round_guard[h]=0;
        ADVR_ChargeFrame(h,1,0);self.handpos=self.offhandpos='97 100 100';ADVR_ChargeFrame(h,1,1);
        ADVR_Assert(r.wi_clip==1 && self.ammo_shells==before-1 && r.advr_needs_charge,"rear stroke ejects one live shell");
        self.handpos=self.offhandpos='100 100 100';ADVR_ChargeFrame(h,1,1);
        ADVR_Assert(!r.advr_needs_charge && r.wi_clip==1,"forward stroke feeds the remaining shell");
        r.advr_pump_until=time+.15;ADVR_Assert(ADVR_PumpPull(r)>.99,"automatic cycle reaches rear");
        r.advr_pump_until=time;ADVR_Assert(ADVR_PumpPull(r)==0,"automatic cycle returns forward");
        ADVR_SetHand(1-h,world);remove(r);
    }
    dprint("ADVR PUMP PASS\n");
    cvar_set("vr_reload_mode",ftos(mode));cvar_set("vr_weapon_grip_mode",ftos(sticky));
    self.advr_round_guard[0]=self.advr_round_guard[1]=0;ADVR_Sync();dprint("ADVR CHARGING PASS\n");
};

void() ADVR_TestMagazinePull = {
    local entity r,p;
    local float h,n,reach;
    local vector port,hand;
    reach=max(max(2,cvar("vr_ad_reload_port_reach")),4*max(.5,cvar("vr_world_scale")))+1;
    for(h=0;h<2;h=h+1){
        ADVR_Reset();self.advr_initialized=1;self.health=100;self.vrbits0=16384;
        r=ADVR_Record(IT_NAILGUN);ADVR_SetHand(1-h,r);
        n=7*h;r.wi_clip=n;self.ammo_nails=60;
        if(n)ADVR_AmmoSet(r,ADVR_AmmoEntry(n,2,1.1));
        port=self.origin+'0 0 8';
        self.loadportpos=self.offloadportpos=port;
        self.handpos=self.offhandpos=port;
        self.chargehome=self.offchargehome=self.chargeback=self.offchargeback=port;
        self.button0=h;self.button3=!h;
        ADVR_ManualFrame();
        ADVR_Assert(self.advr_mag_pull_record[h]==r && !r.advr_mag_absent,"trigger grips seated magazine");
        self.button0=self.button3=0;ADVR_ManualFrame();
        ADVR_Assert(!self.advr_mag_pull_record[h] && !r.advr_mag_absent,"early release cancels magazine pull");
        self.button0=h;self.button3=!h;ADVR_ManualFrame();
        self.handpos=self.offhandpos=port+'0 0 2';
        self.loadportpos=self.offloadportpos=self.handpos;
        ADVR_ManualFrame();
        ADVR_Assert(!r.advr_mag_absent,"moving both hands together keeps magazine seated");
        hand=self.loadportpos+'0 0 1'*reach;self.handpos=self.offhandpos=hand;
        ADVR_ManualFrame();p=self.advr_round[h];
        ADVR_Assert(p && p.advr_round_holder==self && p.origin==hand && !p.vr_rigid,"pull transfers magazine straight to hand");
        ADVR_Assert(r.advr_mag_absent && r.wi_clip==h && p.advr_round_count==n-h && self.ammo_nails==60-n+h,"pull conserves empty and partial magazines");
        if(n)ADVR_Assert(p.advr_enchant_type==2,"pulled magazine keeps enchantment");
        self.button0=self.button3=0;ADVR_ManualFrame();
        ADVR_Assert(self.advr_round[h]==p,"trigger release keeps extracted magazine held");
        self.advr_round[h]=world;remove(p);
    }
};

void() ADVR_TestManualReload = {
    local entity r,p;local float mode,before,h;
    mode=cvar("vr_reload_mode");cvar_set("vr_reload_mode","3");
    ADVR_Reset();self.advr_initialized=1;self.health=100;self.vrbits0=16384;self.moditems=0;
    self.advr_round_guard[0]=self.advr_round_guard[1]=0;
    self.ammo_shells=20;r=ADVR_Record(IT_SHOTGUN);self.advr_main=r;r.wi_clip=0;r.advr_mag_absent=1;
    ADVR_ManualTake(0);p=self.advr_round[0];
    ADVR_Assert(p.advr_round_count==1 && self.ammo_shells==19,"manual shell extraction conserves total");
    ADVR_Assert(ADVR_ManualInsert(0)==1 && r.wi_clip==1 && self.ammo_shells==20 && !self.advr_round[0],"manual shell insertion transfers only owned round");
    r.advr_reload_until=0;ADVR_Reload(1);ADVR_Assert(r.wi_clip==1,"manual disables automatic reload");
    self.advr_round_guard[0]=0;ADVR_ManualTake(0);ADVR_ManualRelease(0,0);p=find(world,classname,"advr_reload_round");
    ADVR_Assert(p.advr_round_count==1 && !p.advr_round_holder && self.ammo_shells==19,"dropped shell remains outside inventory");
    self.advr_round_guard[0]=0;ADVR_ManualCatch(p,0);ADVR_ManualRefund();
    ADVR_Assert(self.ammo_shells==20 && !self.advr_round[0],"caught shell refunds exactly once");
    ADVR_ManualRefund();ADVR_Assert(self.ammo_shells==20,"repeated refund cannot duplicate ammo");
    self.advr_main=world;self.ammo_nails=60;r=ADVR_Record(IT_NAILGUN);self.advr_main=r;r.wi_clip=7;
    ADVR_AmmoSet(r,ADVR_AmmoEntry(7,1,1.1));
    r.advr_reload_until=0;ADVR_ManualEject(1);p=find(world,classname,"advr_reload_round");
    ADVR_Assert(p.advr_round_count==6 && r.wi_clip==1 && self.ammo_nails==54,"partial magazine eject leaves one chambered nail");
    ADVR_Assert(p.advr_eject_player==self && p.advr_eject_uid==r.wi_uid && p.advr_eject_until==time+3,"ejected magazine has three-second parent weapon collision grace");
    ADVR_Assert(p.advr_enchant_type==1 && fabs(p.advr_enchant_scale-1.1)<.001,"ejected magazine retains its permanent infusion");
    self.advr_round_guard[0]=0;ADVR_ManualCatch(p,0);r.advr_reload_until=0;ADVR_ManualInsert(0);
    ADVR_Assert(r.wi_clip==7 && self.ammo_nails==60,"partial magazine reinsertion conserves ammo");
    ADVR_Assert(ADVR_AmmoDigit(r.advr_ammo,2)==1,"reinsertion restores loaded enchantment");
    self.advr_round_guard[0]=0;ADVR_ManualTake(0);p=self.advr_round[0];r.advr_reload_until=0;
    ADVR_Assert(!ADVR_ManualInsert(0) && p.advr_round_count==24,"loaded magazine rejects replacement until ejected");
    ADVR_ManualRefund();self.advr_main=world;self.ammo_shells=30;r=ADVR_Record(IT_SUPER_SHOTGUN);self.advr_main=r;r.wi_clip=1;r.advr_ssg_open=1;
    self.advr_round_guard[0]=0;ADVR_ManualTake(0);ADVR_ManualInsert(0);p=self.advr_round[0];
    ADVR_Assert(r.wi_clip==2 && p.advr_round_count==1 && self.ammo_shells==29,"shell pair leaves unused shell in hand");
    ADVR_ManualRefund();ADVR_Assert(self.ammo_shells==30,"partial pair refund preserves total");
    self.advr_round_guard[0]=0;ADVR_ManualTake(0);r.advr_reload_until=0;before=self.ammo_shells;
    ADVR_Assert(!ADVR_ManualInsert(0) && r.wi_clip==2 && self.ammo_shells==before,"full shotgun leaves held shells untouched");
    ADVR_Assert(ADVR_HandBusy(0) && ADVR_MagicBlocked(0),"reload hand cannot also cast or manipulate another item");
    ADVR_ManualRefund();self.advr_main=world;self.ammo_rockets=20;
    r=ADVR_Record(IT_GRENADE_LAUNCHER);r.wi_clip=0;r.advr_mag_absent=1;self.advr_main=r;
    self.advr_round_guard[0]=0;ADVR_ManualTake(0);p=self.advr_round[0];
    ADVR_Assert(p.advr_round_count==1 && self.ammo_rockets==19,"launcher pouch yields one unarmed grenade");
    r.advr_weapon=IT_ROCKET_LAUNCHER;ADVR_Assert(!ADVR_ManualInsert(0),"rocket tube rejects a grenade");
    r.advr_weapon=IT_GRENADE_LAUNCHER;ADVR_ManualInsert(0);
    ADVR_Assert(r.wi_clip==1 && self.ammo_rockets==20,"grenade muzzle loading conserves ammo");
    r.advr_weapon=IT_ROCKET_LAUNCHER;r.wi_clip=0;r.advr_mag_absent=1;r.advr_reload_until=0;
    self.advr_round_guard[0]=0;ADVR_ManualTake(0);ADVR_ManualInsert(0);
    ADVR_Assert(r.wi_clip==1 && self.ammo_rockets==20,"rocket muzzle loading conserves ammo");
    self.advr_main=world;r=ADVR_Record(IT_AXE);r.advr_kind=ADVR_CROSSBOW;r.wi_clip=0;r.advr_mag_absent=1;self.advr_main=r;self.advr_bolts=12;
    self.advr_round_guard[0]=0;ADVR_ManualTake(0);ADVR_ManualInsert(0);
    ADVR_Assert(r.wi_clip==1 && self.advr_bolts==11,"crossbow manually loads one bolt from hidden reserve");
    r.advr_reload_until=0;ADVR_ManualEject(1);p=find(world,classname,"advr_reload_round");
    self.advr_round_guard[0]=0;ADVR_ManualCatch(p,0);ADVR_ManualRefund();
    ADVR_Assert(self.advr_bolts==12 && r.wi_clip==0,"crossbow unload returns bolt without normal ammo mutation");
    self.advr_main=world;self.ammo_cells=80;r=ADVR_Record(IT_LIGHTNING);r.advr_kind=ADVR_PLASMA;r.wi_clip=0;r.advr_mag_absent=1;self.advr_main=r;
    self.advr_round_guard[0]=0;ADVR_ManualTake(0);ADVR_Assert(self.advr_round[0].advr_round_count==24,"plasma uses its own capacity");
    cvar_set("vr_reload_mode","2");ADVR_ManualFrame();ADVR_Assert(self.ammo_cells==80 && !self.advr_round[0],"mode switch refunds held ammo");
    cvar_set("vr_reload_mode","3");r.advr_kind=0;r.wi_clip=0;r.advr_mag_absent=1;self.advr_round_guard[0]=0;ADVR_ManualTake(0);
    ADVR_Assert(self.advr_round[0].advr_round_count==36,"thunderbolt keeps 36-cell capacity");
    r.advr_kind=ADVR_PLASMA;ADVR_ManualInsert(0);
    ADVR_Assert(r.wi_clip==24 && self.advr_round[0].advr_round_count==12 && self.ammo_cells==68,"smaller plasma cell port keeps excess in the hand");
    SetChangeParms();ADVR_Assert(self.ammo_cells==80 && parm7==80 && !self.advr_round[0],"held ammo refunded before AD snapshots map-transition totals");
    self.advr_main=world;self.ammo_shells=40;r=ADVR_Record(IT_SUPER_SHOTGUN);r.advr_kind=ADVR_WIDOWMAKER;r.wi_clip=0;r.advr_mag_absent=1;self.advr_main=r;
    self.advr_round_guard[0]=0;ADVR_ManualTake(0);p=self.advr_round[0];
    ADVR_Assert(p.advr_round_count==24 && p.advr_round_kind==ADVR_WIDOWMAKER,"Widowmaker pouch gives 24-shell magazine");
    r.advr_kind=0;r.advr_ssg_open=1;
    ADVR_Assert(!ADVR_ManualInsert(0),"SSG rejects Widowmaker magazine");
    r.advr_kind=ADVR_WIDOWMAKER;ADVR_ManualInsert(0);
    ADVR_Assert(r.wi_clip==24 && self.ammo_shells==40,"Widowmaker magazine conserves all 24 shells");
    r.wi_clip=9;self.ammo_shells=25;r.advr_reload_until=0;ADVR_ManualEject(1);
    p=find(world,classname,"advr_reload_round");self.advr_round_guard[0]=0;ADVR_ManualCatch(p,0);
    ADVR_Assert(p.advr_round_count==9 && p.advr_round_kind==ADVR_WIDOWMAKER,"partly used shell magazine retains nine rounds");
    ADVR_ManualRefund();ADVR_Assert(self.ammo_shells==25,"shell magazine refund conserves ammo");
    r.advr_kind=0;r.wi_clip=0;r.advr_mag_absent=1;r.advr_ssg_open=0;r.advr_ssg_spent=2;r.advr_reload_until=0;r.advr_cooldown=0;
    self.advr_round_guard[0]=0;ADVR_ManualTake(0);
    ADVR_Assert(!ADVR_ManualInsert(0),"closed SSG rejects loading");
    ADVR_SsgToggle(1);ADVR_Assert(r.advr_ssg_open && !r.advr_ssg_spent,"breaking open ejects spent shells without creating ammo");
    r.advr_reload_until=0;ADVR_ManualInsert(0);
    // Earlier in this fixture a single spare shell was returned. LIFO returns it
    // before drawing a new pair, so fill the remaining barrel on the next draw.
    if(r.wi_clip==1){self.advr_round_guard[0]=0;r.advr_reload_until=0;ADVR_ManualTake(0);ADVR_ManualInsert(0);}
    ADVR_Assert(r.wi_clip==2 && r.advr_ssg_open,"SSG stays open after loading both barrels");
    r.advr_reload_until=r.advr_cooldown=0;ADVR_SsgToggle(1);ADVR_Assert(!r.advr_ssg_open && r.wi_clip==2,"closing keeps two live shells");
    ADVR_ManualRefund();r=self.advr_main=ADVR_Record(IT_NAILGUN);self.advr_off=world;r.wi_clip=0;r.advr_mag_absent=0;r.advr_reload_until=0;
    self.ammo_nails=60;self.advr_round_guard[0]=0;ADVR_ManualTake(0);
    ADVR_Assert(!ADVR_ManualInsert(0),"empty installed magazine blocks replacement");
    ADVR_ManualEject(1);ADVR_Assert(r.advr_mag_absent && r.wi_clip==0,"manual eject removes empty magazine");
    r.advr_reload_until=0;ADVR_Assert(ADVR_ManualInsert(0)>0 && !r.advr_mag_absent,"fresh magazine seats after eject");
    r.wi_clip=0;r.advr_cooldown=r.advr_reload_until=r.advr_dry_next=0;self.button0=1;self.advr_fg_rearm[1]=0;
    ADVR_Fire(1);ADVR_Assert(r.advr_dry_next>time && !r.advr_mag_absent,"dry fire clicks without ejecting");self.button0=0;
    // D-pad Left follows the same edge-triggered path, without ejecting the right weapon.
    p=self.advr_off=ADVR_Record(IT_SUPER_NAILGUN);p.wi_clip=7;p.advr_mag_absent=0;p.advr_reload_until=0;
    self.vrbits0=0;self.advr_round_secondary[0]=self.advr_round_secondary[1]=0;
    self.impulse=44;ADVR_ManualFrame();self.impulse=0;
    ADVR_Assert(p.advr_mag_absent && p.wi_clip==1 && !r.advr_mag_absent,"D-pad Left ejects only the left-hand magazine");
    p.advr_weapon=IT_SUPER_SHOTGUN;p.advr_kind=0;p.advr_ssg_open=0;p.advr_ssg_spent=2;p.advr_reload_until=p.advr_cooldown=p.advr_animtime=0;
    self.advr_round_secondary[0]=0;self.impulse=44;ADVR_ManualFrame();self.impulse=0;
    ADVR_Assert(p.advr_ssg_open && p.advr_ssg_spent==0,"D-pad Left opens the left SSG and ejects spent shells");
    for(h=0;h<2;h=h+1){
        ADVR_Reset();self.advr_initialized=1;self.ammo_cells=60;
        p=find(world,classname,"advr_reload_round");while(p){remove(p);p=find(world,classname,"advr_reload_round");}
        r=ADVR_Record(IT_LIGHTNING);r.advr_kind=ADVR_PLASMA;ADVR_SetHand(h,r);
        r.wi_clip=7;r.advr_reload_until=0;ADVR_AmmoSet(r,ADVR_AmmoEntry(7,2,1.1));
        ADVR_ManualEject(h);p=find(world,classname,"advr_reload_round");
        makevectors(ADVR_Angles(h));
        ADVR_Assert(p.model=="progs/vr_mag_light.mdl" && p.velocity*v_up>60 && p.advr_round_count==6,"plasma cylinder ejects upward with its remaining charge");
        ADVR_Assert(r.advr_mag_absent && r.wi_clip==1,"plasma retains charge after the cylinder is removed");
        self.advr_round_guard[1-h]=0;ADVR_ManualCatch(p,1-h);r.advr_reload_until=0;ADVR_ManualInsert(1-h);
        ADVR_Assert(!r.advr_mag_absent && r.wi_clip==7 && self.ammo_cells==60 && ADVR_AmmoDigit(r.advr_ammo,2)==2,"plasma cylinder reinsertion preserves charge and enchantment");
        r.wi_clip=0;ADVR_AmmoSet(r,"");r.advr_reload_until=0;ADVR_ManualEject(h);
        p=find(world,classname,"advr_reload_round");makevectors(ADVR_Angles(h));
        ADVR_Assert(p.advr_round_count==0 && p.velocity*v_up>60,"empty plasma cell also ejects upward");
    }
    ADVR_TestMagazinePull();
    ADVR_Reset();cvar_set("vr_reload_mode",ftos(mode));bprint("ADVR MANUAL RELOAD PASS\n");
};

void() ADVR_TestManualView = {
    ADVR_Reset();self.advr_initialized=1;self.health=100;self.flags=self.flags | FL_GODMODE;
    cvar_set("vr_reload_mode","3");self.items=IT_NAILGUN;self.moditems=0;self.ammo_nails=100;
    self.advr_main=ADVR_Record(IT_NAILGUN);self.advr_main.wi_clip=0;
    ADVR_ManualTake(0);ADVR_Sync();
};
void() ADVR_TestManualInput = {
    ADVR_TestManualView();ADVR_ManualRefund();
    self.advr_round_guard[0]=0;ADVR_Sync();
};
void() ADVR_TestManualCheck = {
    dprint("MANUAL INPUT clip=");dprint(ftos(self.advr_main.wi_clip));dprint(" ammo=");dprint(ftos(self.ammo_nails));
    dprint(" hand=");dprint(ftos(self.advr_round[0].advr_round_count));dprint(" port=");dprint(vtos(self.loadportpos));dprint("\n");
    ADVR_Assert(self.advr_main.wi_clip==24 && self.ammo_nails==100 && !self.advr_round[0],"controller pouch-to-port reload");
    bprint("ADVR MANUAL INPUT PASS\n");
};
void() ADVR_TestManualEjectCheck = {
    local entity p;local float n;
    p=find(world,classname,"advr_reload_round");
    while(p){if(p.advr_round_type==2)n=n+p.advr_round_count;p=find(p,classname,"advr_reload_round");}
    ADVR_Assert(self.advr_main.wi_clip==0 && self.ammo_nails==76 && n==24,"secondary button ejects physical magazine");
    bprint("ADVR MANUAL EJECT INPUT PASS\n");
};

// Mock-controller fixtures: the tests act through the real pouch/port/button path.
void() ADVR_TestSsgInput = {
    ADVR_Reset();self.advr_initialized=1;self.health=100;self.flags=self.flags | FL_GODMODE;
    cvar_set("vr_reload_mode","3");self.items=IT_SUPER_SHOTGUN;self.moditems=0;self.ammo_shells=30;
    self.advr_main=ADVR_Record(IT_SUPER_SHOTGUN);self.advr_main.wi_clip=0;
    self.advr_main.advr_ssg_spent=2;self.advr_round_guard[0]=0;ADVR_Sync();
};
void() ADVR_TestSsgOpenCheck = {
    ADVR_Assert(self.advr_main.advr_ssg_open && !self.advr_main.advr_ssg_spent,"button opens breech and ejects spent shells");
    bprint("ADVR SSG OPEN INPUT PASS\n");
};
void() ADVR_TestSsgLoadedCheck = {
    local entity r;local float n;
    r=self.advr_main;n=self.ammo_shells;
    ADVR_Assert(r.advr_ssg_open && r.wi_clip==2 && n==30,"open breech accepts pair at rendered load point");
    self.advr_fg_rearm[1]=0;self.button0=1;r.advr_cooldown=r.advr_reload_until=0;ADVR_Fire(1);self.button0=0;
    ADVR_Assert(r.wi_clip==2 && self.ammo_shells==n,"open loaded SSG cannot fire");
    bprint("ADVR SSG LOAD INPUT PASS\n");
};
void() ADVR_TestSsgClosedCheck = {
    ADVR_Assert(!self.advr_main.advr_ssg_open && self.advr_main.wi_clip==2,"flick closes loaded breech");
    bprint("ADVR SSG CLOSE INPUT PASS\n");
};
void() ADVR_TestWidowInput = {
    ADVR_TestSsgInput();self.advr_main.advr_kind=ADVR_WIDOWMAKER;self.advr_main.advr_ssg_spent=0;
    self.ammo_shells=60;ADVR_Sync();
};
void() ADVR_TestWidowLoadCheck = {
    ADVR_Assert(self.advr_main.wi_clip==24 && self.ammo_shells==60 && !self.advr_round[0],"Widowmaker pouch-to-port magazine reload");
    bprint("ADVR WIDOW MAG INPUT PASS\n");
};

void() ADVR_TestManualRelease = {
    local float mode,gripmode,h,k,w,before;local entity r,p;
    mode=cvar("vr_reload_mode");gripmode=cvar("vr_weapon_grip_mode");cvar_set("vr_reload_mode","3");
    for(h=0;h<2;h=h+1)for(k=0;k<2;k=k+1)for(w=0;w<2;w=w+1){
        ADVR_Reset();self.advr_initialized=1;self.health=100;self.ammo_shells=self.ammo_nails=80;
        self.vrbits0=16384;cvar_set("vr_weapon_grip_mode",ftos(k));
        r=ADVR_Record(IT_SHOTGUN);if(w)r.advr_weapon=IT_NAILGUN;r.wi_clip=0;r.advr_mag_absent=1;
        if(h)self.advr_off=r;else self.advr_main=r;
        self.handpos='40 20 50';self.offhandpos='-40 20 50';self.ammopouchpos='0 0 0';
        self.loadportpos=self.offloadportpos='0 100 50';self.advr_round_guard[h]=0;
        if(h)self.vrbits0=self.vrbits0|8;else self.vrbits0=self.vrbits0|2;
        ADVR_ManualTake(h);p=self.advr_round[h];ADVR_Assert(p!=world,"take release fixture ammo");
        self.vrbits0=16384;ADVR_ManualFrame();
        if(k){
            ADVR_Assert(self.advr_round[h]==p,"sticky initial release keeps ammo");
            // PREV can already be set by a prior server move; local edges still release.
            if(h)self.vrbits0=16384|8|2;else self.vrbits0=16384|2|4;
            ADVR_ManualFrame();
        }
        dprint(sprintf("RELEASE h=%g mode=%g mag=%g held=%g holder=%g movetype=%g oldgrip=%g\n",h,k,w,self.advr_round[h]!=world,p.advr_round_holder!=world,p.movetype,self.advr_round_grip[h]));
        ADVR_Assert(!self.advr_round[h] && !p.advr_round_holder && p.movetype==MOVETYPE_BOUNCE,"both grip modes drop held shells and magazines");
        ADVR_GripFrame(h);ADVR_Assert(!self.advr_round[h],"release cannot immediately recatch ammunition");
        self.advr_round_guard[h]=0;self.vrbits0=16384;
        if(!k){if(h)self.vrbits0=self.vrbits0|8;else self.vrbits0=self.vrbits0|2;}
        ADVR_ManualCatch(p,h);self.ammopouchpos=ADVR_Pos(h);
        if(k){if(h)self.vrbits0=self.vrbits0|8;else self.vrbits0=self.vrbits0|2;}else self.vrbits0=16384;
        ADVR_ManualFrame();ADVR_Assert(!self.advr_round[h] && ADVR_Ammo(r.advr_weapon)==80,"regrab and release at pouch refunds exactly once");
    }
    ADVR_Reset();cvar_set("vr_reload_mode",ftos(mode));cvar_set("vr_weapon_grip_mode",ftos(gripmode));
    bprint("ADVR AMMO RELEASE PASS\n");
};

void() ADVR_TestReloadBolt = {
    ADVR_TestSsgInput();self.advr_main.advr_weapon=IT_AXE;self.advr_main.advr_kind=ADVR_CROSSBOW;
    self.advr_bolts=12;ADVR_ManualTake(0);ADVR_Sync();
    ADVR_Assert(self.advr_round[0].model=="progs/advr_reload_bolt.mdl" && !self.advr_round[0].effects && !self.advr_round[0].vr_rigid,"plain held bolt has no projectile glow or physics");
    bprint("ADVR RELOAD BOLT PASS\n");
};
void() ADVR_TestReloadShells = {
    ADVR_TestSsgInput();ADVR_ManualTake(0);ADVR_Sync();
    ADVR_Assert(self.advr_round[0].advr_round_count==2 && self.advr_round[0].solid==SOLID_NOT && !self.advr_round[0].vr_rigid,"held pair is not a solid physics body");
    bprint("ADVR RELOAD SHELLS PASS\n");
};
void() ADVR_TestReloadSnail = {
    ADVR_TestManualInput();self.advr_main.advr_weapon=IT_SUPER_NAILGUN;self.advr_main.wi_clip=36;ADVR_Sync();
};

void() ADVR_TestClassicView = {
    local float i,w;local entity p;local vector org,forward,right,up;
    makevectors(self.v_viewangle);forward=v_forward;right=v_right;up=v_up;org=self.headpos;
    for(i=0;i<6;i=i+1){
        w=IT_SHOTGUN;if(i==1)w=IT_NAILGUN;if(i==2)w=IT_SUPER_NAILGUN;if(i==3)w=IT_GRENADE_LAUNCHER;if(i==4)w=IT_ROCKET_LAUNCHER;if(i==5)w=IT_LIGHTNING;
        p=spawn();p.classname="advr_model_preview";setmodel(p,ADVR_Model(w,0));
        setorigin(p,org+forward*100+right*((i-3*floor(i/3)-1)*44)+up*(12-floor(i/3)*24));
        p.angles='0 0 0';p.angles_y=self.v_viewangle_y+90;p.solid=SOLID_NOT;
    }
    dprint("ADVR CLASSIC VIEW READY\n");
};

void() ADVR_TestChargeInput = {
    ADVR_TestManualInput();self.advr_main.wi_clip=24;self.advr_main.advr_mag_absent=0;self.advr_main.advr_needs_charge=1;
    self.advr_round_guard[0]=0;ADVR_Sync();
};
// Developer-only grip preview: temp1 is the weapon item bit (1..64).
void() ADVR_TestGripView = {
    local float w;
    w=cvar("temp1");
    if(w!=1 && w!=2 && w!=4 && w!=8 && w!=16 && w!=32 && w!=64)return;
    ADVR_TestManualInput();self.advr_main.advr_weapon=w;
    self.advr_main.wi_clip=24;self.advr_main.advr_mag_absent=0;
    self.advr_main.advr_needs_charge=0;ADVR_Sync();
};
void() ADVR_TestChargeInputCheck = {
    dprint("CHARGE DETAIL main=");dprint(ftos(self.advr_main.advr_weapon));dprint(" clip=");dprint(ftos(self.advr_main.wi_clip));dprint(" held=");dprint(ftos(self.advr_charge_record[0]!=world));dprint("\n");
    dprint("CHARGE INPUT pending=");dprint(ftos(self.advr_main.advr_needs_charge));dprint(" rail=");dprint(vtos(self.chargehome));dprint(" to ");dprint(vtos(self.chargeback));dprint("\n");
    ADVR_Assert(!self.advr_main.advr_needs_charge && self.advr_main.wi_clip==24 && !self.advr_charge_record[0],"rendered rail and controller input cock actual gun");
    dprint("ADVR CHARGE INPUT PASS\n");
};

// Real controller fixture for the restored shotgun's generated receiver port.
void() ADVR_TestShotInput = {
    ADVR_TestSsgInput();self.items=IT_SHOTGUN;
    self.advr_main.advr_weapon=IT_SHOTGUN;self.advr_main.advr_ssg_spent=0;
    ADVR_Sync();
};
void() ADVR_TestShotCheck = {
    dprint(sprintf("SHOT INPUT clip=%g ammo=%g held=%g port=%v hand=%v\n",self.advr_main.wi_clip,self.ammo_shells,self.advr_round[0]!=world,self.loadportpos,self.offhandpos));
    ADVR_Assert(self.advr_main.wi_clip==1 && self.ammo_shells==30 && !self.advr_round[0],"shotgun pouch-to-rendered-receiver shell insertion");
    if(cvar("temp1")==123){
        ADVR_Assert(!self.advr_main.advr_needs_charge && !self.advr_charge_record[0],"rendered shotgun rail completes back-forward trigger cycle");
        ADVR_Assert(weaponanygrip(self,0)>0,"support hand stays attached after pump cycle");
        bprint("ADVR PUMP INPUT PASS\n");
    }
    bprint("ADVR SHOT INPUT PASS\n");
};

// Developer fixture: temp1 = weapon index (0 nail / 1 supernail / 2 plasma / 3 thunderbolt / 4 Widowmaker) + 5 * holding hand.
void() ADVR_TestBoltInput = {
    local entity r;local float h;
    ADVR_TestManualInput();r=self.advr_main;h=floor(cvar("temp1")/5);
    if(cvar("temp1")-h*5==1)r.advr_weapon=IT_SUPER_NAILGUN;
    if(cvar("temp1")-h*5==2){r.advr_weapon=IT_LIGHTNING;r.advr_kind=ADVR_PLASMA;}
    if(cvar("temp1")-h*5==3){r.advr_weapon=IT_LIGHTNING;r.advr_kind=0;}
    if(cvar("temp1")-h*5==4){r.advr_weapon=IT_SUPER_SHOTGUN;r.advr_kind=ADVR_WIDOWMAKER;}
    self.advr_main=self.advr_off=world;ADVR_SetHand(h,r);self.items=r.advr_weapon;ADVR_SetAmmo(r.advr_weapon,100);
    r.wi_clip=24;r.advr_mag_absent=0;r.advr_needs_charge=1;
    self.advr_round_guard[0]=self.advr_round_guard[1]=0;ADVR_Sync();
};
void() ADVR_TestBoltCheck = {
    local entity r;local float h;
    h=floor(cvar("temp1")/5);r=ADVR_Hand(h);
    dprint(sprintf("BOLT CHECK hand=%g weapon=%g needs=%g clip=%g pull=%g full=%g sound=%g held=%g\n",h,r.advr_weapon,r.advr_needs_charge,r.wi_clip,r.advr_charge_pull,self.advr_charge_full[1-h],r.advr_bolt_sound,self.advr_charge_record[1-h]!=world));
    ADVR_Assert(!r.advr_needs_charge && r.wi_clip==24 && !self.advr_charge_record[1-h],"integrated bolt rendered rail and controller gesture");
    ADVR_Assert(r.advr_bolt_sound,"manual pull has its own sound event");
    dprint("ADVR BOLT INPUT PASS\n");
};

// Visual/network fixture: five magazine types and an unlabelled shell.
void() ADVR_TestMagazineLabels = {
    local entity r,p;local float i,k,n;local vector at,side;
    ADVR_Reset();self.advr_initialized=1;self.health=100;
    makevectors(self.v_viewangle);at=self.headpos+v_forward*18-'0 0 10';side=v_right;
    r=spawn();
    for(i=0;i<6;i=i+1){
        k=2;if(i==1)k=3;if(i==2)k=6;if(i==3)k=7;if(i==4)k=8;if(i==5)k=0;
        self.advr_pouch_selection=k;ADVR_PouchDescriptor(r);
        n=7+i*5;if(i==0)n=0;if(i==5)n=1;
        p=ADVR_ManualProp(r,n);p.movetype=MOVETYPE_NONE;p.solid=SOLID_NOT;
        setorigin(p,at+side*((i-2.5)*4));p.angles='0 0 0';
    }
    remove(r);ADVR_Sync();dprint("ADVR MAGAZINE LABEL FIXTURE READY\n");
};

