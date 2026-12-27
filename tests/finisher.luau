-- Exercise the packaged menu, damage calculation and tick handlers with simulated native results.
local function boot()
-- INSERT SCRIPT
    return {cfg=cfg, S=S, M=M, F=F, T=T, H=H, C=C, K=K, Sv=Sv, U=U, Wp=Wp, W=W, defaults=DEFAULTS, presets=PRESETS}
end
local passed = 0
local function check(name, ok)
    assert(ok, name)
    passed += 1
    print("PASS", name)
end
local player, opponent = string.rep("p",16), string.rep("a",16)
local function tick(times)
    for _=1,times or 1 do callbacks.tick(0.1) end
end

do
    local a=boot()
    local function damage(zone, raw)
        local hit={cls="gun", zone=zone, raw=raw, dmg=raw}
        return 200-a.H.scale({handle=opponent},hit,200-raw)
    end
    check("Fresh Standard scales body and limb hits to 46 and 38 percent",
        damage("chest",100)==46 and damage("arm",100)==38 and damage("leg",100)==38)
    check("Headshots keep full damage",damage("head",100)==100)
    local function shots() return math.ceil(150/damage("body",40)) end
    check("Isolated 150 HP example takes nine equal 40-point body hits",shots()==9)
    local function pistol(zone)
        local hit={cls="gun", zone=zone, raw=100, dmg=100, wm=a.Wp.mult(1)}
        return 200-a.H.scale({handle=opponent},hit,100)
    end
    check("A Standard pistol does 39 of 100 to the body",pistol("chest")==39)
    for i,want in {64,41,55} do
        a.M.load_preset(i)
        check("Preset "..i.." changes the gun and not the general damage",pistol("chest")==want
            and a.cfg.gun_damage==0.46 and a.cfg.limb_damage==0.38 and shots()==9)
    end
    local real,brutal=a.presets[1].values,a.presets[3].values
    local between=true
    for _,g in {"pi","sm","ri","sg","sn","ot"} do
        between=between and brutal[g.."_body"]>a.defaults[g.."_body"] and brutal[g.."_body"]<real[g.."_body"]
    end
    check("Brutal's guns hit harder than Standard's, and Realistic's hardest",between)
    check("Its shots to the head as deadly as Standard's",a.cfg.pi_head>=1.1 and a.cfg.sm_head>=1.1 and a.cfg.ri_head>=1.5 and a.cfg.sg_head>=2.4)
    a.cfg.blood_amount=0.97
    local before=table.clone(a.cfg)
    local function click(label)
        for _,tab in a.M.specs do
            for _,spec in tab do
                if spec.label==label then spec.fn() return end
            end
        end
        error("Missing action "..label)
    end
    click("Standard shot damage")
    before.pi_body,before.sm_body,before.ri_body,before.sg_body,before.sn_body,before.ot_body=0.85,0.8,1.1,1.6,2,1
    for key,value in before do assert(a.cfg[key]==value,key) end
    check("Shots shortcut puts only the damage back",shots()==9 and a.cfg.blood_amount==0.97)
    click("Standard (defaults)")
    check("Full Standard preset restores all gameplay defaults",a.cfg.gun_damage==0.46
        and a.cfg.limb_damage==0.38 and a.cfg.blood_amount~=0.97 and a.cfg.ground_fight)
end

