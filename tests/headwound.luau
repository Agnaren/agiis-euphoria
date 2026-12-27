-- Shots to the head: how often they kill on each preset, and the people who keep getting up until they can't.
local function boot()
-- INSERT SCRIPT
    return {S=S,T=T,U=U,N=N,W=W,B=B,F=F,Nl=Nl,Wp=Wp,Scan=Scan,Rl=Rl,K=K,M=M,Fd=W.Fd,cfg=cfg,defaults=DEFAULTS,compat=compat,presets=PRESETS,
        same=same_value,lab=Lab}
end

local passed=0
local function check(label,ok)
    assert(ok,label)
    passed+=1
    print("PASS",label)
end
local player=string.rep("p",16)
local h=string.format("%016d",1)
local HEAD,CHEST=0x34C53E77,0x2B3FA955

-- One person, limp for as long as the mod asks, then a second and a half of getting up.
local function start(options,preset)
    data,callbacks,calls,replies={},{},{},{}
    local p={hp=200,mx=200,logs={},rag=0,block=0,up=0,bone=HEAD,cries=0,drops=0,pools=0,walks=0,hand=false,hands=0,y=6,drunk=false,dropped=0,armour=0,asks=0}
    vise.native.available=function()return true end
    vise.log=function(s)table.insert(p.logs,s)end
    vise.anim={request_dict=function()return true end,has_dict_loaded=function()return true end,dict_exists=function()return true end,
        play=function(_,_,clip)p.hand=clip~="outro" if clip=="intro" then p.hands+=1 end return {status="playing"} end,
        is_playing=function()return p.hand end,stop=function()p.hand=false end}
    local a
    local function limp()return p.rag>a.S.now or (p.lying and (p.block>a.S.now or p.stuck~=nil))end
    p.limp=limp
    replies["PLAYER::PLAYER_PED_ID"]=function()return player end
    replies["PED::IS_PED_HUMAN"]=function()return true end
    replies["ENTITY::DOES_ENTITY_EXIST"]=function()return true end
    replies["ENTITY::IS_ENTITY_DEAD"]=function(k)return k==h and p.hp<=0 end
    replies["PED::IS_PED_DEAD_OR_DYING"]=function(k)return k==h and p.hp<=0 end
    replies["ENTITY::GET_ENTITY_COORDS"]=function(k)if k==player then return 0,0,1 end return p.y,0,if limp() then 0.2 else 1 end
    replies["ENTITY::GET_ENTITY_FORWARD_VECTOR"]=function()return 0,1,0 end
    replies["ENTITY::GET_ENTITY_HEIGHT_ABOVE_GROUND"]=function(k)return if k==h and limp() then 0.2 else 1 end
    replies["ENTITY::GET_ENTITY_HEALTH"]=function(k)return if k==h then p.hp else 200 end
    replies["ENTITY::GET_ENTITY_MAX_HEALTH"]=function(k)return if k==h then p.mx else 200 end
    replies["ENTITY::SET_ENTITY_HEALTH"]=function(_,n)p.hp=n end
    replies["ENTITY::SET_ENTITY_MAX_HEALTH"]=function(_,n)p.mx=n end
    replies["PED::SET_PED_MAX_HEALTH"]=function(_,n)p.mx=n end
    replies["ENTITY::HAS_ENTITY_BEEN_DAMAGED_BY_ENTITY"]=function(_,by)return by==player and p.rec==true end
    replies["ENTITY::CLEAR_ENTITY_LAST_DAMAGE_ENTITY"]=function()p.rec=false end
    replies["ENTITY::GET_ENTITY_CAN_BE_DAMAGED"]=function()return true end
    replies["ENTITY::GET_ENTITY_PROOFS"]=function()return 0 end
    replies["ENTITY::IS_ENTITY_ATTACHED"]=function(k)return k==h and p.carried==true end
    replies["PED::GET_PED_RELATIONSHIP_GROUP_HASH"]=function()return 0xF50C2F4A end
    replies["PED::_GET_PED_TOTAL_ARMOUR"]=function()return p.armour end
    replies["PED::GET_PED_LAST_DAMAGE_BONE"]=function(_,out)buffer.writeu32(out,0,p.bone)return true end
    replies["PED::GET_PED_BONE_COORDS"]=function(_,b)
        if b<0 then b+=4294967296 end
        if b==HEAD or (p.hand and b==0xB35ABA83) then return p.y,0,if limp() then 0.2 else 1.6 end
        return p.y,0,if limp() then 0.2 else 1
    end
    replies["PED::IS_PED_RAGDOLL"]=function(k)return k==h and limp()end
    replies["TASK::IS_PED_GETTING_UP"]=function(k)return k==h and not limp() and p.up>a.S.now end
    replies["PED::_REQUEST_RAGDOLL_FOR_PED"]=function(_,req)
        p.asks+=1
        if p.stiff then return true end
        if p.stuck and buffer.readi32(req,4)<=500 then p.stuck=if p.stuck>1 then p.stuck-1 else nil end
        p.rag=a.S.now+buffer.readi32(req,4)/1000 p.lying=true
        return true
    end
    replies["PED::_BLOCK_PED_GETUP_FOR_TIME"]=function(_,ms)p.block=a.S.now+ms/1000 end
    replies["PED::_UNBLOCK_PED_GETUP"]=function()p.block=0 end
    replies["PED::_SET_PED_DRUNKNESS"]=function(_,on)p.drunk=on end
    replies["AUDIO::PLAY_PAIN"]=function()p.cries+=1 end
    replies["AUDIO::DISABLE_PED_PAIN_AUDIO"]=function(_,on)p.quiet=on end
    replies["TASK::TASK_GO_TO_COORD_ANY_MEANS"]=function()p.walks+=1 p.going=true end
    replies["WEAPON::MAKE_PED_DROP_WEAPON"]=function()p.dropped+=1 return string.rep("0",16) end
    replies["GRAPHICS::_ADD_BLOOD_POOL_AT_COORDS_WITH_PARAMS"]=function()p.drops+=1 end
    replies["GRAPHICS::_ADD_BLOOD_POOLS_FOR_PED"]=function()p.pools+=1 end
    a=boot()
    if preset then a.M.load_preset(preset) end
    a.cfg.enabled,a.cfg.guard_on,a.cfg.tough_on,a.cfg.log_hits=true,false,false,true
    a.cfg.game_down=0 -- the game's own disabled state has its own tests
    a.cfg.head_instant,a.cfg.hs_again,a.cfg.head_fatal_chance,a.cfg.head_max=0,1,1,10
    for _,k in {"pi_head","sm_head","ri_head","sg_head","ot_head"} do a.cfg[k]=1 end
    a.cfg.w_hs_stand,a.cfg.head_reflex=3.5,0
    for k,v in options or {} do a.cfg[k]=v end
    local s=a.S
    s.now,s.real,s.player,s.weapon_cls,s.weapon,s.gun=10,10,player,"gun",0x1B06D571,1
    s.shot_t,s.melee_t,s.px,s.py,s.pz=-10,-10,0,0,1
    a.T.track(h)
    local t=assert(s.tracked[h])
    function p.step()
        s.now+=0.04 s.real+=0.04 s.dtw=0.04 t.dtw=0.04
        if p.lying and not limp() then
            if not p.rising then p.up=s.now+1.5 p.rising=true
            elseif p.up<=s.now then p.lying,p.rising=false,false end
        elseif limp() then p.rising=false end
        if p.going and not limp() and p.up<=s.now then p.y+=0.7*0.04 end
        if s.tracked[h]==t then a.U.ped(t) end
    end
    function p.run(seconds,stop)
        for _=1,math.floor(seconds/0.04+0.5) do
            p.step()
            if s.tracked[h]~=t or (stop and stop()) then return true end
        end
        return false
    end
    function p.hit(damage,bone,cls)
        s.weapon_cls=cls or "gun"
        if s.weapon_cls=="gun" then s.shot_t=s.now else s.melee_t=s.now end
        a.Scan.on_h,a.Scan.on_t=h,s.now
        p.bone,p.rec=bone or HEAD,true
        p.hp-=damage
        p.step()
        p.rec=false
    end
    function p.phase()return if s.tracked[h]~=t then "gone" elseif t.state=="fade" then t.phase else t.state end
    function p.till(phase,seconds)p.run(seconds or 20,function()return p.phase()==phase end) return p.phase()==phase end
    function p.said(text)return string.find(table.concat(p.logs,"\n"),text,1,true)~=nil end
    p.run(0.2)
    return a,p,t
