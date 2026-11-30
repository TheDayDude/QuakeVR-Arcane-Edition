string(entity p) ADVR_SightModel = {
    if(p.advr_kind==5)return "progs/advr_rail_launcher.mdl";
    if(p.advr_kind==1)return "progs/advr_rail_laser.mdl";
    if(p.advr_kind==3)return "progs/advr_rail_scope.mdl";
    if(p.advr_kind==4)return "progs/advr_rail_holo.mdl";
    return "progs/advr_rail_reflex.mdl";
};

void(entity p) ADVR_SightLoose = {
    p.owner=p.advr_sight_ground=p.advr_sight_record=world;
    p.nextthink=0;
    p.frame=0;p.movetype=MOVETYPE_BOUNCE;p.solid=SOLID_TRIGGER;p.vr_rigid=1;p.gravity=1;
    p.flags=p.flags-(p.flags & FL_ONGROUND);
    p.groundentity=world;p.avelocity=p.vr_spin='0 0 0';
    setmodel(p,ADVR_SightModel(p));setsize(p,'-1 -1 0','1 1 2');
    setorigin(p,p.origin);
};

// A hand or rail owns the pose. Such attachments have no independent collider.
void(entity p,float h) ADVR_SightCatch = {
    self.advr_sight_hand[h]=p;self.advr_sight_hover[h]=world;
    p.owner=self;p.advr_sight_ground=world;p.movetype=MOVETYPE_NONE;
    p.solid=SOLID_NOT;p.vr_rigid=0;p.nextthink=0;
    p.flags=p.flags-(p.flags & FL_ONGROUND);p.groundentity=world;
    p.velocity=p.avelocity=p.vr_spin='0 0 0';p.frame=0;
    p.scale=max(.1,cvar("vr_world_scale"));
    setorigin(p,ADVR_Pos(h));p.angles=ADVR_Angles(h);p.angles_x=-p.angles_x;
    ADVR_FGSet(h,world,0);haptic(h,0,.05,85,.4);
};

entity advr_sight_stock_marker;
void() ADVR_SightStock = {
    local entity p;local float i,first;local vector at;
    if(advr_sight_stock_marker.classname!="advr_sight_stock")
        advr_sight_stock_marker=find(world,classname,"advr_sight_stock");
    first=1;
    if(advr_sight_stock_marker){
        if(advr_sight_stock_marker.count>=5)return;
        first=max(3,advr_sight_stock_marker.count+1); // The original range marker already supplied the first pair.
    }else{
        advr_sight_stock_marker=spawn();advr_sight_stock_marker.classname="advr_sight_stock";
    }
    for(i=first;i<=5;i=i+1){
        p=spawn();p.classname="advr_rail_sight";p.advr_kind=i;
        at='-380 64 32'-'16 0 0'*mod(i-1,2);
        at_y=64-16*floor((i-1)/2);
        setorigin(p,at);ADVR_SightLoose(p);
    }
    advr_sight_stock_marker.count=5;
};

void(float h) ADVR_SightClearGhost = {
    if(self.advr_sight_ghost[h])remove(self.advr_sight_ghost[h]);
    self.advr_sight_ghost[h]=world;
};

void(float h) ADVR_SightRelease = {
    local entity p;
    p=self.advr_sight_hand[h];
    if(p){
        self.advr_sight_hand[h]=world;ADVR_SightLoose(p);
        if(h){p.velocity=self.handthrowvel;p.vr_spin=self.handavel;}
        else{p.velocity=self.offhandthrowvel;p.vr_spin=self.offhandavel;}
        p.avelocity=p.vr_spin*57.29578;p.advr_cooldown=time+.2;
        p.velocity=p.velocity*26.246719*max(.01,cvar("vr_world_scale"));
    }
    self.advr_sight_pull[h]=self.advr_sight_hover[h]=self.advr_sight_detached[h]=world;ADVR_SightClearGhost(h);
};