local function start(options)
    data,callbacks,calls,replies={},{},{},{}
    local p={hp=200,mx=200,target=opponent,contact=true,paired=true,action=true,flat=true,
        grounded=true,seat=0.54,weapon=0x5595784F,coords=true,writes=0,logs={}}
    for k,v in options or {} do p[k]=v end
    local initial_hp=p.hp
    vise.log=function(s)
        assert(not string.find(s,"update failed",1,true),s)
        table.insert(p.logs,s)
    end
    vise.events={on=function(name,fn) callbacks[name]=fn return 1 end}
    vise.native.available=function() return true end
    replies["PLAYER::PLAYER_PED_ID"]=function() return player end
    replies["ENTITY::DOES_ENTITY_EXIST"]=function() return true end
    replies["PED::IS_PED_HUMAN"]=function(h) return h==opponent end
    replies["PED::IS_PED_A_PLAYER"]=function(h) return h==player end
    replies["PED::GET_MELEE_TARGET_FOR_PED"]=function() return p.target end
    replies["PED::IS_PED_IN_MELEE_COMBAT"]=function() return true end
    replies["PED::GET_PED_IS_GRAPPLING"]=function(h) return h==player and p.paired end
    replies["PED::GET_PED_IS_BEING_GRAPPLED"]=function(h) return h==opponent and p.paired end
    replies["PED::IS_PED_PERFORMING_MELEE_ACTION"]=function() return p.action end
    replies["PAD::IS_CONTROL_PRESSED"]=function(_,hash) return hash==0x07CE1E61 and p.attack end
    replies["WEAPON::GET_SELECTED_PED_WEAPON"]=function() return p.weapon end
    replies["ENTITY::HAS_ENTITY_BEEN_DAMAGED_BY_ENTITY"]=function(h,src)
        return h==opponent and src==player and p.contact
    end
    replies["PED::GET_PED_LAST_DAMAGE_BONE"]=function(_,out)
        buffer.writeu32(out,0,0x34C53E77)
        return true
    end
    replies["ENTITY::GET_ENTITY_COORDS"]=function(h)
        if p.ring then return -1169.4,1236.3,4.185 end
        return 100,200,if h==player then p.seat else 0.2
    end
    replies["PED::GET_PED_BONE_COORDS"]=function(h,bone)
        if not p.coords then error("no bone data") end
        if h==player then return 100,200,p.seat end
        if bone==0x34C53E77 then
            if p.flat then return 100.4,200,0.24 end
            return 99.7,200,1.1
        end
        return 99.7,200,0.2
    end
    replies["PED::IS_PED_RAGDOLL"]=function(h) return h==opponent and p.grounded end
    replies["TASK::IS_PED_GETTING_UP"]=function(h) return h==opponent and p.getup end
    replies["PED::_REQUEST_RAGDOLL_FOR_PED"]=function(h)
        assert(h==opponent)
        p.holds=(p.holds or 0)+1
        return not p.refuseHold
    end
    replies["ENTITY::GET_ENTITY_HEIGHT_ABOVE_GROUND"]=function() return if p.grounded then 0.2 else 1 end
    replies["ENTITY::GET_ENTITY_HEALTH"]=function() return p.hp end
    replies["ENTITY::GET_ENTITY_MAX_HEALTH"]=function() return p.mx end
    replies["ENTITY::SET_ENTITY_HEALTH"]=function(h,v)
        assert(h==opponent)
        p.writes+=1
        if p.switch then p.mx,p.hp=1080,941
        elseif not p.refuse then p.hp=v end
    end
    replies["ENTITY::SET_ENTITY_MAX_HEALTH"]=function(_,v) p.mx=v end
    replies["PED::SET_PED_MAX_HEALTH"]=replies["ENTITY::SET_ENTITY_MAX_HEALTH"]
    local a=boot()
    callbacks["agiis_euphoria.detector.v1"]({installed=true,loaded=true,venues=detectorRows})
    a.cfg.tough_on,a.cfg.guard_on,a.cfg.sucker_chance=false,false,0
    a.cfg.game_down=0 -- the game's own disabled state has its own tests
    a.standard={a.cfg.ko_fist_min,a.cfg.ko_fist_max}
    a.cfg.ko_fist_min,a.cfg.ko_fist_max=15,22 -- Brutal: the long version
    tick(2)
    local t=a.S.tracked[opponent]
    if not p.ring then assert(t and t.buffer==100000 and p.hp==initial_hp+100000,"NPC setup") end
    p.writes=0
    table.clear(calls)
    return a,p,t
end
local function hit(p, amount)
    p.hp-=amount
    tick()
end

local function mountedHits(p, count)
    for _=1,count do
        tick(3)
        hit(p,35)
    end
end

