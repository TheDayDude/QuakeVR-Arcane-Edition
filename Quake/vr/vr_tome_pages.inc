// Tome page layout and hit testing share model-space rows, including mirrored books.
int tomeHoverSpell=0, tomeHoverFrame=-100;
struct TomeSpellInfo { const char* name; const char* description; const char* type; const char* duration; };
const TomeSpellInfo tomeSpells[]={
 {"Fire","Throw a fireball.\nBurns struck enemies.","Target","Impact + burning"},
 {"Lightning","Release a short beam\nof lightning.","Target","0.6 sec burst"},
 {"Frost","Freeze a broad cone\nin front of you.","Area of effect","Slow: 8 sec*"},
 {"Acid","Throw corrosive acid.\nSplash harms nearby foes.","Area of effect","Corrosion: 4 sec"},
 {"Void","Launch a seeking orb\nthat explodes on impact.","Target / area","Up to 8 sec flight"},
 {"Haste","Move and act faster.","Self","30 sec"},
 {"Protection","Gain a protective\n50-point armor ward.","Self","60 sec / depleted"},
 {"Slipstep","Blink to the previewed\nvalid destination.","Self (aimed)","Instant"},
 {"Earth Rune","Become stone. Guard,\npunch and throw boulders.","Self","70 sec"},
 {"Invisibility","Become invisible.","Self","30 sec"},
 {"Darksight","See in darkness.","Self","30 sec"},
 {"Dark Rune","Raise allies and wield\na necrotic ray.","Self / area","70 sec; allies stay"},
 {"Nether Rune","Resist fire and lava.\nWield the Hell Sword.","Self","70 sec"},
 {"Elder Rune","Unleash claws and\nempowered leaps.","Self","70 sec"},
 {"Reload","A spectral hand reloads\nempty firearms for you.","Self","90 sec"}
};
const int tomeOrder[]={0,1,2,3,4,5,6,7,9,10,14,8,11,12,13};
int tomeRaySpell(const glm::vec3& origin,const glm::vec3& direction,const glm::vec3& center,
    const glm::vec3& right,const glm::vec3& up,float unit,int known)
{
    const glm::vec3 n=glm::normalize(glm::cross(right,up));
    const float denom=glm::dot(direction,n);
    if(denom>=-.05f || glm::dot(origin-center,n)<=0.f)return -1;
    const float distance=glm::dot(center-origin,n)/denom;
    if(distance<0.f || distance>=40.f*unit)return -1;
    const glm::vec3 hit=origin+direction*distance;
    const float x=4.65f+glm::dot(hit-center,up)/unit;
    if(fabsf(glm::dot(hit-center,right)/unit)>=2.8f)return -1;
    int row=0;
    for(int spell:tomeOrder)if(known & (1<<spell)) {
        if(fabsf(x-(7.3f-row*.39f))<.195f)return spell;
        row++;
    }
    return -1;
}
void queueTomePages(const view::ViewEntity& ve,int hand)
{
    const bool debug=(cl.stats[STAT_QVR_MAGIC_TOMES] & (hand==HAND_MAIN ? 2 : 1))!=0;
    const int known=debug ? 32767 : cl.stats[STAT_QVR_MAGIC_KNOWN];
    const int selected=std::max(0,std::min(ve.ent.frame,14));
    const float flip=ve.mirrored ? -1.f : 1.f;
    auto point=[&](float x,float y){return view::modelPoint(ve,{x,y*flip,3.25f+fabsf(y)*.12f});};
    const glm::vec3 up=glm::normalize(point(5,3.3f)-point(4,3.3f));
    const float unit=glm::length(point(5,3.3f)-point(4,3.3f));
    auto ink=[&](const char* text,float x,float y,float size=0.28f){
        const glm::vec3 right=glm::normalize(point(x,y-.1f)-point(x,y+.1f));
        const glm::vec3 normal=glm::normalize(glm::cross(right,up));
        int longest=0,length=0;for(const char* c=text;*c;c++){if(*c=='\n')length=0;else longest=std::max(longest,++length);}
        size=std::min(size,5.55f/static_cast<float>(std::max(1,longest)));
        int count=1;for(const char* c=text;*c;c++)if(*c=='\n')count++;
        const float leading=size*1.45f;
        const char* begin=text;
        for(int row=0;row<count;row++) {
            const char* end=strchr(begin,'\n');if(!end)end=begin+strlen(begin);
            char part[128];const int len=std::min(static_cast<int>(end-begin),127);
            memcpy(part,begin,len);part[len]=0;
            text3d::queue(part,point(x+(count-1)*leading*.5f-row*leading,y),
                hands::anglesFromVectors(-normal,up),text3d::Align::Centre,size*unit/8.f,false,true);
            begin=*end ? end+1 : end;
        }
    };
    // Ray along the calibrated empty hand's fingers; the trigger click is validated in QC.
    if(tomeHoverFrame!=host_framecount){tomeHoverSpell=0;tomeHoverFrame=host_framecount;}
    int hover=-1;
    const auto& hs=hands::current();view::EmptyHand finger;
    const auto* other=weapons::heldModel(1-hand);
    if((!other || !strcmp(other->name,"progs/hand.mdl")) && view::emptyHandPose(hs,1-hand,finger)) {
        const glm::vec3 origin=finger.wrist+finger.forward*2.f;
        const glm::vec3 right=glm::normalize(point(4.65f,3.2f)-point(4.65f,3.4f));
        hover=tomeRaySpell(origin,finger.forward,point(4.65f,3.35f),right,up,unit,known);
    }
    if(hover>=0)tomeHoverSpell=hover+1;
    char line[128];
    if(debug)q_snprintf(line,sizeof(line),"Mana: Unlimited");
    else q_snprintf(line,sizeof(line),"Mana: %d / %d",cl.stats[hand==HAND_MAIN ? STAT_QVR_AMMOCOUNTER : STAT_QVR_AMMOCOUNTER2],cl.stats[STAT_QVR_MAGIC_MAX]);
    ink(line,8.35f,3.35f);
    int row=0;
    for(int spell:tomeOrder)if(known & (1<<spell)) {
        q_snprintf(line,sizeof(line),"%c%c %s",hover==spell ? '*' : ' ',selected==spell ? '>' : ' ',tomeSpells[spell].name);
        const char* keys[]={"U","D","L","R"};
        for(int k=0;k<4;k++)if(((cl.stats[STAT_QVR_MAGIC_FAVORITES1]>>(4*k))&15)==spell+1)
            q_snprintf(line+strlen(line),sizeof(line)-strlen(line)," [%s]",keys[k]);
        ink(line,7.3f-row*.39f,3.35f,.29f);row++;
    }
    if(!row)ink("No spells learned yet",6.5f,3.35f);
    ink("Trigger: next spell",1.2f,3.35f,.25f);
    ink("Point + trigger: select",.9f,3.35f,.25f);
    ink("D-pad hold: favorite",.6f,3.35f,.25f);
    const auto& info=tomeSpells[selected];
    const bool rune=selected==8 || (selected>=11 && selected<=13);
    const bool ammo=selected<=4 || selected==7;
    ink(info.name,8.35f,-3.35f,.25f);
    ink(info.description,7.65f,-3.35f,.25f);
    q_snprintf(line,sizeof(line),"Cast: %s",info.type);ink(line,6.85f,-3.35f,.25f);
    if(selected==0)q_snprintf(line,sizeof(line),"Burn: %g sec (if dry)",Cvar_VariableValue("vr_burn_time"));
    else q_snprintf(line,sizeof(line),"Duration: %s",info.duration);ink(line,6.5f,-3.35f,.23f);
    q_snprintf(line,sizeof(line),"Cost: %d mana",debug ? 0 : rune ? 30 : 1);ink(line,6.15f,-3.35f,.25f);
    if(rune)ink("Weapon enchant: N/A",5.55f,-3.35f,.25f);
    else {q_snprintf(line,sizeof(line),"Weapon: %d mana / %d sec",debug ? 0 : 5,selected==14 ? 90 : selected==6 ? 60 : 30);ink(line,5.55f,-3.35f,.25f);}
    if(ammo){
        q_snprintf(line,sizeof(line),"Ammo: %g mag / %g round",debug ? 0. : Cvar_VariableValue("vr_ad_ammo_enchant_mag_cost"),debug ? 0. : Cvar_VariableValue("vr_ad_ammo_enchant_round_cost"));
        ink(line,5.15f,-3.35f,.25f);ink("Ammo: permanent",4.82f,-3.35f,.25f);
    }else ink("Ammo enchant: N/A",5.15f,-3.35f,.25f);
    if(selected==2)ink("*Stone foes: 4 sec slow",4.4f,-3.35f,.23f);
    ink("HOW TO CAST",3.7f,-3.35f,.22f);
    ink(rune ? "Empty hand: grip 3 sec.\nRelease to cast." : selected>=5 ? "Empty hand: grip.\nAt pulse: let go." : "Empty hand: grip.\nAt pulse: throw + let go.",3.15f,-3.35f,.25f);
    ink("HOW TO ENCHANT",2.35f,-3.35f,.22f);
    ink("Hold item + tome.\nItem stick: hold 3 sec.",1.65f,-3.35f,.25f);
    ink("Tome stick: cycle pouch",.6f,-3.35f,.25f);
}


