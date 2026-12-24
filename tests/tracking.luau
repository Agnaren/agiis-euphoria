-- Simulated game callbacks for controller input and crowd lifetimes.
local function boot()
-- INSERT SCRIPT
    return {S=S,T=T,M=M,U=U,N=N,Scan=Scan,Lab=Lab,cfg=cfg,P=P,F=F}
end

local passed=0
local function check(message,ok)
    assert(ok,message)
    passed+=1
    print("PASS",message)
end
local player=string.rep("p",16)
local function id(i) return string.format("%016d",i) end
local h=id(1)
local function start()
    data, callbacks, calls, replies = {}, {}, {}, {}
    local p={hp={},mx={},x={},exists={},writes=0,logs={},keys={},target=h,queries=0,cam=0,probes=0}
    vise.native.available=function()return not p.offline end
    vise.log=function(s)
        assert(not string.find(s,"update failed",1,true),s)
        table.insert(p.logs,s)
    end
    vise.input.pad_is_down=function(button)return button=="B" and p.back==true end
    vise.input.pad_just_pressed=function(button)return button=="B" and p.edge==true end
    vise.input.is_key_down=function(vk)return p.keys[vk]==true end
    vise.input.is_down=function(key)return p.named and (key=="SHIFT" or key=="CTRL") end
    vise.input.just_pressed=function(key)return p.press and key=="T" end
    replies["PAD::IS_CONTROL_PRESSED"]=function(_,control)return control==p.gameBack end
    replies["PLAYER::PLAYER_PED_ID"]=function()return p.player or player end
    replies["ENTITY::DOES_ENTITY_EXIST"]=function(k)
        p.queries+=1
        if p.unknown==k then error("temporary read failure") end
        return p.exists[k]~=false
    end
    replies["PED::IS_PED_HUMAN"]=function(k)return k~=player end
    replies["ENTITY::GET_ENTITY_COORDS"]=function(k)
        if p.noPos==k then error("no coords") end
        return p.x[k] or 0,0,1
    end
    replies["ENTITY::GET_ENTITY_HEALTH"]=function(k)
        if p.unreadable==k then error("no health") end
        return p.hp[k] or 200
    end
    replies["ENTITY::GET_ENTITY_MAX_HEALTH"]=function(k)return p.mx[k] or 200 end
    replies["ENTITY::SET_ENTITY_HEALTH"]=function(k,n)p.hp[k]=n p.writes+=1 end
    local function setMax(k,n)p.mx[k]=n p.writes+=1 end
    replies["ENTITY::SET_ENTITY_MAX_HEALTH"]=setMax
    replies["PED::SET_PED_MAX_HEALTH"]=setMax
    replies["ENTITY::GET_ENTITY_HEIGHT_ABOVE_GROUND"]=function()return 1 end
    replies["CAMERA::GET_GAMEPLAY_CAM_COORD"]=function()p.cam+=1 return 0,0,1 end
    replies["CAMERA::GET_GAMEPLAY_CAM_ROT"]=function()return 0,0,0 end
    replies["PED::GET_CLOSEST_PED"]=function(_,_,_,_,_,_,buf)
        p.probes+=1
        if not p.target then return false end
        buffer.writestring(buf,0,p.target)
        return true
    end
    local a=boot()
    a.cfg.enabled,a.cfg.tough_on,a.cfg.guard_on,a.cfg.menu_pause=true,false,false,true
    a.cfg.log_hits=true
    callbacks.tick(1/60)
    assert(a.S.tracked[h] and p.hp[h]==100200)
    p.writes=0
    table.clear(calls)
    return a,p,a.S.tracked[h]
end
local function keyMods(p)
    p.keys[0x10],p.keys[0x11],p.named=true,true,true
end
local function pressT(p,step)
    p.keys[0x54],p.press=true,true
    callbacks.tick(step or 1/60)
    p.keys[0x54],p.press=false,false