do
    local a,p,t=start()
    check("Mounted fatal chance defaults to ten percent",a.cfg.mount_fatal==0.1)
    a.cfg.mount_fatal=0
    hit(p,66755)
    check("Opening takedown stays nonlethal with the same maximum",
        t.mount and t.mount.hits==1 and t.last_hp==p.hp and p.hp>=100188 and p.hp<=100193 and p.mx==100200)
    tick(6)
    check("No fabricated punches or ragdoll between contacts",t.mount.hits==1 and p.writes==1
        and not calls["PED::_REQUEST_RAGDOLL_FOR_PED"] and not calls["PED::_BLOCK_PED_GETUP_FOR_TIME"]
        and not calls["MISC::SET_TIME_SCALE"] and t.state=="watch")
    for i=2,3 do
        hit(p,45)
        tick(5)
        check("Mounted contact "..i.." keeps the game in control",
            t.mount.hits==i and t.state=="watch" and a.S.stats.kos==0 and t.face_hits==i)
    end
    hit(p,35)
    local limit=t.mount.limit
    check("Four punches no longer finish a mount",t.mount.hits==4 and a.S.stats.kos==0 and not p.holds)
    check("One threshold from 9 through 15 is chosen per mount",limit>=9 and limit<=15 and limit%1==0)
    mountedHits(p,limit-6)
    check("The target remains unchanged until the last hit but one",t.mount.hits==limit-2 and t.mount.limit==limit
        and a.S.stats.kos==0 and a.S.stats.kills==0 and p.hp>100000)
    local real=a.T.real(t)
    mountedHits(p,1)
    check("One punch before the end they are at the game's own line, so it can knock them out",t.mount.hits==limit-1
        and t.low and p.hp==math.floor(p.mx/3)+2 and math.abs(real-a.T.real(t))<=14 and a.S.stats.kos==0)
    mountedHits(p,1)
    check("Completed attack produces a single lasting fist knockout",
        not t.mount and t.mount_ko and t.state=="ko" and t.ko_cause=="fist" and not t.ko_dies
        and a.S.stats.kos==1 and a.S.stats.kills==0 and t.face_hits==limit and p.hp>30000 and a.T.real(t)>0)
    p.target,p.seat,p.paired,p.grounded=nil,1.2,false,false
    local holds=p.holds
    tick(6)
    check("Dismount reasserts the hold even if a ragdoll was previously accepted",
        p.holds>holds and calls["PED::_BLOCK_PED_GETUP_FOR_TIME"] and t.mount_ko)
    p.grounded=true
    tick(1300)
    check("Walking away and a full ordinary wake timer cannot undo the KO",
        a.S.now>t.end_t and t.state=="ko" and a.S.stats.kos==1 and not calls["PED::_UNBLOCK_PED_GETUP"])
    check("KO outcome and exact hit count logged",string.find(table.concat(p.logs,"\n"),
        "mounted finisher: "..limit.."/"..limit.." hits",1,true))
    callbacks.unload()
    check("Unloading releases the long KO and restores the maximum",p.mx==200 and calls["PED::_UNBLOCK_PED_GETUP"])
end
for _,limit in {6,11} do
    local a,p,t=start({hp=1,weapon=0})
    a.cfg.mount_fatal=0
    local function usual(done)
        local n=0
        for _=1,60 do n+=a.F.mount_limit({ko_frac=done}) end
        return n/60
    end
    if usual(0.9)>usual(0)*0.7 or usual(0)>a.cfg.ko_fist_max then error("Half out already, it has to take fewer punches on the ground") end
    a.F.mount_limit=function() return limit end
    mountedHits(p,limit-1)
    check("No early finish at "..(limit-1).." contacts even at one HP",a.T.real(t)==1 and t.mount.limit==limit
        and t.mount.hits==limit-1 and not t.mount_ko and a.S.stats.kos==0)
    mountedHits(p,1)
    check("Hit "..limit.." resolves the finisher without healing",t.mount_ko and a.T.real(t)==1 and a.S.stats.kos==1)
    tick(12)
    hit(p,math.max(20,p.hp-math.floor(p.mx/3))) -- the game's cut to a third again
    check("Late paired damage after "..limit.." hits cannot reroll the finish",a.S.stats.kos==1 and a.S.stats.kills==0 and t.state=="ko")
end
do
    local a,p,t=start()
    a.cfg.mount_fatal=1
    hit(p,45)
    local limit=t.mount.limit
    mountedHits(p,limit-2)
    check("Even at 100 percent, no fatal roll is applied per punch",t.mount and t.mount.hits==limit-1 and p.hp>0 and a.S.stats.kills==0)
    mountedHits(p,1)
    check("Fatal outcome uses the existing death handler once",p.hp==0 and p.mx==200 and not a.S.tracked[opponent]
        and a.S.stats.kills==1 and a.S.stats.kos==0)