// Rebuild mounted world poses from the actual drawn weapon. The weapon record
// owns each sight, so swapping hands or holstering does not change its rail offset.
void() ADVR_SightPose = {
    local float h,kind;local entity record,p,previous;local vector rear,front,ang;
    p=find(world,classname,"advr_rail_sight");
    while(p){
        if(!p.owner && !p.advr_sight_record && !p.fg_state && !p.vr_rigid)
            ADVR_SightLoose(p);
        if(!p.owner && !p.advr_sight_record && !p.fg_state && p.solid==SOLID_BBOX){
            p.solid=SOLID_TRIGGER;setorigin(p,p.origin);
        }
        p=find(p,classname,"advr_rail_sight");
    }
    for(h=0;h<2;h=h+1){
        previous=self.advr_sight_last[h];
        if(previous && previous!=ADVR_Hand(0) && previous!=ADVR_Hand(1)){
            for(kind=0;kind<5;kind=kind+1)if(previous.advr_mounted[kind])
                if(!previous.advr_mounted[kind].advr_sight_ground)setmodel(previous.advr_mounted[kind],"");
        }
        record=ADVR_Hand(h);self.advr_sight_last[h]=record;
        if(!record || (!record.advr_mounted[0] && !record.advr_mounted[1] && !record.advr_mounted[2] && !record.advr_mounted[3] && !record.advr_mounted[4]))continue;
        rear=weaponrail(self,h,0,ADVR_RecordModel(record));
        front=weaponrail(self,h,1,ADVR_RecordModel(record));
        ang=weaponrail(self,h,2,ADVR_RecordModel(record));
        for(kind=0;kind<5;kind=kind+1){
            p=record.advr_mounted[kind];if(!p)continue;
            p.advr_sight_ground=world;p.nextthink=0;p.movetype=MOVETYPE_NONE;p.solid=SOLID_NOT;p.vr_rigid=0;
            if(rear==front){setmodel(p,"");continue;}
            if(!p.modelindex)setmodel(p,ADVR_SightModel(p));
            setorigin(p,rear+(front-rear)*p.advr_slide);p.angles=ang;p.frame=1;
        }
    }
};

float(float kind) ADVR_SightHalfLength = {
    if(kind==1)return 1.33;
    if(kind==2)return .97;
    if(kind==3)return 2.15;
    if(kind==5)return 1.60;
    return 1.12;
};

float(entity record,float kind,float slide,float length,float worldscale) ADVR_SightSpace = {
    local float i,clearance;local entity installed;
    for(i=0;i<5;i=i+1){
        installed=record.advr_mounted[i];if(!installed)continue;
        clearance=ADVR_SightHalfLength(kind)+ADVR_SightHalfLength(i+1);
        if(fabs(installed.advr_slide-slide)*length<=clearance*worldscale)return 0;
    }
    return 1;
};