end
local function untouched(a,p,t)
    return a.S.tracked[h]==t and t.state=="watch" and p.hp[h]==100200 and p.writes==0
        and not a.S.test_requested and not calls["PED::_REQUEST_RAGDOLL_FOR_PED"]
        and not string.find(table.concat(p.logs),"Reaction test started",1,true)
end

do
    local a,p,t=start()
    p.back=true
    for _=1,20 do callbacks.tick(1/60) end
    check("Holding B over an NPC does not launch a test or damage them",untouched(a,p,t))
    check("Log hits records the B press only once",select(2,string.gsub(table.concat(p.logs),"Controller B",""))==1)
end
do
    local a,p,t=start()
    keyMods(p)
    callbacks.tick(1/60)
    a.M.open=true
    pressT(p)
    check("Paused menu cannot store a shortcut",a.M.paused and not a.S.test_requested)
    p.back,a.M.open=true,false
    callbacks.tick(1/60)
    check("Back closing a paused menu never runs Death",untouched(a,p,t))
end
do
    local a,p,t=start()
    vise.input.pad_is_down,vise.input.pad_just_pressed=nil,nil
    p.gameBack=0x156F7119
    callbacks.tick(0.05)
    check("Game control B is visible in Log hits with no VISE pad backend",
        untouched(a,p,t) and string.find(table.concat(p.logs),"Controller B / Back",1,true))
    p.gameBack=nil
    keyMods(p)
    callbacks.tick(0.1)
    pressT(p)
    check("A delayed shortcut after game B is ignored",untouched(a,p,t))
end
do
    local a,p,t=start()
    a.cfg.log_hits=false
    p.gameBack=0x308588E6
    keyMods(p)
    callbacks.tick(1/60)
    pressT(p)
    check("Menu back prevents the test even with diagnostics off",untouched(a,p,t))
end
for _,case in {"named only","remapped chord","pad held","B edge","game B","released B","target switch","expired","offline","capture"} do
    local a,p,t=start()
    if case~="remapped chord" and case~="named only" then keyMods(p) end
    p.back=case=="released B"
    callbacks.tick(1/60)
    keyMods(p)
    if case=="named only" then p.keys={} end
    p.back,p.edge=case=="pad held",case=="B edge"
    if case=="game B" then p.gameBack=0x22A3B800 end
    if case=="capture" then a.M.in_kb=true end
    pressT(p,0.001)
    if case=="target switch" then p.player=id(200) end
    p.offline=case=="offline"
    callbacks.tick(if case=="expired" then 0.3 else 0.05)
    p.offline=false
    callbacks.tick(0.05)
    check("Reject unsafe test - "..case,untouched(a,p,t))
end
do
    local a,p,t=start()
    keyMods(p)
    callbacks.tick(1/60)
    pressT(p,0.001)
    assert(a.S.test_requested)
    p.back=true
    callbacks.tick(1/60)
    check("B between input and the next world update cancels the request",untouched(a,p,t))
end
for _,action in {"Ctrl+Shift+T","Run test"} do
    local a,p,t=start()
    if action=="Run test" then
        for _,row in a.M.specs[1] do
            if row.label=="Run test" then a.M.queue(row.fn) end
        end
        callbacks.tick(1/60)
    else
        keyMods(p)
        callbacks.tick(1/60)
        pressT(p)
    end
    check("Deliberate test still runs once via "..action,t.state=="dying" and not a.S.test_requested
        and string.find(table.concat(p.logs),"Reaction test started via "..action,1,true))
end