end
do
    local a,p,t=start({refuseHold=true})
    a.cfg.mount_fatal=0
    hit(p,45)
    mountedHits(p,t.mount.limit-1)
    local holds=p.holds
    p.refuseHold,p.grounded,p.getup=false,false,true
    tick(7)
    check("A hold rejected during a paired move retries after release",p.holds>holds and t.rag_until>a.S.now)
    p.ring=true
    tick()
    p.hp,p.mx,p.writes=941,1080,0
    table.clear(calls)
    tick(140)
    check("A completed finisher releases control when Fight Club takes over",
        a.C.mode=="blood" and a.S.count==0 and not calls["PED::_REQUEST_RAGDOLL_FOR_PED"]
        and not calls["PED::_BLOCK_PED_GETUP_FOR_TIME"] and p.hp==941 and p.mx==1080 and p.writes==0)
end
do
    local a,p,t=start({paired=false,action=false,attack=true})
    hit(p,30)
    check("Mapped attack and seated pose also work without grapple flags",t.mount and t.mount.hits==1)
    p.seat,p.attack=1.2,false
    tick(9)
    check("Leaving after one light punch creates no delayed KO",not t.mount and t.state=="watch" and a.S.stats.kos==0)
end
do
    -- Recorded damage sequence, plus simulated paired poses. The game's
    -- height test can read "standing" throughout a synchronized animation.
    local a,p,t=start({hp=150,mx=150,weapon=0,grounded=false,paired=false,flat=false,seat=1.2})
    replies["PED::GET_PED_LAST_DAMAGE_BONE"]=function(_,out)
        buffer.writeu32(out,0,0xF242374F)
        return true
    end
    a.cfg.rocked_chance,a.cfg.ko_lucky,a.cfg.give_up=0,0,0
    t.need_fist=12
    hit(p,40)
    replies["PED::GET_PED_LAST_DAMAGE_BONE"]=function(_,out)
        buffer.writeu32(out,0,0x34C53E77)
        return true
    end
    tick(3)
    hit(p,15)
    check("Two ordinary punches use the logged 150 to 144 to 138 HP scale",p.hp==100138 and not t.mount)
    p.flat,p.paired,p.seat=true,true,0.54
    hit(p,66755)
    check("The logged 66,755 damage can be held on a mounted pose even if ground height disagrees",
        t.mount and t.mount.hits==1 and not t.rag_lock and p.hp==100129 and a.S.stats.kos==0)
end
do
    local a,p,t=start({hp=1})
    hit(p,66755)
    check("A last-HP opponent stays at one real HP during the extension",p.hp==100001 and t.mount and t.mount.hits==1)
end
do
    local a,p,t=start({coords=false})
    hit(p,66755)
    check("Grapple pair plus current target and grounded flag can cover missing bones",t.mount and t.mount.hits==1)
end
do
    local a,p,t=start()
    hit(p,20)
    p.hp+=1
    tick(3)
    check("Outside healing stops a finisher",not t.mount and a.S.stats.kos==0)
end
do
    local a,p,t=start({flat=false,grounded=false,seat=1.2,weapon=0})
    hit(p,66755)
    check("An upright takedown is the game's own animation: it isn't cut off",not t.mount and t.state=="watch" and t.due
        and a.S.stats.kos==0 and not p.holds)
    p.paired=false
    tick(2)
    check("The moment it's over they are out cold",not t.mount and t.state=="ko" and a.S.stats.kos==1 and p.holds)
    a,p,t=start({flat=false,grounded=false,seat=1.2,weapon=0})
    hit(p,66755)
    local t0=a.S.now
    for _=1,60 do if t.state~="ko" then tick() end end
    check("And it isn't waited for long",t.state=="ko" and a.S.now-t0>0.4 and a.S.now-t0<1 and a.S.stats.kos==1)
end
do
    local a,p,t=start()
    hit(p,66755)
    a.cfg.ground_fight=false
    tick(23)
    check("Turning Ground fight off clears a pending finisher",not t.mount and a.S.stats.kos==0)
end
do
    local a,p,t=start()
    hit(p,66755)
    tick(14)
    hit(p,15)
    tick(14)
    hit(p,15)
    tick(14)
    check("Slow punches still have time to connect",t.mount and t.mount.hits==3)
    hit(p,15)
    tick(10)
    check("There is no five-second KO timer",t.mount and t.mount.hits==4 and a.S.stats.kos==0)
end
do
    local a,p,t=start()
    hit(p,66755)
    p.paired,p.target,p.seat=false,nil,1.2
    tick(10)
    check("Walking away below threshold cannot cause a finish",not t.mount and a.S.stats.kos==0 and a.S.stats.kills==0)