end

-- From the shot to the end -----------------------------------------------------------------------------
do
    local a,p,t=start(nil,3)
    p.hit(60)
    check("Shot in the head: down, but not dead",p.phase()=="lie" and p.limp() and p.hp>0 and p.said("shot in the head: gets up"))
    check("Quiet, unarmed and left alone by the game's own ideas",p.quiet==true and p.dropped==1 and t.took_control)
    check("Two to five times on Brutal",t.ups_max>=2 and t.ups_max<=5)
    local t0,hp=a.S.now,p.hp
    check("They come round",p.till("rise",6) and a.S.now-t0>=1.9 and a.S.now-t0<=4.2 and p.quiet==false)
    local ok,rounds,longest,shortest,feet,slowest,stumbles=true,0,0,99,0,0,nil
    local wanted=t.ups_max
    while p.phase()=="rise" do
        local r0=a.S.now
        ok=ok and p.till("walk",8)
        slowest=math.max(slowest,a.S.now-r0)
        rounds+=1
        p.run(0.4)
        ok=ok and p.hand and t.drunk==true and p.drunk==true
        local w0,held,seen,asks,last=a.S.now,0,0,p.asks,p.asks
        p.run(30,function()
            if p.phase()=="walk" then last=p.asks end
            if p.phase()=="walk" and not p.limp() and p.up<=a.S.now then seen+=1 if p.hand then held+=1 end end
            return p.phase()~="walk"
        end)
        ok=ok and held>=seen*0.8
        if a.S.now-w0>4.5 then stumbles=stumbles~=false and last>asks end
        feet=math.max(feet,a.S.now-w0)
        if p.phase()=="lie" then
            local l0=a.S.now
            ok=ok and p.quiet==true and p.limp()
            local before=p.cries
            ok=ok and p.till("rise",12) and p.cries==before
            longest,shortest=math.max(longest,a.S.now-l0),math.min(shortest,a.S.now-l0)
        end
    end
    check("Up again with a hand on the head, swaying, then the legs give way",ok)
    check("As often as it was drawn, then they stay down",rounds==wanted and t.state=="ko" and t.ko_dies)
    check("Out cold for five to ten seconds in between",rounds==1 or (shortest>=4.9 and longest<=10.2))
    check("On their feet for some seconds, not half a minute",feet>=2 and feet<=11)
    check("With a stumble on the way",stumbles~=false)
    check("Getting up takes as long as it takes, not longer",slowest<3)
    check("They scream, and it drips",p.cries>=rounds*2 and p.drops>=rounds*2 and p.walks>=rounds)
    check("The first place they lie has a pool",p.pools>=1)
    check("The wound doesn't bleed them to death first",p.hp-t.buffer>0 and hp-p.hp<=2)
    check("The last thing is a seizure",t.ko_seize==true)
    local fits=false
    p.run(90,function()fits=fits or t.phase=="seize" return false end)
    check("It runs its course, and they die",fits and p.phase()=="gone" and p.hp<=0 and p.said("never woke up"))
