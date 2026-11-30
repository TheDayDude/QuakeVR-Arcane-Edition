// Death Sergeant flail: QuakeVR next's physical head calls into AD damage here.
// The handle never performs an axe swing. Physics excludes its wielder and hands.
void(entity p,float h,float speed) ADVR_FlailRattle = {
    if(p.health>0 && cvar("vr_flail_rattle")>0)
        sound(p,CHAN_AUTO,"gibs/gibchain.wav",min(1,cvar("vr_flail_rattle")*(.25+speed/25)),ATTN_NORM);
};
void(entity p,float h,entity target,vector at,vector dir,float speed,float mass) ADVR_FlailHit = {
    local entity was,r,oldactor,oldrecord;local float damage,least;
    if(p.health<=0 || !(p.flags & FL_CLIENT) || target==p || (target.flags & FL_CLIENT))return;
    least=max(0,cvar("vr_flail_min_speed"));if(speed<=least)return;
    was=self;self=p;r=ADVR_Hand(h);
    if(!r || r.advr_kind!=ADVR_FLAIL){self=was;return;}
    damage=cvar("vr_flail_damage")*mass*(speed-least);
    damage=bound(max(0,cvar("vr_flail_min_damage")),damage,max(0,cvar("vr_flail_max_damage")));
    if(damage<=0){self=was;return;}
    if(target.takedamage){
        if(target.reflectaxe){Resist_Axe(self,at);self=was;return;}
        oldactor=advr_attack_actor;oldrecord=advr_attack_record;advr_attack_actor=self;advr_attack_record=r;
        target.axhitme=1;
        ADVR_MeleeFeedback(h,target,dir*speed,-dir);
        SpawnBlood(target,at,dir*speed*26,damage);T_Damage(target,self,self,damage,DAMARMOR);
        advr_attack_actor=oldactor;advr_attack_record=oldrecord;
    }else sound(self,CHAN_AUTO,"player/axhit2.wav",.4,ATTN_NORM);
    haptic(h,0,.1,90,bound(.2,damage/150,1));self=was;
};
void() ADVR_TestFlailView = {
    ADVR_Reset();self.advr_initialized=1;self.health=100;self.flags=self.flags | FL_GODMODE;
    self.items=self.items | IT_AXE;self.advr_main=ADVR_Record(IT_AXE);self.advr_main.advr_kind=ADVR_FLAIL;ADVR_Sync();
};
void() ADVR_TestFlail = {
    local entity actor,foe,p,r,v;local float n,h,hp,packed;
    actor=self;ADVR_TestFlailView();cvar_set("vr_enemy_drops_chance_mult","1");
    foe=spawn();foe.classtype=CT_MONDSERG;foe.gib1mdl="progs/w_blueflail.mdl";setorigin(foe,self.origin+'0 96 0');
    packed=ADVR_LootType(foe,.99,0);ADVR_Assert(packed==IT_AXE+ADVR_FLAIL*65536,"Death Sergeant always drops flail at normal multiplier");
    n=ADVR_TestDropCount();self=foe;ADVR_EnemyDrop();ADVR_EnemyDrop();self=actor;
    ADVR_Assert(ADVR_TestDropCount()==n+1 && ADVR_SkipWeaponGib(foe,11),"one real flail replaces decorative debris, no duplicate death drop");
    p=find(world,classname,"advr_dropped_weapon");while(p && p.owner!=foe)p=find(p,classname,"advr_dropped_weapon");
    ADVR_Assert(p && p.weaponinst.advr_kind==ADVR_FLAIL && p.model=="progs/advr_flail_world.mdl","intact pickup has flail record");
    foe.classgroup=CG_STONE;ADVR_Assert(!ADVR_LootType(foe,0,0),"statues excluded");foe.classgroup=0;
    cvar_set("vr_enemy_drops_chance_mult","0");ADVR_Assert(!ADVR_LootType(foe,0,0),"drop toggle respected");cvar_set("vr_enemy_drops_chance_mult","1");
    for(h=0;h<2;h=h+1){
        r=ADVR_Record(IT_AXE);r.advr_kind=ADVR_FLAIL;ADVR_SetHand(h,r);ADVR_Sync();
        ADVR_Assert(ADVR_RecordModel(r)=="progs/advr_flail.mdl","held handle selected in either hand");
        v=spawn();v.health=1000;v.takedamage=DAMAGE_YES;v.solid=SOLID_BBOX;setorigin(v,self.origin+'80 0 0');
        hp=v.health;ADVR_FlailHit(self,h,v,v.origin,'1 0 0',0,3);ADVR_Assert(v.health==hp,"resting head does no damage");
        ADVR_FlailHit(self,h,v,v.origin,'1 0 0',8,3);ADVR_Assert(v.health<hp,"moving head deals damage");
        hp=self.health;ADVR_FlailHit(self,h,self,self.origin,'1 0 0',12,3);ADVR_Assert(self.health==hp,"head cannot hurt wielder");
        packed=ADVR_PackRecord(r);ADVR_Assert(ADVR_Restore(packed).advr_kind==ADVR_FLAIL,"flail kind survives record packing");
        remove(v);
    }
    self.advr_holster[0]=self.advr_main;self.advr_main=world;ADVR_SaveParms();ADVR_Reset();ADVR_LoadParms();
    ADVR_Assert(self.advr_holster[0].advr_kind==ADVR_FLAIL,"flail survives holster and map inventory transfer");
    remove(foe);ADVR_Reset();ADVR_Sync();bprint("ADVR FLAIL PASS\n");
};

void() ADVR_TestFlailDual = {
    ADVR_TestFlailView();self.advr_off=ADVR_Record(IT_AXE);
    self.advr_off.advr_kind=ADVR_FLAIL;ADVR_Sync();
};