end
do
    local a,p,t=start()
    hit(p,18)
    tick(27)
    check("Holding the trigger without damage cannot keep a target suspended",not t.mount and p.writes==1 and a.S.stats.kos==0)
end
do
    local a,p,t=start()
    hit(p,66755)
    p.target=string.rep("b",16)
    tick(8)
    check("Target changes cancel a pending finisher",not t.mount and a.S.stats.kos==0)
end
do
    local a,p,t=start()
    hit(p,66755)
    p.weapon=0xE9578D10
    tick(6)
    check("Switching weapons cancels the pending KO",not t.mount and a.S.stats.kos==0)
end
do
    local a,p,t=start()
    t.ko_pending,t.state,t.end_t=true,"rocked",a.S.now+0.2
    hit(p,25)
    tick(5)
    check("A pending rocked KO does not interrupt the animation",t.mount and a.S.stats.kos==0 and t.state=="rocked")
end
for _,case in {
    {"Standing takedowns", {flat=false,grounded=false}},
    {"Standing kicks", {paired=false,seat=1.2}},
    {"Low standing kicks", {paired=false,seat=0.88}},
    {"Unattributed damage between attacks", {contact=false,action=false}},
    {"Knuckles", {weapon=0xE9578D10}},
    {"Unconfirmed attack", {paired=false,action=false,attack=false}},
    {"Nearby damage without a grapple or player contact", {paired=false,contact=false}},
    {"Missing pose and no grapple", {coords=false,paired=false}},
} do
    local a,p,t=start(case[2])
    hit(p,30)
    check(case[1].." bypass mounted processing",not t.mount and not string.find(table.concat(p.logs),"mounted finisher",1,true))
end
do
    local a,p,t=start()
    hit(p,40)
    local held=p.hp
    hit(p,30)
    check("Two damage samples in 100 ms count as one punch",t.mount.hits==1 and t.face_hits==1 and p.hp==held)
    p.paired,p.target=false,nil
    tick(2)
    hit(p,40)
    check("An established seated pair can lose its target flag briefly",t.mount.hits==2 and t.face_hits==2)
end
do
    local a,p,t=start()
    hit(p,66755)
    local slot=t.mount
    callbacks.unload()
    check("Unload removes an active finisher and just its original buffer",slot and not t.mount
        and p.mx==200 and p.hp>=188 and p.hp<=193 and a.S.stats.kos==0)
end
for _,key in {"ground_fight","fight_on","ko_on","fist_ko"} do
    local a,p,t=start()
    a.cfg[key]=false
    hit(p,30)
    check("Respects "..key.." off",not t.mount)
end
do
    local a,p,t=start()
    hit(p,66755)
    p.hp,p.mx,p.writes=941,1080,0
    tick(4)
    check("An external health controller cancels the KO without writing",p.writes==0 and p.hp==941
        and p.mx==1080 and a.S.stats.kos==0 and a.S.tracked[opponent]~=t and a.S.tracked[opponent].state=="watch")
end
do
    local a,p,t=start()
    p.switch=true
    hit(p,66755)
    tick(3)
    check("Mid-write takeover: nothing more is written",p.writes==1 and p.hp==941 and p.mx==1080
        and a.S.tracked[opponent]~=t and a.S.tracked[opponent].state=="watch" and a.S.stats.kos==0)
end
do
    local a,p,t=start()
    hit(p,66755)
    p.hp,p.writes=0,0
    tick(3)
    check("No finisher revival on death",p.hp==0 and p.writes==0 and a.S.stats.kos==0)
end
do
    local a,p,t=start()
    hit(p,66755)
    p.ring=true
    tick()
    p.hp,p.mx,p.writes=941,1080,0
    hit(p,129)
    tick(22)
    check("Entering Fight Club clears a pending KO before the bout",a.C.mode=="blood" and a.S.count==0
        and p.writes==0 and p.hp==812 and a.S.stats.kos==0)
end
do
    local a,p=start({ring=true,hp=1080,mx=1080})
    for _,health in {360,941,812,391,726,192} do p.hp=health tick(2) end
    check("Fight Club owns all hits even when the mounted inputs match",a.C.mode=="blood" and p.writes==0
        and p.hp==192 and a.S.stats.kos==0 and not calls["PED::GET_PED_IS_GRAPPLING"])
end
print(passed,"balance and finisher checks passed")