end
do
    local a,p,t=start({hs_ups_min=4,hs_ups_max=4})
    p.hit(60)
    check("The menu's numbers count",t.ups_max==4)
    a,p,t=start({hs_ups_min=1,hs_ups_max=1,hs_out_min_s=2,hs_out_max_s=2})
    p.hit(60)
    p.till("walk",12)
    p.till("ko",20)
    check("Once is once",t.ups==1 and t.state=="ko" and t.ko_dies)
    a,p,t=start({seizure_chance=0})
    p.hit(60)
    p.till("ko",200)
    check("No seizures: none here either",t.state=="ko" and t.ko_dies and not t.ko_seize)
    a,p,t=start({seizure_chance=0.01})
    p.hit(60)
    p.till("ko",200)
    check("With any at all, this one has it",t.ko_dies and t.ko_seize==true)
    a,p,t=start({hs_ups_min=5,hs_ups_max=5})
    p.hit(60)
    p.till("walk",12)
    t.bleed_slow,t.bleed_fast=0,0
    p.run(0.1)
    check("The wound never closes",t.state=="fade" and t.bleed_slow>=0.012)
    p.run(200,function()return p.phase()=="ko" end)
    t.bleed_slow,t.bleed_fast=0.02,0.3
    local hp=p.hp
    p.run(4)
    check("Bleeding doesn't hurry the end",t.state=="ko" and p.hp>=hp)
    a,p,t=start({hand_on_wound=false,pain_sounds=false,face_drips=false,bleed_trails=false,bleed_on=false})
    p.hit(60)
    p.till("ko",200)
    check("Hands, voices and drops follow their own switches",p.hands==0 and p.cries==0 and p.drops==0 and t.state=="ko")
end

