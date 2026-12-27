-- Exercise the packaged reactions. These tests observe game requests, not the rendered poses.
local function boot()
-- INSERT SCRIPT
    return {S=S,K=K,N=N,T=T,W=W,F=F,Fx=Fx,U=U,C=C,cfg=cfg,Lab=Lab,Scan=Scan,
        seed=function(n) if n then rng_state=n end return rng_state end}
end

local passed=0
local function check(label,ok)
    assert(ok,label)
    passed+=1
    print("PASS",label)
end
local function near(a,b) return math.abs(a-b)<0.0001 end
local h=string.rep("h",16)
local function start(animations)
    data,callbacks,calls,replies={},{},{},{}
    local p={x=4,hp=200,ik={},forces={},bones={},falls=0,writes=0,loaded=true,plays={},stops={},wanted={}}
    -- VISE's player for the game's own animations
    vise.anim=animations and {
        request_dict=function(dict)table.insert(p.wanted,dict) return true end,
        has_dict_loaded=function()return p.loaded end,
        play=function(ped,dict,clip,o)
            assert(#ped==16 and p.loaded)
            if p.refused then return {status="unavailable"} end
            p.clip=clip
            table.insert(p.plays,{dict=dict,clip=clip,o=o})
            return {status="playing"}
        end,
        is_playing=function(_,_,clip)return p.clip==clip end,
        stop=function(_,dict,clip)p.clip=nil table.insert(p.stops,dict.."/"..clip) end,
    } or nil
    vise.native.available=function()return true end
    replies["PED::IS_PED_HUMAN"]=function()return true end
    replies["ENTITY::DOES_ENTITY_EXIST"]=function()return true end
    replies["ENTITY::GET_ENTITY_HEALTH"]=function()return p.hp end
    replies["ENTITY::GET_ENTITY_MAX_HEALTH"]=function()return 200 end
    replies["ENTITY::SET_ENTITY_HEALTH"]=function(_,n)p.hp=n p.writes+=1 end
    replies["ENTITY::GET_ENTITY_COORDS"]=function()return p.x,6,1 end
    replies["ENTITY::GET_ENTITY_FORWARD_VECTOR"]=function()return 0,1,0 end
    replies["ENTITY::GET_OFFSET_FROM_ENTITY_IN_WORLD_COORDS"]=function(_,x,y,z)return p.x+x,6+y,1+z end
    replies["PED::IS_PED_RAGDOLL"]=function()return p.rag end
    replies["TASK::IS_PED_GETTING_UP"]=function()return p.rising end
    replies["PED::_REQUEST_RAGDOLL_FOR_PED"]=function()p.falls+=1 return not p.reject end
    replies["PED::SET_IK_TARGET"]=function(_,part,_,_,x,y,z)p.ik[part]={x,y,z} end
    replies["PED::GET_PED_BONE_COORDS"]=function(_,tag)
        local pos=p.bones[bit32.band(tag,0xffffffff)]
        if pos then return table.unpack(pos) end
        return 0,0,0
    end
    replies["PED::GET_PED_BONE_INDEX"]=function(_,tag)return bit32.band(tag,0xffffffff) end
    replies["ENTITY::APPLY_FORCE_TO_ENTITY"]=function(_,_,x,y,z,_,_,_,bone)p.forces[bone]={x,y,z} end
    local a=boot()
    a.cfg.enabled,a.cfg.guard_on,a.cfg.tough_on,a.cfg.death_buffer=true,false,false,0
    a.cfg.game_down=0 -- the game's own disabled state has its own tests
    a.cfg.hand_on_wound,a.cfg.ground_fight,a.cfg.pain_sounds=true,true,false
    a.S.now,a.S.player=10,string.rep("p",16)
    a.T.track(h)
    local t=assert(a.S.tracked[h])
    table.clear(calls)
    return a,t,p,a.K
end

for _,fatal in {false,true} do
    local a,t,p,k=start()
    local tick=if fatal then a.U.dying_tick else a.U.stun_tick
    if fatal then a.W.start_dying(t,nil,"shock",18) else a.W.start_stun(t,{zone="belly"}) end
    t.look_hand,t.wound_arm=true,k.IK_RIGHT
    a.S.now=t.phase_end
    tick(t)
    local arm=p.ik[k.IK_RIGHT]
    check("Inspection starts on the wound",t.phase=="look" and near(arm[2],6.16) and near(arm[3],1.05))
    a.S.now=t.phase_t+0.225
    p.x+=2
    tick(t)
    arm=p.ik[k.IK_RIGHT]
    check("Hand follows torso along an arc",near(arm[1],6.09) and near(arm[2],6.27) and near(arm[3],1.1625))
    check("Gaze follows hand",near(p.ik[k.IK_HEAD][3],arm[3]))
    a.S.now=t.phase_t+0.6
    tick(t)
    check("Hand comes to rest in front of face",near(p.ik[k.IK_RIGHT][3],1.5))
    a.S.now=t.phase_end-0.01
    tick(t)
    check("Hand returns before next phase",near(p.ik[k.IK_RIGHT][3],1.05))
    p.rising=true
    table.clear(p.ik)
    tick(t)
    check("No wound gesture while getting up",next(p.ik)==nil)
end

do
    local a,t,p,k=start()
    for _,pair in {{k.R_UPPERARM,k.IK_LEFT},{k.L_HAND,k.IK_RIGHT},{k.R_FOREARM,k.IK_LEFT}} do
        t.wound_tag=pair[1]
        a.W.choose_arm(t)
        check("Opposite hand holds the injured arm",t.wound_arm==pair[2])
    end
    p.bones[k.L_FOOT]={3.5,6,0.05}
    t.wound_tag=k.L_FOOT
    a.W.choose_arm(t)
    local ok,x,_,z=a.W.wound_point(t)
    check("Upright leg hold stays within reach",ok and x<p.x and z>0.8 and z<1)
    p.bones[k.CHEST]={4.06,6,1.2}
    a.W.start_buckle(t,{bone=k.CHEST})
    a.S.now=t.phase_end
    a.U.buckle_tick(t)
    p.rising=true
    a.U.buckle_tick(t)
    check("No balancing while getting up",not next(p.ik))
    p.rising=false
    a.U.buckle_tick(t)
    local x0=p.ik[k.IK_LEFT][1]
    a.S.now+=0.3
    a.U.buckle_tick(t)
    check("Free arm swings out during the step",p.ik[k.IK_LEFT][1]<x0-0.3 and p.ik[k.IK_RIGHT]~=nil)
    table.clear(p.ik)
    t.wound_tag=k.L_FOREARM
    a.W.balance(t)
    check("Injured arm stays free of the balance gesture",not p.ik[k.IK_LEFT])
    t.wound_tag=k.CHEST
    table.clear(p.ik)
    a.S.now+=0.65
    a.W.balance(t)
    check("Free arm released after catching balance",not p.ik[k.IK_LEFT] and p.ik[k.IK_RIGHT]~=nil)
    table.clear(p.ik)
    a.cfg.hand_on_wound=false
    a.W.balance(t)
    check("Hand on wound switch respected",not next(p.ik))
end

do
    local a,t,p,k=start()
    a.W.start_daze(t,"wake")
    t.next_fall,t.next_lurch,t.end_t=10,99,40
    a.cfg.daze_fall=1
    p.rising=true
    a.S.now=15
    a.U.daze_tick(t)
    check("A long get-up does not consume the first head hold",not next(p.ik) and p.falls==0)
    p.rising=false
    a.U.daze_tick(t)
    check("Concussed NPC touches head on regaining footing",t.phase=="hold" and p.ik[t.wound_arm]~=nil)
    a.S.now+=0.5
    a.U.daze_tick(t)
    check("Overdue timed fall waits for balance",p.falls==0)
    for _=1,53 do a.S.now+=0.1 a.U.daze_tick(t) end
    check("It waits until they've been on their feet for a while",p.falls==0)
    for _=1,60 do if p.falls==0 then a.S.now+=0.1 a.U.daze_tick(t) end end
    check("Timed fall can resume after recovery",p.falls==1)
end

-- A hand on the head is the game's own animation, played by VISE.
local HOLD="gameplay@locomotion@male_generic@injured@standing@generic@hold_injury@head@var0"
local function run(a,t,seconds)
    for _=1,math.floor(seconds*20+0.5) do
        a.S.now+=0.05
        if a.S.tracked[h]==t then a.U.ped(t) end
    end
end
local function headShot(a,t,p,k)
    a.cfg.head_min_s,a.cfg.head_max_s,a.cfg.head_fatal_chance,a.cfg.look_at_player=9,9,0,true
    p.bones[k.HEAD_BONE],p.bones[k.L_HAND],p.bones[k.R_HAND]={4,6,1.7},{4.12,6.05,1.65},{4.2,6,0.9}
    a.W.start_head(t,nil,"shot")
    t.mult,t.end_t=1,a.S.now+9
    table.clear(p.ik)
end
do
    local a,t,p,k=start(true)
    headShot(a,t,p,k)
    p.loaded=false
    run(a,t,0.5)
    check("A head wound asks for one of the game's head-hold sets",#p.wanted==1 and #p.plays==0
        and string.sub(p.wanted[1],1,#HOLD)==HOLD and string.find("1234",string.sub(p.wanted[1],-1),1,true)~=nil)
    p.loaded=true
    run(a,t,0.1)
    local first=p.plays[1]
    check("The hand goes up beside whatever they're doing",#p.plays==1 and first.dict==p.wanted[1] and first.clip=="intro"
        and first.o.upper_body and first.o.secondary and first.o.hold_last_frame and not first.o.loop)
    run(a,t,2)
    check("And stays on the head",#p.plays==2 and p.clip=="loop" and p.plays[2].o.loop and not p.plays[2].o.hold_last_frame)
    check("Nothing else moves the arm or turns the head away",next(p.ik)==nil)
    run(a,t,2)
    check("Seen once: which hand this set uses",#p.plays==2 and t.clasp.set.hand=="left")
    p.clip=nil
    run(a,t,1)
    check("A new task that ended it doesn't leave the arm hanging",#p.plays==3 and p.clip=="loop")
    p.rag=true
    run(a,t,0.1)
    check("Off their feet the arm is free at once",#p.stops==1 and p.stops[1]==first.dict.."/loop" and not t.clasp)
    p.rag=false
    run(a,t,0.2)
    check("Back up, the same hand returns",p.clip=="intro" and p.plays[4].dict==first.dict)
    a.T.forget(t,true,"idle")
    check("Letting someone go ends it",p.clip==nil and #p.stops==2)
end
do
    local a,t,p,k=start(true)
    a.cfg.daze_fall=0
    p.bones[k.HEAD_BONE],p.bones[k.L_HAND],p.bones[k.R_HAND]={4,6,1.7},{4.12,6.05,1.65},{4.2,6,0.9}
    a.W.start_daze(t,"bat")
    t.end_t,t.next_lurch=a.S.now+60,a.S.now+60
    run(a,t,1)
    check("Concussed people hold their head the same way",t.phase=="hold" and p.clip=="intro" and not next(p.ik))
    check("Long enough to see it",t.phase_end-a.S.now>3.5)
    run(a,t,t.phase_end-a.S.now+0.3)
    check("Then the hand comes down again",t.phase=="" and p.clip=="outro")
    t.phase_end=a.S.now+60
    run(a,t,3.6)
    check("And the arm is theirs",not t.clasp and p.clip==nil and #p.stops==1)
    a.cfg.hand_on_wound=false
    t.phase,t.phase_end="hold",a.S.now+9
    run(a,t,5)
    check("Hand on wound off: no hand on the head",not t.clasp and p.clip==nil and not next(p.ik))
end
for _,case in {"no player","not loading","refused","out of reach"} do
    local a,t,p,k=start(case~="no player")
    headShot(a,t,p,k)
    p.loaded=case~="not loading"
    p.refused=case=="refused"
    if case=="out of reach" then p.bones[k.L_HAND]={3.8,6,0.9} end
    run(a,t,if case=="not loading" then 3.2 elseif case=="out of reach" then 3 else 0.1)
    local hand=p.ik[t.wound_arm]
    local side=if t.wound_arm==k.IK_RIGHT then 0.1 else -0.1
    check("Steered to the cheek instead - "..case,hand and not t.clasp and p.clip==nil and near(hand[1],4+side)
        and near(hand[2],6.08) and near(hand[3],1.64))
end
do
    local a,t,p,k=start(true)
    p.refused=true
    for _=1,3 do
        t.clasp_no=false
        headShot(a,t,p,k)
        run(a,t,0.1)
    end
    t.clasp_no,p.refused=false,false
    headShot(a,t,p,k)
    run(a,t,1)
    check("Three refusals and it isn't tried any more",#p.plays==0 and p.ik[t.wound_arm]~=nil)
end

do
    local a,t,p=start()
    t.state,t.style,t.dying_end,t.next_lurch="dying","reel",30,10
    p.rag=true
    a.U.dying_tick(t)
    p.rag,p.rising=false,true
    a.U.dying_tick(t)
    p.rising=false
    a.U.dying_tick(t)
    check("No lurch or queued shove on the ground or during get-up",p.falls==0 and #a.S.pushes==0)
    p.reject=true
    for _=1,60 do if p.falls==0 then a.S.now+=0.1 a.U.dying_tick(t) end end
    check("Rejected stumble leaves no delayed push",p.falls==1 and #a.S.pushes==0 and not t.need_task)
    t.phase,t.phase_end,t.end_t="up",10,20
    p.rising=true
    a.U.rise_tick(t)
    check("Get-up timeout won't interrupt an active get-up",p.falls==1 and t.phase=="up")
end

for _,hz in {20,60,120} do
    local a,t,p=start()
    p.rising=true
    a.F.ground_hit(t)
    a.seed(2)
    for _=1,hz do a.S.now+=1/hz a.F.floor_tick(t) end
    check("Nothing left to chance while someone gets up at "..hz.." Hz",p.falls==0 and a.seed()==2 and t.fx=="")
end

-- A face-up skeleton with both arms initially resting beside the body.
local function lying()
    local a,t,p,k=start()
    p.rag=true
    p.bones={
        [k.L_UPPERARM]={3.8,6,1}, [k.R_UPPERARM]={4.2,6,1},
        [k.L_FOREARM]={3.8,6.3,1}, [k.R_FOREARM]={4.2,6.3,1},
        [k.L_HAND]={3.8,6.6,1}, [k.R_HAND]={4.2,6.6,1},
        [k.HEAD_BONE]={4,5.78,1}, [k.NECK_BONE]={4,5.98,1},
        [k.CHEST]={4,6.08,1}, [k.PELVIS]={4,6.48,1},
        [k.L_FOOT]={3.9,7.5,1}, [k.R_FOOT]={4.1,7.5,1},
    }
    return a,t,p,k
end

do
    local a,t,p,k=lying()
    a.Fx.start(t,"cover",2)
    local aims={}
    a.Fx.lift=function(_,hand,x,y,z,power) aims[hand]={x,y,z,power} return 1 end
    a.Fx.tick(t)
    check("Guard begins gently",aims[k.R_HAND][4]==0)
    a.S.now+=0.25
    a.Fx.tick(t)
    check("Hands guard opposite sides",near(aims[k.R_HAND][1]-aims[k.L_HAND][1],0.22) and aims[k.R_HAND][4]==1)
    p.bones[k.L_UPPERARM],p.bones[k.R_UPPERARM]={4,6,0.8},{4,6,1.2}
    a.Fx.tick(t)
    check("Guard rotates with shoulders",aims[k.L_HAND][3]>=1 and aims[k.R_HAND][3]>aims[k.L_HAND][3])
    a.S.now=t.fx_end-0.1
    a.Fx.tick(t)
    check("Guard eases off before release",aims[k.R_HAND][4]<0.25)
    p.bones[k.L_UPPERARM]=nil
    table.clear(aims)
    a.Fx.tick(t)
    check("Missing shoulder gives no false target",not next(aims))
    a.Fx.start(t,"reach",2)
    a.S.now+=0.5
    a.Fx.tick(t)
    check("One arm reaches at full strength",aims[t.fx_arm][4]==1)
    a.S.now=t.fx_end-0.1
    a.Fx.tick(t)
    check("Reaching arm relaxes before expiry",aims[t.fx_arm][4]<0.1)
end

do
    local a,t,p,k=lying()
    a.Fx.start(t,"posture",8)
    t.fx_arm=k.L_HAND
    a.S.now+=0.05*t.fx_rise
    a.Fx.tick(t)
    check("One elbow leads the knockout pose",p.forces[k.L_FOREARM][3]>0 and near(p.forces[k.R_FOREARM][3],0))
    a.S.now=t.fx_start+t.fx_rise
    a.Fx.tick(t)
    local full=p.forces[k.L_HAND][3]
    check("Both wrists reach the hold together",full>0 and near(full,p.forces[k.R_HAND][3]))
    a.S.now=t.fx_end-0.05
    a.Fx.tick(t)
    check("Arms lose support naturally before the hold ends",p.forces[k.L_HAND][3]<full*0.05)
    table.clear(p.forces)
    a.S.now=t.fx_end
    a.Fx.tick(t)
    check("No impulse after expiry",t.fx=="" and not next(p.forces))
    p.bones[k.PELVIS]={4,5.5,1}
    a.Fx.start(t,"posture",8)
    a.S.now+=t.fx_rise
    a.Fx.tick(t)
    check("Face down arms do not lift behind the back",p.forces[k.L_HAND][3]<=0 and p.forces[k.R_HAND][3]<=0)
    check("Pose changes do not write health",p.writes==0)
end

do
    local function sample(hz)
        local a,t,p,k=lying()
        a.Fx.start(t,"seize",4)
        for step=1,hz/2 do
            a.S.now=t.fx_start+step/hz
            a.Fx.tick(t)
        end
        return p.forces[k.L_FOOT][3]
    end
    local z=sample(30)
    check("Tremor phase follows elapsed game time",math.abs(z)>0.001 and near(z,sample(60)) and near(z,sample(120)))
end

do
    local a,t,p,k=lying()
    a.Fx.start(t,"cover",2)
    a.S.now+=0.3
    t.fall_air=true
    a.Fx.tick(t)
    check("No cover pushes during a fall",not next(p.forces) and #a.S.pushes==0)
    t.fall_air,t.mount=false,{}
    a.Fx.tick(t)
    check("Mounted sequence retains control",not next(p.forces) and #a.S.pushes==0)
    t.mount=nil
    a.C.mode="blood"
    t.wound_tag,t.phase_t=k.CHEST,a.S.now
    a.W.balance(t)
    a.Fx.tick(t)
    a.W.lurch(t,1,300)
    check("Fight Club blocks gestures, ragdoll and delayed forces",not next(p.forces) and not next(p.ik)
        and p.falls==0 and #a.S.pushes==0 and p.writes==0)
end

-- A vehicle driving off should break contact without polling for it every frame.
local function support()
    local a,t,p,k=start()
    t.state,t.brace,t.brace_car,t.phase_t="rocked","go",true,a.S.now
    t.car_x,t.car_y,t.end_t,t.next_lurch=4,6.55,16,99
    a.F.wall_ok=true
    p.probes=0
    a.F.ray=function(_,_,_,z,_,_,_,mask)
        p.probes+=1
        p.mask=mask
        return not p.gone,4,6.57,z,0,-1,0
    end
    p.bones[k.R_UPPERARM]={4.17,6,1.42}
    return a,t,p,k
end
do
    local a,t,p,k=support()
    a.U.rocked_tick(t)
    check("Bracing uses the actual vehicle contact point",t.brace=="lean" and near(t.car_y,6.57) and p.mask==2)
    for i=1,20 do a.S.now=10+i/60 a.U.rocked_tick(t) end
    check("Held contact reuses the last surface",p.probes==1 and near(p.ik[k.IK_RIGHT][2],6.57))
    p.gone=true
    table.clear(p.ik)
    a.S.now=10.6
    a.U.rocked_tick(t)
    check("A moving car releases the hand",t.brace=="" and p.probes==2 and not next(p.ik))
end
do
    local a,t,p=support()
    t.car_y=8.8
    a.S.now=14
    a.U.rocked_tick(t)
    check("Approach timeout cannot reach through empty space",t.brace=="" and p.probes==0 and not next(p.ik))
end
do
    local a,t,p=support()
    t.brace_car=false
    a.U.rocked_tick(t)
    check("Wall brace checks the wall at hand height",p.mask==1 and t.brace=="lean" and near(t.car_z,1.25))
end
do
    local a,t,p=support()
    t.state,t.style,t.phase,t.dying_end="dying","car","approach",20
    a.U.dying_tick(t)
    check("Wounded NPC finds car support",t.phase=="lean" and t.wound_arm~=t.car_arm)
    local deadline=t.dying_end
    a.S.now+=0.6
    p.gone=true
    a.U.dying_tick(t)
    check("Lost support resumes staggering without a new injury",t.style=="stagger" and near(t.dying_end,deadline)
        and p.writes==0 and p.falls==0)
end

local function preview(a,name)
    a.cfg.test_kind=assert(table.find(a.Lab.TESTS,name))
    a.Scan.crosshair_ped=function()return h end
    if a.Lab.request("Run test") then a.Lab.run_test() end
end
do
    local a,t,p=lying()
    p.rag=false
    a.cfg.ground_fight=false
    preview(a,"Cover face")
    check("Cover preview respects Ground fight",p.falls==0 and t.fx=="")
    a.cfg.ground_fight=true
    t.mount={}
    preview(a,"Cover face")
    check("Preview leaves a mounted attack alone",p.falls==0 and t.fx=="")
    t.mount=nil
    preview(a,"Cover face")
    check("Cover preview requests a short fall without writing HP",t.fx=="cover" and p.falls==1
        and t.buffer==0 and p.writes==0 and t.state=="watch")
    p.rag=true
    a.S.now+=0.35
    a.F.watch(t,0.01)
    check("Cover preview uses actual hand forces",next(p.forces)~=nil)
    a.S.now=t.fx_end
    a.F.watch(t,0.01)
    check("Cover preview ends without a knockout or another fall",t.fx=="" and p.falls==1 and t.state=="watch")
end
do
    local a,t,p=start()
    a.cfg.grab_chance=0
    a.F.near=function()return true,4,6.55,1,0,-1 end
    a.F.wall_ok=false
    preview(a,"Brace")
    check("No brace preview when surface checks are disabled",t.state=="watch" and p.falls==0)
    a.F.wall_ok=true
    preview(a,"Brace")
    check("Brace preview bypasses only the random selection",t.brace=="go" and t.state=="rocked"
        and a.cfg.grab_chance==0 and t.buffer==0 and p.writes==0)
end
do
    local a,t,p=start()
    a.F.wall_ok=true
    a.C.mode="blood"
    preview(a,"Brace")
    preview(a,"Cover face")
    check("Both previews stay off in Fight Club",t.fx=="" and t.state=="watch" and p.falls==0 and p.writes==0)
end

print(passed,"animation checks passed")