do
    local a,p,t=start()
    p.target=nil
    a.P.queue(h,2,1,2,5,2,1)
    table.insert(a.S.reflexes,{h=h,t=t})
    table.insert(a.Lab.later,{t=t,at=999,n=1})
    a.Scan.far_h,a.Scan.sn_h,a.P.sn_c=h,h,h
    p.unreadable,p.unknown=h,h
    a.U.ped(t)
    check("A temporary read failure does not discard a living NPC",a.S.tracked[h]==t and p.writes==0)
    p.unknown,p.exists[h]=nil,false
    a.U.ped(t)
    check("Confirmed despawn clears pending effects and aim without writing",not a.S.tracked[h]
        and a.S.count==0 and #a.S.pushes==0 and #a.S.reflexes==0 and #a.Lab.later==0
        and not a.Scan.far_h and not a.Scan.sn_h and not a.P.sn_c and p.writes==0)
    a.U.ped(t)
    check("Repeated cleanup cannot decrement the count twice",a.S.count==0)
end
do
    local a,p,t=start()
    p.target=nil
    a.S.now+=26
    a.U.ped(t)
    check("Idle cleanup restores HP and maximum",p.hp[h]==200 and p.mx[h]==200 and a.S.count==0)
    check("Uninjured bystanders keep their own tasks and movement",not calls["PED::SET_PED_KEEP_TASK"]
        and not calls["PED::SET_PED_MOVE_RATE_OVERRIDE"] and not calls["PED::_UNBLOCK_PED_GETUP"])
    a.T.track(h)
    check("A bystander can return with one buffer",a.S.count==1 and p.mx[h]==100200 and p.hp[h]==100200)
end
do
    local a,p,t=start()
    t.state,t.mount_ko,t.mount_check="ko",true,1000
    t.end_t,t.phase_end=1,1000
    p.target=nil
    for _,dist in {3,145,160} do
        p.x[h]=dist
        a.S.now+=3
        a.U.ko_tick(t)
        check("Lasting KO distance "..dist,if dist<=150 then a.S.tracked[h]==t and t.state=="ko"
            else not a.S.tracked[h] and p.mx[h]==200 and calls["PED::_UNBLOCK_PED_GETUP"])
    end