-- Who gets it --------------------------------------------------------------------------------------------
do
    local a,p,t=start({hs_again=0})
    p.hit(60)
    check("Switched off: the other ways",t.state~="fade" and t.state~="watch" and a.S.stats.survivors==1)
    local live,fades=0,0
    for _=1,30 do
        a,p,t=start({head_fatal_chance=0})
        p.hit(60)
        if t.state=="fade" then fades+=1 end
        if t.fatal==false or t.ko_dies==false then live+=1 end
    end
    check("Nobody dies later: nobody goes through it",fades==0 and live==30)
    a,p,t=start({head_survive=false})
    p.hit(60)
    check("Without survivors every headshot kills",p.phase()=="gone" and p.hp<=0)
    -- one roll for each shot: what the first look said stays
    a,p,t=start({head_fatal_chance=0.5})
    local same=true
    for _=1,60 do
        t.hs_dies=nil
        local first=a.W.head_fatal(t)
        for _=1,5 do same=same and a.W.head_fatal(t)==first end
    end
    check("Whether a wound kills is decided once",same)
    a,p,t=start()
    t.hs_dies=false
    a.W.head_survivor(t,HEAD)
    check("And the next shot decides again",t.state=="fade")
    a,p,t=start()
    t.state,t.phase="downed","" t.kind="crit" t.end_t=a.S.now+60 t.live=false t.fatal=true t.next_writhe,t.next_reach=99,99
    a.W.head_survivor(t,HEAD,false,true)
    check("Someone lying there hurt doesn't jump up from it",t.state~="fade")
end

-- In the middle of it --------------------------------------------------------------------------------------
do
    local a,p,t=start({head_max=2})
    p.hit(60)
    p.till("walk",12)
    p.run(0.5)
    p.hit(60)
    check("The second one kills when two are enough",p.phase()=="gone" and p.hp<=0)
    a,p,t=start({head_max=2})
    p.hit(60)
    p.run(1.2)
    p.hit(60)
    check("Lying there, too",p.phase()=="gone" and p.hp<=0)
    local ends,deaths=0,0
    for k=1,40 do
        a,p,t=start()
        for _=1,k do a.W.pick_style() end -- other luck every time
        p.hit(60)
        p.till("walk",12)
        p.run(0.5)
        p.hit(60)
        if p.phase()=="ko" and t.ko_dies then ends+=1 elseif p.phase()=="gone" then deaths+=1 end
    end
    check("With more allowed it kills or it's the end of getting up",ends+deaths==40 and ends>5 and deaths>5)
    a,p,t=start({hs_ups_min=5,hs_ups_max=5})
    p.hit(60)
    p.till("walk",12)
    p.run(0.5)
    p.hit(8,CHEST)
    check("Shot in the body on their feet: down at once, and up again later",p.phase()=="lie" and t.ups==1 and p.till("rise",12) and t.ups==2)
    a,p,t=start({downed_finish=0})
    p.hit(60)
    p.run(1.2)
    local e=t.phase_end
    p.hit(8,CHEST)
    check("Shot in the body lying there: it takes them longer",p.phase()=="lie" and t.phase_end>e)
    a,p,t=start({downed_finish=1})
    p.hit(60)
    p.run(1.2)
    p.hit(8,CHEST)
    check("Or it finishes them, as with anyone who's down",p.phase()=="gone" and p.hp<=0)
    a,p,t=start()
    p.hit(60)
    p.till("walk",12)
    for _=1,12 do p.run(0.9) if p.phase()=="gone" then break end p.hit(25,CHEST) end
    check("It isn't endless: many shots to the body kill",p.phase()=="gone" and p.hp<=0)
    a,p,t=start({hs_ups_min=5,hs_ups_max=5})
    p.hit(60)
    p.till("walk",12)
    p.run(0.5)
    p.y=1.2 -- within your reach
    p.hit(6,HEAD,"fist")
    check("A punch puts them down, and it isn't the end",p.phase()=="lie")
    a,p,t=start()
    p.hit(60)
    p.till("walk",12)
    p.run(0.5)
    t.state="fade"
    a.U.HIT.fade(t,{cls="car",zone="chest",wm=a.Wp.mult(1),raw=20,speed=12},p.hp)
    check("Run over: that's the end",p.phase()=="dying" or p.phase()=="gone")
end
do
    local a,p,t=start()
    p.hit(60)
    p.run(0.6)
    a.Nl.on_hit(t,{cls="rubber",zone="chest",bone=CHEST,gun=1,k=1,raw=5},p.hp)
    check("And rubber doesn't save them",p.phase()=="lie" and t.fatal)
    p.carried,p.rag,p.block=true,0,0
    local all=true
    p.run(15,function()all=all and p.phase()=="lie" return false end)
    check("While someone carries them their time stands still",all and t.ups==0)
    p.carried=false
    check("Put down, it goes on",p.till("rise",12))
