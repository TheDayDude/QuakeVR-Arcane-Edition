// Neither idle channeling, throwing, reflected contact nor invulnerable hits pay mana.
// The damage pipeline calls this after native armor and invulnerability checks.
float(entity target,entity inflictor,entity attacker,float damage) ADVR_JudicatorHit = {
    local entity r;
    if(QVR_AD_API!=1 || damage<=0 || target.health<=0 || !(target.flags & FL_MONSTER) ||
       !(attacker.flags & FL_CLIENT) || attacker.health<=0 || inflictor!=attacker ||
       advr_attack_actor!=attacker)return 0;
    r=advr_attack_record;
    if(!r || r.advr_kind!=ADVR_JUDICATOR || (attacker.advr_main!=r && attacker.advr_off!=r) ||
       (!attacker.button0 && !attacker.button3) || attacker.mana<1)return 0;
    attacker.mana=attacker.mana-1;
    sound(attacker,CHAN_WEAPON,"judge/magic_hit.wav",0.8,ATTN_NORM);
    ADVR_Ignite(target,attacker);
    return damage;
};

void() ADVR_TestJudicatorView = {
    ADVR_TestHammerView();self.advr_main.advr_kind=ADVR_JUDICATOR;
    self.mana=20;self.button0=1;ADVR_Sync();
};
void() ADVR_TestJudicator = {
    local entity r,e,p,actor;local float hp,normalpush,n;
    ADVR_TestJudicatorView();actor=self;r=self.advr_main;
    ADVR_Assert(ADVR_RecordModel(r)=="progs/advr_judicator.mdl" && ADVR_CanParry(r),"Judicator model and parry");
    ADVR_Assert(weaponvalue(ADVR_RecordModel(r),"scale")==1,"Judicator calibrated model slot");
    p=ADVR_Restore(ADVR_PackRecord(r));ADVR_Assert(p.advr_kind==ADVR_JUDICATOR,"Judicator record encoding");remove(p);
    ADVR_SaveParms();ADVR_Reset();ADVR_LoadParms();r=self.advr_main;
    ADVR_Assert(r.advr_kind==ADVR_JUDICATOR,"Judicator level transfer");
    e=spawn();e.classtype=CT_MONJUDGE;e.gib1mdl="progs/w_judgesword.mdl";
    cvar_set("vr_enemy_drops_chance_mult","1");n=ADVR_TestDropCount();self=e;ADVR_EnemyDrop();ADVR_EnemyDrop();self=actor;
    ADVR_Assert(ADVR_TestDropCount()==n+1 && ADVR_SkipWeaponGib(e,11),"one Judicator drop replaces debris");remove(e);
    e=ADVR_HammerTestFoe();advr_attack_actor=self;advr_attack_record=r;
    self.super_damage_finished=0;self.mana=10;self.button0=0;self.button3=0;
    cvar_set("vr_push","1");cvar_set("vr_hit_push","1");cvar_set("vr_burn_time","5");cvar_set("vr_burn_damage","2");
    hp=e.health;T_Damage(e,self,self,20,DAMARMOR);normalpush=vlen(e.velocity);
    ADVR_Assert(e.health==hp-20 && self.mana==10 && !e.advr_burn,"unchanneled hit preserves mana");
    self.button0=1;hp=e.health;T_Damage(e,self,self,20,DAMARMOR);
    ADVR_Assert(e.health==hp-40 && self.mana==9 && e.advr_burn && vlen(e.velocity)>normalpush,"main trigger damage mana fire push");
    self.button0=0;self.button3=1;hp=e.health;T_Damage(e,self,self,20,DAMARMOR);
    ADVR_Assert(e.health==hp-40 && self.mana==8,"off trigger channels main-held sword");
    self.button0=1;self.button3=1;T_Damage(e,self,self,20,DAMARMOR);
    ADVR_Assert(self.mana==7,"both triggers pay only once");
    ADVR_SetHand(1,world);ADVR_SetHand(0,r);self.button3=0;hp=e.health;T_Damage(e,self,self,20,DAMARMOR);
    ADVR_Assert(e.health==hp-40 && self.mana==6,"either hand can hold sword");
    self.mana=1;hp=e.health;T_Damage(e,self,self,20,DAMARMOR);
    ADVR_Assert(e.health==hp-40 && self.mana==0,"last mana grants complete hit");
    hp=e.health;T_Damage(e,self,self,20,DAMARMOR);
    ADVR_Assert(e.health==hp-20 && self.mana==0,"empty mana falls back to normal damage");
    self.mana=5;e.flags=e.flags | FL_GODMODE;hp=e.health;T_Damage(e,self,self,20,DAMARMOR);
    ADVR_Assert(e.health==hp && self.mana==5,"invulnerable hit is free");e.flags=e.flags-FL_GODMODE;
    e.invincible_finished=time+20;T_Damage(e,self,self,20,DAMARMOR);ADVR_Assert(self.mana==5,"pentagram hit is free");e.invincible_finished=0;
    e.flags=e.flags-(e.flags & FL_MONSTER);T_Damage(e,self,self,20,DAMARMOR);ADVR_Assert(self.mana==5,"nonmonster contact is free");e.flags=e.flags | FL_MONSTER;
    p=spawn();p.classname="advr_dropped_weapon";p.weaponinst=r;hp=e.health;T_Damage(e,p,self,20,DAMARMOR);
    ADVR_Assert(e.health==hp-20 && self.mana==5,"thrown sword never channels");remove(p);
    ADVR_SetHand(0,world);T_Damage(e,self,self,20,DAMARMOR);ADVR_Assert(self.mana==5,"unheld sword cannot channel");
    if(e.advr_burn){ADVR_FireOut(e.advr_burn);}
    remove(e);advr_attack_actor=world;advr_attack_record=world;self.button0=0;self.button3=0;
    ADVR_Reset();ADVR_Sync();bprint("ADVR JUDICATOR PASS: identity, drops, saves, hands, triggers, damage, mana, ignition, push and protected hits\n");
};