float(float h,float grip,float trigger,float oldtrigger) ADVR_SightInput = {
    local entity p,r,g,item,candidate;
    local vector pos,rear,front,axis,snap,ang,lamp;
    local float reach,dist,slide,canfit,release,length,gun,worldscale;
    p=self.advr_sight_hand[h];gun=1-h;r=ADVR_Hand(gun);pos=ADVR_Pos(h);
    worldscale=max(.1,cvar("vr_world_scale"));reach=3.2*worldscale;
    if(!p){
        self.advr_sight_pull[h]=world;
        if(ADVR_Hand(h) || ADVR_HandBusy(h) || ragdollheld(self,h)>0 || ADVR_FGPulled(h) || self.advr_magic_book){
            self.advr_sight_hover[h]=world;return 0;
        }
        item=find(world,classname,"advr_rail_sight");
        while(item){
            // Target the body above the rail, with enough reach for an open palm.
            snap=item.origin;
            if(item.advr_sight_record){
                ang=item.angles;ang_x=-ang_x;makevectors(ang);snap=snap+v_up*worldscale;
            }
            dist=vlen(pos-snap);
            if(item.modelindex && dist<(item.advr_sight_record ? 5*worldscale : reach) &&
               ((!grip && r && item.advr_sight_record==r) ||
                (grip && !ADVR_OldGrip(h) && !item.advr_sight_record && !item.owner && !item.fg_state && time>=item.advr_cooldown))){
                traceline(pos,snap,TRUE,self);
                if(trace_fraction==1 || trace_ent==item){
                    if(!candidate || dist<length){candidate=item;length=dist;}
                }
            }
            item=find(item,classname,"advr_rail_sight");
        }
        if(candidate && candidate.advr_sight_record){
            if(self.advr_sight_hover[h]!=candidate || time>=self.advr_sight_hover_time[h]){
                haptic(h,0,.035,80,.3);self.advr_sight_hover_time[h]=time+.4;
            }
            self.advr_sight_hover[h]=candidate;
            if(!trigger || oldtrigger)return 0;
            r.advr_mounted[candidate.advr_kind-1]=world;candidate.advr_sight_record=world;
            self.advr_sight_detached[h]=r;self.advr_sight_bytrigger[h]=1;
            sound(self,CHAN_AUTO,"vr/reload_mag_out.wav",.45,ATTN_NORM);
        }else{
            self.advr_sight_hover[h]=world;
            if(!candidate)return 0;
            self.advr_sight_bytrigger[h]=0;self.advr_sight_detached[h]=world;
        }
        p=candidate;ADVR_SightCatch(p,h);
    }
    setorigin(p,pos);p.angles=ADVR_Angles(h);p.angles_x=-p.angles_x;
    if(self.advr_sight_bytrigger[h] && grip)self.advr_sight_bytrigger[h]=0;
    release=(!grip && (!self.advr_sight_bytrigger[h] || !trigger));
    if(r && !r.advr_mounted[p.advr_kind-1]){
        rear=weaponrail(self,gun,0,ADVR_RecordModel(r));
        front=weaponrail(self,gun,1,ADVR_RecordModel(r));
        axis=front-rear;length=vlen(axis);
        if(length>.01){
            slide=bound(0,((pos-rear)*axis)/(length*length),1);
            snap=rear+axis*slide;
            lamp=weaponrail(self,gun,3,ADVR_RecordModel(r));
            if(vlen(pos-snap)<reach && (lamp=='0 0 0' || vlen(snap-lamp)>=(2.05+ADVR_SightHalfLength(p.advr_kind))*worldscale) &&
               ADVR_SightSpace(r,p.advr_kind,slide,length,worldscale)){
                traceline(pos,snap,TRUE,self);canfit=trace_fraction==1;
                ang=weaponrail(self,gun,2,ADVR_RecordModel(r));
            }
        }
    }
    // Move clear of the rail before a removed attachment can snap back.
    if(self.advr_sight_detached[h]){
        if(!canfit || self.advr_sight_detached[h]!=r)self.advr_sight_detached[h]=world;
        else canfit=0;
    }
    if(canfit && !release){
        g=self.advr_sight_ghost[h];
        if(!g){
            g=spawn();g.classname="advr_sight_preview";self.advr_sight_ghost[h]=g;
            setmodel(g,ADVR_SightModel(p));g.alpha=.38;g.scale=worldscale;
            haptic(h,0,.02,75,.2);
        }
        g.advr_sight_record=r;g.advr_slide=slide;setorigin(g,snap);g.angles=ang;
    }else ADVR_SightClearGhost(h);
    if(release){
        if(canfit){
            self.advr_sight_hand[h]=world;p.owner=world;p.advr_sight_record=r;
            r.advr_mounted[p.advr_kind-1]=p;p.advr_slide=slide;
            setorigin(p,snap);p.angles=ang;p.frame=1;
            sound(self,CHAN_AUTO,"vr/reload_mag_in.wav",.45,ATTN_NORM);
        }else ADVR_SightRelease(h);
        self.advr_round_guard[h]=time+.15;
    }
    return 1;
};

// Each sight keeps its saved position on the weapon record. A dropped gun
// supplies its world model transform until it is caught again.
void() ADVR_SightGroundThink = {
    local entity prop;local vector rear,front;
    prop=self.advr_sight_ground;
    if(!prop || prop.weaponinst!=self.advr_sight_record)return;
    rear=weaponrail(prop.owner,0,0,prop.model,prop);
    front=weaponrail(prop.owner,0,1,prop.model,prop);
    if(front!=rear){
        setorigin(self,rear+(front-rear)*self.advr_slide);
        self.angles=weaponrail(prop.owner,0,2,prop.model,prop);
    }else setorigin(self,prop.origin);
    self.nextthink=time+.025;
};

void(entity r,entity prop) ADVR_SightDropGun = {
    local float i;local entity p;
    for(i=0;i<5;i=i+1){
        p=r.advr_mounted[i];if(!p)continue;
        p.movetype=MOVETYPE_NONE;p.solid=SOLID_NOT;p.vr_rigid=0;
        p.advr_sight_ground=prop;p.think=ADVR_SightGroundThink;p.nextthink=time+.01;
        setmodel(p,ADVR_SightModel(p));setorigin(p,prop.origin);
    }
};