end
do
    local a,p,t=start({hs_ups_min=5,hs_ups_max=5})
    p.hit(60)
    p.till("rise",12)
    replies["PED::IS_PED_RAGDOLL"]=function(k)return k==h end -- something keeps them down
    p.run(8)
    check("Can't get up any more: that's the end of it",t.state=="ko" and t.ko_dies and t.ups==1)
    a,p,t=start({hs_ups_min=5,hs_ups_max=5})
    p.hit(60)
    p.stuck=2 -- the game leaves them lying, until the mod gives them another nudge
    p.till("rise",12)
    p.run(2)
    check("Slow to get up",p.phase()=="rise" and p.limp())
    check("A nudge, and they do",p.till("walk",5) and t.ups==1)
    a,p,t=start({hs_ups_min=5,hs_ups_max=5})
    p.hit(60)
    p.till("walk",12)
    p.run(0.3)
    p.rag,p.lying=a.S.now+4,true -- a stumble that ends on the ground
    p.run(1.4)
    check("A stumble too much, and they stay there a while",p.phase()=="lie" and p.quiet==true)
    p.till("walk",20)
    a.T.forget(t,true)
    check("Let go in the middle: not drunk, not silenced, no hidden health",p.drunk==false and p.quiet==false and p.mx==200 and p.hp<=200)
    a,p,t=start()
    p.hit(60)
    p.stiff=true p.rag,p.block,p.lying=0,0,false
    p.run(150)
    check("If the game won't let them lie, they still die in the end",p.phase()=="gone" and p.hp<=0)
end