end
do
    local a,p,t=start()
    local s=a.S
    s.revived[h],s.revived[id(2)],s.reject[id(3)]=s.now-61,s.now-5,s.now-2
    a.T.tries[h],a.T.tries[id(4)]=2,1
    p.exists[id(4)]=false
    s.next_reject_sweep=0
    a.Scan.far_h,a.Scan.far_t=h,s.now-6
    a.Scan.sn_h,a.Scan.sn_t=h,s.now-1
    local work=a.T.work
    callbacks.tick(0.1)
    check("Expired revive and reject records removed, recent revive kept",not s.revived[h]
        and s.revived[id(2)] and not s.reject[id(3)])
    check("Tries are only remembered for people who still exist",a.T.tries[h]==2 and not a.T.tries[id(4)])
    check("Old aim references released",not a.Scan.far_h and not a.Scan.sn_h)
    check("Update buffer reused and emptied",work==a.T.work and #work==0 and s.tracked[h]==t)
end
do
    local a,p=start()
    p.queries=0
    for k=1,400 do
        a.U.count_kill(id(k),true,false)
        a.U.count_kill(id(k),true,false)
        p.exists[id(k)]=k==1
    end
    check("400 deaths counted once each without synchronous sweeps",p.queries==0 and a.S.stats.kills==400)
    p.unknown=id(4)
    for _=1,110 do
        local before=p.queries
        a.S.real+=0.21
        a.T.sweep_counted()
        assert(p.queries-before<=4)
    end
    check("Bounded sweep keeps only live and unverified handles",#a.S.counted_list==2
        and a.S.counted[h] and a.S.counted[id(4)])
    a.U.count_kill(h,true,true)
    check("A live corpse stays counted after sweep",a.S.stats.kills==400)
end
do
    local a,p=start()
    for k=2,42 do
        local handle=id(k)
        a.T.hold(handle,true)
        a.T.hold(handle,false)
        p.exists[handle]=k==2
    end
    check("Repeated holds do not duplicate entries",#a.T.hold_list==41)
    for _=1,13 do
        local before=p.queries
        a.S.real+=0.11
        a.T.sweep_holds()
        assert(p.queries-before<=4)
    end
    check("Hold sweep is bounded and preserves foreign owners",#a.T.hold_list==1 and a.T.holds[id(2)].external)
end
do
    local a,p,t=start()
    a.cfg.nearby_on=true
    a.T.track(id(2))
    -- 1.0.2.1 answers with the address of a new list: how many at +8, 16-byte handles from +40
    local at,list,asked,other=0x1F2_3456_7890,{h,h},nil,false
    replies["PED::GET_PED_NEARBY_PEDS"]=function(_,buf)
        assert(buffer.readu32(buf,0)==0 and buffer.readu32(buf,4)==0,"asked with a clean buffer")
        buffer.writeu32(buf,0,at%2^32)
        buffer.writeu32(buf,4,at//2^32)
    end
    vise.memory={read=function(address,size)
        asked=address
        if address~=0x1F2_3456_7890 then return nil end
        local b=buffer.create(size)
        buffer.writeu32(b,if other then 16 else 8,#list)
        buffer.writeu32(b,12,32)
        if not other then buffer.writeu32(b,16,16) end
        for i,k in list do buffer.writestring(b,24+i*16,k) end
        return b
    end}
    local function look() a.Scan.nb_next=0 return a.Scan.nearby() end
    check("Duplicate handles cannot validate the nearby list",not look() and asked==at)
    list={id(70),id(71),h}
    check("Strangers and one familiar face can't either",not look() and not a.S.tracked[id(70)])
    at=0
    check("No address, no read past it",not look())
    at=0x1F2_3456_7890
    for _=1,6 do look() end
    check("The log says what the list looks like, once",not a.Scan.nb_off and not look()
        and select(2,string.gsub(table.concat(p.logs),"can't be read yet",""))==1)
    local hexed=string.gsub(h,".",function(c)return string.format("%02X",string.byte(c))end)
    local dump=string.match(table.concat(p.logs,"\n"),"nearby list: [^\n]*") or ""
    check("With enough to work out the layout from a log",string.find(dump,"0300000020000000",1,true)~=nil
        and string.find(dump,"someone watched: "..string.sub(hexed,1,28),1,true)~=nil and #dump<230)
    a.S.real+=100
    list={h,id(2)}
    check("Two distinct tracked NPCs confirm the list, however long it took",look())
    list={h,id(2)}
    for i=50,61 do table.insert(list,id(i)) end
    local before=a.S.count
    look()
    check("A new crowd is taken in a few at a time",a.S.count==before+5 and a.Scan.nb_next<=a.S.real+0.11)
    look() look()
    check("Until everyone is watched",a.S.count==before+12 and a.S.tracked[id(61)]~=nil)
    other=true
    check("The count is found where VISE's menu reads it, too",look())
    other=false
    list={}
    check("An empty list keeps the old finder going",not look())
    for i=1,32 do list[i]=id(100+i) p.x[id(100+i)]=80 end
    check("So does a full one",not look())
    list={h,id(2)}
    a.Scan.nb_next=0
    for i=3,34 do a.T.track(id(i)) end
    p.writes=0
    a.S.now+=26
    a.Scan.nb_next=0
    a.Scan.nearby()
    a.U.watch_tick(t)
    check("Nearby records refresh even when the discovery budget is full",
        a.S.tracked[h]==t and t.seen_t==a.S.now and p.writes==0 and #a.Scan.neighbours==0)
end
do
    local a,p=start()
    a.S.weapon_cls,a.S.gun,a.F.wall_ok,a.S.next_weapon="gun",5,true,1000
    p.cam,p.probes=0,0
    callbacks.tick(1/60)
    check("Close and far scans share one camera read",p.cam==1 and p.probes>=3)
end
print(passed,"controller and tracking checks passed")