// Two twelve-bit values fit exactly in a QuakeC float. Zero means absent.
float(entity r,float first) ADVR_SightPack = {
    local float kind,value,packed;
    if(!r)return 0;
    for(kind=first;kind<first+2;kind=kind+1)if(r.advr_mounted[kind]){
        value=1+rint(r.advr_mounted[kind].advr_slide*4094);
        packed=packed+value*(kind==first ? 1 : 4096);
    }
    return packed;
};

void(entity r,float packed,float first) ADVR_SightRestore = {
    local float kind,value;local entity p;
    if(!r)return;
    for(kind=first;kind<first+2;kind=kind+1){
        value=mod(packed,4096);packed=floor(packed/4096);
        if(!value)continue;
        p=spawn();p.classname="advr_rail_sight";p.advr_kind=kind+1;
        p.advr_sight_record=r;r.advr_mounted[kind]=p;p.advr_slide=(value-1)/4094;
        p.frame=1;p.scale=max(.1,cvar("vr_world_scale"));
    }
};

void() ADVR_TestRailSights = {
    local entity r,p,g;local vector rear,front,home,oldpos,target;
    local float kind;
    r=self.advr_main;rear=weaponrail(self,1,0,ADVR_RecordModel(r));
    front=weaponrail(self,1,1,ADVR_RecordModel(r));
    if(ADVR_RecordModel(r)=="progs/advr_crossbow.mdl" || r.advr_weapon==IT_SUPER_SHOTGUN && r.advr_kind!=ADVR_WIDOWMAKER){
        ADVR_Assert(rear==front,"unsupported weapon has no rail");
        bprint("RAIL UNSUPPORTED PASS\n");return;
    }
    ADVR_Assert(vlen(front-rear)>1,"both rail endpoints resolve on the equipped model");
    oldpos=self.offhandpos;
    for(kind=1;kind<=5;kind=kind+1){
        p=find(world,classname,"advr_rail_sight");
        while(p && p.advr_kind!=kind)p=find(p,classname,"advr_rail_sight");
        ADVR_Assert(p && !p.owner && !p.advr_sight_record,"range has loose sight");
        home=p.origin;self.offhandpos=home;self.vrbits0=16384|2;self.advr_round_guard[0]=0;
        ADVR_SightInput(0,1,0,0);
        ADVR_Assert(self.advr_sight_hand[0]==p,"free hand picked up the stock sight");
        self.offhandpos=rear+(front-rear)*.18;ADVR_SightInput(0,1,0,0);
        g=self.advr_sight_ghost[0];ADVR_Assert(g && g.alpha<1,"rail shows translucent model");
        target=rear+(front-rear)*.83;self.offhandpos=target;ADVR_SightInput(0,1,0,0);
        ADVR_Assert(vlen(g.origin-target)<.02,"ghost slides along rail");
        self.vrbits0=16384;ADVR_SightInput(0,0,0,0);ADVR_SightPose();
        ADVR_Assert(p.advr_sight_record==r && p.frame==1 && !self.advr_sight_ghost[0],"release mounts sight at ghost");
        self.advr_round_guard[0]=0;ADVR_SightInput(0,0,0,0);
        ADVR_Assert(self.advr_sight_hover[0]==p,"open hand hover identifies attachment");
        ADVR_SightInput(0,0,1,0);
        ADVR_Assert(self.advr_sight_hand[0]==p && !r.advr_mounted[kind-1],"trigger immediately detaches into hand");
        self.offhandpos=target+'0 0 48';ADVR_SightInput(0,0,1,1);
        ADVR_Assert(self.advr_sight_hand[0]==p && !p.advr_sight_record,"pull removes sight");
        ADVR_SightInput(0,0,0,1);ADVR_Assert(!p.owner && p.movetype==MOVETYPE_BOUNCE && p.vr_rigid,"release away drops sight");
        setorigin(p,home);p.velocity='0 0 0';
    }
    self.offhandpos=oldpos;bprint(sprintf("RAIL SIGHTS PASS %s\n",ADVR_RecordModel(r)));
};