do
    -- their own health runs out on the way (someone else's bullets, fire)
    local a,p,t=start({hs_ups_min=5,hs_ups_max=5})
    p.hit(60)
    p.till("walk",12)
    p.hp,t.last_hp,p.rec,a.S.shot_t=t.buffer+5,t.buffer+5,false,-10
    p.hp-=15
    p.run(0.4)
    check("Out of health they still go through it",t.state=="fade" and p.hp<t.buffer)
    p.hp-=150
    p.run(0.4)
    check("Far below, they don't",p.phase()=="gone" or p.phase()=="dying")
    a,p,t=start({hs_ups_min=5,hs_ups_max=5})
    p.hit(60)
    p.run(1.2)
    local e,lines=t.phase_end,#p.logs
    a.S.shot_t,p.rec=a.S.now,true -- (while you shoot at someone else)
    p.hp-=2
    p.run(0.2)
    p.rec=false
    check("Losing a drop of blood out cold isn't a hit",t.phase_end==e and #p.logs==lines)
    -- you take hold of them
    replies["PED::GET_PED_IS_BEING_GRAPPLED"]=function(k)return k==h end
    replies["PED::GET_PED_IS_GRAPPLING"]=function(k)return k==player end
    p.y=1
    p.run(0.5)
    check("Out cold in your hands they stay out cold",a.W~=nil and p.limp() and p.phase()=="lie" and a.F.clinched(t) and not a.F.wait(t)
        and a.N.ragdoll(h,a.K.RELAX,300,300))
    p.till("walk",15)
    check("On their feet everything waits until you let go",t.state~="fade" or (a.F.wait(t) and not a.N.ragdoll(h,a.K.RELAX,300,300)))
end

-- Main > Test: "Up and down" shows the whole of it ----------------------------------------------------------
do
    for preset=0,3 do
        local a,p,t=start({seizure_chance=1},if preset>0 then preset else nil)
        a.cfg.hs_again=0
        a.cfg.test_kind=assert(table.find(a.lab.TESTS,"Up and down"))
        a.Scan.crosshair_ped=function()return h end
        assert(a.lab.request("Run test"),"The test can start")
        a.lab.run_test()
        assert(t.state=="fade" and p.phase()=="lie" and p.limp(),"Down at once")
        local least,most=a.cfg.hs_ups_min,a.cfg.hs_ups_max
        p.till("walk",15)
        p.run(1)
        local held=p.hand
        p.till("ko",200)
        assert(p.phase()=="ko" and t.ko_dies and t.ko_seize and held and t.ups>=least and t.ups<=most,"All of it")
        p.run(200)
        assert(p.phase()=="gone" and p.hp<=0,"And they die")
    end
    check("Main > Test > Up and down shows all of it, on every preset",true)
end

-- How deadly, and what older settings become -----------------------------------------------------------------
do
    local a=start()
    local kills={}
    for i=0,3 do
        for k,v in a.defaults do a.cfg[k]=v end
        if i>0 then a.M.load_preset(i) end
        local row={}
        for g=1,6 do row[g]=a.Wp.head_kills(a.Wp.mult(g)) end
        row.most,row.dies,row.again,row.min,row.max,row.lo,row.hi=a.cfg.head_max,a.cfg.head_fatal_chance,a.cfg.hs_again,
            a.cfg.hs_ups_min,a.cfg.hs_ups_max,a.cfg.hs_out_min_s,a.cfg.hs_out_max_s
        kills[i]=row
    end
    local function near(x,y)return math.abs(x-y)<0.006 end
    check("Standard: about 3 in 5 pistol headshots kill at once, it was 4 in 5",near(kills[0][1],0.575) and near(kills[0][3],0.875))
    check("And the second one always",kills[0].most==2 and kills[1].most==2 and kills[2].most==3)
    check("A shotgun always kills with the first one",kills[0][4]>=1 and kills[1][4]>=1 and kills[2][4]>=1 and kills[3][4]>=1)
    check("Brutal: the same, it was two in three",near(kills[3][1],0.575) and near(kills[3][3],0.875) and kills[3][4]>=1)
    check("Realistic kills most, Cinematic least",kills[1][1]>kills[3][1] and kills[2][1]<kills[0][1])
    check("Snipers always",kills[0][5]>=1 and kills[1][5]>=1 and kills[2][5]>=1 and kills[3][5]>=1)
    local b=kills[3]
    check("On Brutal the second one kills, and nobody gets away with the first",b.most==2 and b.dies==1 and b.again==1)
    check("Two to five times, five to ten seconds",b.min==2 and b.max==5 and b.lo==5 and b.hi==10)
    check("The others are shorter",kills[0].max<b.max and kills[1].max<b.max and kills[2].max<b.max and kills[0].hi<b.hi)

    local GUNS={"pi_head","sm_head","ri_head","sg_head","ot_head"}
    local OLD={[1]={0.5,0.6,0.8,0.9,1.2,1.5,1.0},[2]={0.2,0.3,0.8,0.9,1.2,1.5,1.0},[3]={0.05,0.45,0.5,0.6,0.9,1.2,0.7},[0]={0.1,0.45,0.8,0.9,1.2,1.5,1.0}}
    local FRESH={"hs_again","hs_ups_min","hs_ups_max","hs_out_min_s","hs_out_max_s"}
    local BRUTAL={pi_body=0.7,pi_down=0.9,pi_bleed=1.0,sm_body=0.7,sm_down=0.8,sm_bleed=1.0,ri_body=1.0,ri_down=1.2,ri_bleed=1.3,sg_down=2.2,
        sg_bleed=1.5,sn_body=1.7,sn_down=1.8,sn_bleed=1.6,ot_body=0.9,ot_down=1.1,ot_bleed=1.1} -- from 7.5.6 to 7.6.3
    local function was(i)
        local v=table.clone(a.defaults)
        if i>0 then for k,x in a.presets[i].values do v[k]=x end end
        v.head_instant,v.head_fatal_chance=OLD[i][1],OLD[i][2]
        for n,k in GUNS do v[k]=OLD[i][n+2] end
        v.head_max=if i==1 then 2 else 3
        v.sg_body=({2.2,1.4,1.1,[0]=1.3})[i]
        for _,k in FRESH do v[k]=a.defaults[k] end
        if i==3 then for k,x in BRUTAL do v[k]=x end end
        return v
    end
    local KEYS={"head_instant","head_fatal_chance","head_max","sg_body",table.unpack(GUNS)}
    for _,k in FRESH do table.insert(KEYS,k) end
    for k in BRUTAL do table.insert(KEYS,k) end
    local function wants(i,k)local x=if i>0 then a.presets[i].values[k] else nil return if x~=nil then x else a.defaults[k] end
    for i=0,3 do
        local v=was(i)
        a.compat.renew(v,3,true,a.defaults)
        local good=true
        for _,k in KEYS do good=good and a.same(v[k],wants(i,k)) end
        check("Settings on "..(if i==0 then "Standard" else a.presets[i].name).." get its new numbers",good)
        a.compat.renew(v,6,true,a.defaults)
        local still=true
        for _,k in KEYS do still=still and a.same(v[k],wants(i,k)) end
        check("Only once",still)
        local old=was(i)
        check("Someone who goes back to the old ones keeps them",a.compat.renew(old,6,true,a.defaults)==0 and a.same(old.head_instant,OLD[i][1]))
    end
    local v=was(3)
    v.head_instant,v.pi_head=0.9,0.5
    a.compat.renew(v,3,true,a.defaults)
    check("An Instant death of their own stays, and so do the guns",a.same(v.head_instant,0.9) and a.same(v.pi_head,0.5) and a.same(v.sg_head,1.2))
    v=was(3)
    v.pi_head,v.head_max=0.3,5
    a.compat.renew(v,3,true,a.defaults)
    check("One gun of their own stays, the others move",a.same(v.pi_head,0.3) and a.same(v.head_max,5) and a.same(v.ri_head,1.5) and a.same(v.head_instant,0.5))
    -- saves from before those settings existed hold only what they knew
    v={head_instant=0.05,head_fatal_chance=0.45,slump_s=75,pi_head=0.8,sm_head=0.9,ri_head=1.2,sg_head=1.5,ot_head=1.0,ko_fist_min=22,ko_fist_max=34}
    a.compat.renew(v,nil,false,a.defaults)
    local good=true
    for _,k in KEYS do good=good and a.same(v[k],wants(3,k)) end
    check("An older save made from Brutal does too",good and v.ko_fist_min==15 and v.ko_fist_max==22)
    v={head_instant=0.05,head_fatal_chance=0.45}
    a.compat.renew(v,nil,false,a.defaults)
    check("Even one from before the wall slump",a.same(v.head_instant,0.5) and a.same(v.head_fatal_chance,1) and v.hs_ups_max==5)
    v={head_instant=0.1,head_fatal_chance=0.45,pi_head=0.8}
    a.compat.renew(v,nil,false,a.defaults)
    check("One from Standard gets Standard's",a.same(v.head_instant,0.5) and a.same(v.head_fatal_chance,0.6) and a.same(v.pi_head,1.1) and v.hs_ups_max==nil and v.pi_body==nil)

    -- 7.6.2's own numbers
    local LAST={[0]={head_max=3,pi_head=0.8,sm_head=0.9,ri_head=1.2,sg_head=1.5,ot_head=1.0,sg_body=1.3,ko_fist_min=7,ko_fist_max=11},
        [1]={sg_head=2.0,sg_body=2.2,ko_fist_min=5,ko_fist_max=8},[2]={sg_head=1.3,sg_body=1.4,ko_fist_min=8,ko_fist_max=13},
        [3]={sg_head=1.8,sg_body=1.1,pi_head=1.2,sm_head=1.2,ot_head=1.2,ko_fist_min=10,ko_fist_max=16}}
    local function last(i)
        local old=table.clone(a.defaults)
        if i>0 then for k,x in a.presets[i].values do old[k]=x end end
        for k,x in LAST[i] do old[k]=x end
        if i==3 then for k,x in BRUTAL do old[k]=x end old.pi_head,old.sm_head,old.ot_head=1.2,1.2,1.2 end
        old.sucker_chance,old.daze_at,old.daze_fight=0.1,0.7,0.4
        return old
    end
    for i=0,3 do
        v=last(i)
        a.compat.renew(v,4,true,a.defaults)
        good=v.sucker_chance==a.defaults.sucker_chance and v.daze_at==a.defaults.daze_at and v.daze_fight==a.defaults.daze_fight
        for k in LAST[i] do good=good and a.same(v[k],wants(i,k)) end
        for _,k in KEYS do good=good and a.same(v[k],wants(i,k)) end
        check("7.6.2's settings on "..(if i==0 then "Standard" else a.presets[i].name).." get today's numbers",good)
        check("Once",a.compat.renew(v,6,true,a.defaults)==0 and a.compat.renew(last(i),6,true,a.defaults)==0)
    end
    v=last(0)
    v.pi_head,v.sg_body,v.ko_fist_max,v.sucker_chance=0.6,2,30,0.3
    a.compat.renew(v,4,true,a.defaults)
    check("What the player changed in 7.6.2 stays",a.same(v.pi_head,0.6) and a.same(v.sg_body,2) and v.ko_fist_min==7 and v.ko_fist_max==30
        and a.same(v.sucker_chance,0.3) and a.same(v.sm_head,1.1) and v.head_max==2)

    -- 7.6.3's own numbers
    local function now(i)
        local old=table.clone(a.defaults)
        if i>0 then for k,x in a.presets[i].values do old[k]=x end end
        if i==0 then old.pi_head,old.sm_head,old.ri_head,old.ot_head=1.4,1.4,1.8,1.5
        elseif i==3 then
            for k,x in BRUTAL do old[k]=x end
            old.pi_head,old.sm_head,old.ot_head,old.sg_body=1.2,1.2,1.2,1.4
        end
        return old
    end
    for i=0,3 do
        v=now(i)
        local n=a.compat.renew(v,5,true,a.defaults)
        good=n==(if i==0 then 4 elseif i==3 then 21 else 0)
        for _,k in KEYS do good=good and a.same(v[k],wants(i,k)) end
        check("7.6.3's settings on "..(if i==0 then "Standard" else a.presets[i].name).." get today's numbers ("..n..")",good)
        check("And only once",a.compat.renew(v,6,true,a.defaults)==0 and a.compat.renew(now(i),6,true,a.defaults)==0)
    end
    v=now(3)
    v.pi_body,v.sg_body,v.ri_down,v.pi_head=0.5,2.2,0.3,0.4
    a.compat.renew(v,5,true,a.defaults)
    check("Brutal with guns of one's own keeps those",a.same(v.pi_body,0.5) and a.same(v.sg_body,2.2) and a.same(v.ri_down,0.3)
        and a.same(v.pi_head,0.4) and a.same(v.pi_down,1.6) and a.same(v.sm_head,1.1))
    v=now(0)
    v.head_instant=0.3
    a.compat.renew(v,5,true,a.defaults)
    check("So does a Standard with its own Instant death",a.same(v.pi_head,1.4) and a.same(v.ri_head,1.8))
    v=now(1)
    v.pi_head=1.2
    check("Numbers that were another preset's stay",a.compat.renew(v,5,true,a.defaults)==0 and a.same(v.pi_head,1.2))

    -- what the guns do: on Brutal more than on Standard, whatever the gun
    local more=true
    for _,g in {"pi","sm","ri","sg","sn","ot"} do
        for _,k in {"_body","_down","_bleed"} do more=more and wants(3,g..k)>a.defaults[g..k]+0.01 end
        more=more and wants(3,g.."_head")<=a.defaults[g.."_head"]+1e-6
    end
    check("Brutal's guns do more than Standard's, and leave no fewer alive after a shot to the head",more)
end

-- Main > Test
do
    local a,p,t=start({hs_again=0})
    local n
    for i,name in a.lab.TESTS do if name=="Up and down" then n=i end end
    check("There's a test for it",n~=nil)
end

-- A burst: shots that land while they go down count as well ------------------------------------------------
do
    local rose,shots,most,n=0,0,0,60
    for i=1,n do
        local a,p,t=start({hs_ups_min=5,hs_ups_max=5,downed_finish=0.15})
        for _=1,i*7 do a.W.body_ends({gs=0},0.5) end
        p.hit(190) -- next to nothing left
        local k=0
        for _=1,5 do
            p.run(0.08)
            if a.S.tracked[h]==t then k+=1 p.hit(28,CHEST) end
        end
        shots+=k most=math.max(most,k)
        if p.till("rise",8) then rose+=1 end
    end
    check(string.format("Five more shots on the way down: hardly anyone gets up from that (%d of %d, %.1f shots)",rose,n,shots/n),
        rose<=n*0.12 and shots/n<3.5)
    local live=0
    for i=1,n do
        local a,p,t=start({hs_ups_min=5,hs_ups_max=5,downed_finish=0.15})
        for _=1,i*7 do a.W.body_ends({gs=0},0.5) end
        p.hit(60)
        p.run(0.12)
        p.hit(28,CHEST)
        if p.till("rise",8) then live+=1 end
    end
    check("One more, with health left: most still do ("..live.." of "..n..")",live>=n*0.75 and live<n)
end
do
    -- as the log has it: nothing left, and the game doesn't let them fall
    local a,p,t=start({hs_ups_min=5,hs_ups_max=5,downed_finish=0})
    p.stiff=true
    p.hit(190)
    p.run(0.5)
    check("They should lie there, and they stand",p.phase()=="lie" and not p.limp() and (t.down_miss or 0)>=3)
    p.hit(12,CHEST)
    check("One more shot ends that",a.S.tracked[h]~=t and p.hp<=0)
end
do
    local a,p,t=start({hs_ups_min=5,hs_ups_max=5,downed_finish=0})
    p.hit(60)
    p.till("walk",12)
    p.hit(300,CHEST)
    check("A shot that leaves nothing of them kills on the walk, too",a.S.tracked[h]~=t and p.hp<=0)
end

print(passed.."\thead wound checks passed")
