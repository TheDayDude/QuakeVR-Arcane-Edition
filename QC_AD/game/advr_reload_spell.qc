void() ADVR_TestMagicView;
// Spectral reload assistant. Reserve ammo becomes a real owned prop in transit;
// insertion/refund preserves the same LIFO packages as manual reloading.
float(entity r) ADVR_ReloadBlessed = {
    return self.advr_reload_spell_until>time || (r.advr_enchant_type==15 && r.advr_enchant_until>time);
};
void(entity g) ADVR_ReloadGhostEnd = {
    local entity p,r;
    if(!g)return;r=g.advr_ghost_weapon;p=g.advr_ghost_ammo;
    if(p){
        p.advr_round_holder=world;p.owner=self;
        if(ADVR_AmmoStore(p)){
            if(p.advr_round_type==5)self.advr_bolts=self.advr_bolts+p.advr_round_count;
            else ADVR_SetAmmo(p.advr_round_weapon,ADVR_Ammo(p.advr_round_weapon)+p.advr_round_count);
            remove(p);
        }else {p.movetype=MOVETYPE_BOUNCE;p.solid=SOLID_BBOX;p.vr_rigid=1;p.think=ADVR_ManualThink;p.nextthink=time+1;}
    }
    if(r && r.advr_reload_ghost==g){r.advr_reload_ghost=world;r.advr_charge_pull=0;}
    g.classname="";g.nextthink=0;remove(g);
};
void() ADVR_ReloadAssistRefund = {
    local entity g,next;
    g=find(world,classname,"advr_reload_ghost");
    while(g){next=find(g,classname,"advr_reload_ghost");if(g.owner==self)ADVR_ReloadGhostEnd(g);g=next;}
};
float(entity g) ADVR_ReloadGhostTake = {
    local entity r,p;local float available,n;
    r=g.advr_ghost_weapon;
    if(r.advr_kind==ADVR_CROSSBOW)available=self.advr_bolts;
    else available=max(0,ADVR_Ammo(r.advr_weapon)-ADVR_Loaded(r.advr_weapon));
    n=1;if(ADVR_ManualMagazine(r))n=ADVR_RecordCapacity(r);
    else if(r.advr_weapon==IT_SUPER_SHOTGUN)n=2;
    n=min(n,min(available,ADVR_RecordCapacity(r)-r.wi_clip));if(n<=0)return 0;
    p=ADVR_ManualProp(r,n);ADVR_AmmoTake(r,p,available);n=p.advr_round_count;
    if(n<=0){remove(p);return 0;}
    if(p.advr_round_type==5)self.advr_bolts=self.advr_bolts-n;
    else ADVR_SetAmmo(r.advr_weapon,ADVR_Ammo(r.advr_weapon)-n);
    ADVR_ManualModel(p);p.advr_round_holder=g;p.owner=self;p.movetype=MOVETYPE_NONE;p.solid=SOLID_NOT;p.vr_rigid=0;p.nextthink=0;
    g.advr_ghost_ammo=p;g.advr_ghost_phase=1;g.advr_ghost_time=time;
    sound(self,CHAN_AUTO,"vr/reload_pouch.wav",.4,ATTN_NORM);return 1;
};
void(entity g) ADVR_ReloadGhostStep = {
    local entity r,p;local float h,phase,f,n;local vector at,home,back;
    r=g.advr_ghost_weapon;h=g.advr_ghost_hand;
    if(self.health<=0 || intermission_running || !r || ADVR_Hand(h)!=r || !ADVR_ReloadBlessed(r)) {ADVR_ReloadGhostEnd(g);return;}
    phase=g.advr_ghost_phase;f=bound(0,(time-g.advr_ghost_time)/.65,1);
    at=ADVR_ManualPort(h);g.angles=ADVR_Angles(h);g.angles_x=-g.angles_x;
    if(phase==0){
        setorigin(g,self.ammopouchpos*(1-f)+at*f);
        if(f<1)return;
        r.advr_reload_ghost=world;r.advr_reload_until=0;
        if(ADVR_ManualSsg(r)){if(!r.advr_ssg_open)ADVR_SsgToggle(h);}
        else if(ADVR_ManualMagazine(r))ADVR_ManualEject(h);
        r.advr_reload_ghost=g;
        if(!ADVR_ReloadGhostTake(g)){ADVR_ReloadGhostEnd(g);return;}
    }else if(phase==1){
        setorigin(g,self.ammopouchpos*(1-f)+at*f);
        p=g.advr_ghost_ammo;
        if(p){setorigin(p,g.origin);p.angles=g.angles;}
        if(f<1)return;
        if(!p){ADVR_ReloadGhostEnd(g);return;}
        n=p.advr_round_count;
        if((ADVR_ManualMagazine(r) || r.advr_weapon==IT_SHOTGUN) && !r.wi_clip)r.advr_needs_charge=1;
        ADVR_AmmoInsert(r,p,n);r.wi_clip=r.wi_clip+n;r.advr_mag_absent=0;
        if(p.advr_round_type!=5)ADVR_SetAmmo(r.advr_weapon,ADVR_Ammo(r.advr_weapon)+n);
        remove(p);g.advr_ghost_ammo=world;
        sound(self,CHAN_AUTO,"vr/reload_shell_in.wav",.5,ATTN_NORM);
        if(!ADVR_ManualMagazine(r) && r.wi_clip<ADVR_RecordCapacity(r) && ADVR_ReloadGhostTake(g))return;
        g.advr_ghost_phase=2;g.advr_ghost_time=time;
        sound(self,CHAN_AUTO,"vr/bolt_pull.wav",.5,ATTN_NORM);
    }else{
        home=self.chargehome;back=self.chargeback;if(!h){home=self.offchargehome;back=self.offchargeback;}
        if(vlen(home-back)<.1 || (!ADVR_IntegratedBolt(r) && r.advr_weapon!=IT_SHOTGUN)){home=at;back=at+'0 0 2';}
        r.advr_charge_pull=1-fabs(2*f-1);setorigin(g,home+(back-home)*r.advr_charge_pull);
        if(f<1)return;
        if(ADVR_ManualSsg(r) && r.advr_ssg_open){r.advr_reload_ghost=world;r.advr_reload_until=0;r.advr_cooldown=0;ADVR_SsgToggle(h);r.advr_reload_ghost=g;}
        r.advr_needs_charge=0;r.advr_charge_pull=0;
        r.advr_reload_until=time+.15;r.advr_cooldown=max(r.advr_cooldown,r.advr_reload_until);
        self.advr_fg_rearm[h]=1; // release trigger before resuming fire
        sound(self,CHAN_AUTO,"vr/bolt_release.wav",.5,ATTN_NORM);haptic(h,0,.08,90,.4);
        ADVR_ReloadGhostEnd(g);
    }
};
void() ADVR_ReloadGhostThink = {
    local entity g;g=self;self=g.owner;ADVR_ReloadGhostStep(g);self=g;
    if(g.classname=="advr_reload_ghost")g.nextthink=time+.02;
};
float(entity r) ADVR_ReloadReserve = {
    local float n;
    if(r.advr_kind==ADVR_CROSSBOW)n=self.advr_bolts;
    else n=max(0,ADVR_Ammo(r.advr_weapon)-ADVR_Loaded(r.advr_weapon));
    return max(0,n-ADVR_AmmoReserved(r)+ADVR_AmmoTotal(self.advr_pouch[ADVR_AmmoKey(r)]));
};
void() ADVR_ReloadAssistFrame = {
    local float h;local entity r,g;
    if(self.health<=0 || intermission_running)return;
    for(h=0;h<2;h=h+1){
        r=ADVR_Hand(h);
        if(r && ADVR_ManualType(r) && ADVR_ReloadBlessed(r) && r.wi_clip<=0 && ADVR_ReloadReserve(r)>0 && !r.advr_reload_ghost && time>=r.advr_reload_until && time>=r.advr_cooldown && r.advr_animtime<=0){
            g=spawn();g.classname="advr_reload_ghost";g.owner=self;g.advr_ghost_weapon=r;g.advr_ghost_hand=h;g.advr_ghost_time=time;
            setmodel(g,"progs/advr_reload_hand.mdl");g.alpha=.45;g.movetype=MOVETYPE_NONE;g.solid=SOLID_NOT;
            setorigin(g,self.ammopouchpos);g.think=ADVR_ReloadGhostThink;g.nextthink=time+.02;r.advr_reload_ghost=g;
            r.advr_reload_until=time+1; // retry backoff if reserves are exhausted
        }
    }
};
void() ADVR_TestReloadView = {
    ADVR_Reset();self.advr_initialized=1;self.health=100;self.flags=self.flags | FL_GODMODE;
    self.ammo_nails=120;self.advr_main=ADVR_Record(IT_NAILGUN);self.advr_main.wi_clip=0;
    self.advr_reload_spell_until=time+90;ADVR_Sync();
};
void() ADVR_TestReloadSpell = {
    local float h,k,i,before,dt;local entity r,g,p,book;
    for(h=0;h<2;h=h+1)for(k=0;k<10;k=k+1){
        ADVR_Reset();self.advr_initialized=1;self.health=100;self.vrbits0=16384;
        self.ammo_shells=self.ammo_nails=self.ammo_cells=self.ammo_rockets=self.advr_bolts=100;
        self.advr_pouch_selection=k;r=spawn();ADVR_PouchDescriptor(r);ADVR_SetHand(h,r);
        r.advr_clip_ready=1;r.wi_clip=0;r.advr_enchant_type=15;r.advr_enchant_until=time+90;
        ADVR_PouchSet(k,ADVR_AmmoEntry(1,3,1));ADVR_ReloadAssistFrame();g=r.advr_reload_ghost;
        ADVR_Assert(g!=world,"reload helper starts for every firearm and either hand");
        for(i=0;i<20 && r.advr_reload_ghost;i=i+1){g.advr_ghost_time=time-1;ADVR_ReloadGhostStep(g);}
        ADVR_Assert(r.wi_clip>0 && !r.advr_needs_charge && !r.advr_mag_absent && !r.advr_ssg_open && !r.advr_reload_ghost,"helper loads and cocks/closes every weapon");
        ADVR_Assert(ADVR_AmmoDigit(r.advr_ammo,2)==3,"helper preserves first enchanted pouch round");
        if(k==9)ADVR_Assert(self.advr_bolts+r.wi_clip==100,"crossbow reload conserves reserve");
        else ADVR_Assert(ADVR_Ammo(r.advr_weapon)==100,"reload conserves total ammunition");
    }
    ADVR_Reset();self.advr_initialized=1;self.health=100;self.ammo_nails=100;
    r=self.advr_main=ADVR_Record(IT_NAILGUN);r.wi_clip=0;self.advr_reload_spell_until=time+90;
    ADVR_ReloadAssistFrame();g=r.advr_reload_ghost;g.advr_ghost_time=time-1;ADVR_ReloadGhostStep(g);
    ADVR_Assert(g.advr_ghost_ammo && self.ammo_nails<100,"helper reserves real ammo during travel");
    self.advr_reload_spell_until=0;ADVR_ReloadGhostStep(g);
    ADVR_Assert(self.ammo_nails==100 && !r.advr_reload_ghost && r.wi_clip==0,"expiry refunds traveling magazine");
    r.advr_enchant_type=15;r.advr_enchant_until=time+90;
    before=ADVR_EnchantPack(r);r.advr_enchant_until=0;ADVR_EnchantRestore(r,before);
    ADVR_Assert(r.advr_enchant_type==15 && r.advr_enchant_until==time+90,"weapon enchant preserves full duration across map packing");
    ADVR_TestMagicView();book=self.advr_off;book.advr_kind=ADVR_TOME;
    self.advr_known=16384;self.advr_spell=14;self.mana=20;self.vrbits0=16384;
    dt=frametime;frametime=.05;self.advr_magic_sticks=2;
    for(i=0;i<20;i=i+1)ADVR_MagicFrame();self.advr_magic_sticks=0;ADVR_MagicFrame();
    ADVR_Assert(self.advr_reload_spell_until==time+90 && self.mana==19,"Reload self cast costs one mana and lasts ninety seconds");
    r=self.advr_main=ADVR_Record(IT_NAILGUN);self.advr_spell=14;
    ADVR_EnchantFrame(book,1,1,0);for(i=0;i<65;i=i+1)ADVR_EnchantFrame(book,1,1,1);
    ADVR_Assert(r.advr_enchant_type==15 && r.advr_enchant_until==time+90 && self.mana==14,"Reload weapon enchant costs five mana and lasts ninety seconds");
    frametime=dt;
    ADVR_Reset();ADVR_Sync();bprint("ADVR RELOAD SPELL PASS\n");
};

