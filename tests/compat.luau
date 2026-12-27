-- Test the actual on_tick callback with simulated natives. No game or DLL required.
local function boot()
-- INSERT SCRIPT
    return {C=C,S=S,T=T,M=M,cfg=cfg,Lab=Lab,N=N,P=P,Scan=Scan,stats=S.stats}
end

local passed=0
local function check(message,ok)
    assert(ok,message)
    passed+=1
    print("PASS",message)
end
local player=string.rep("p",16)
local ped=string.rep("a",16)
local event="agiis_euphoria.compat.v1"
local detector="agiis_euphoria.detector.v1"
local installed={installed=true,loaded=true,venues=detectorRows}
local greet=false -- the start message has its own tests below
local function start(x,y,z,seed,packet)
    data,callbacks,calls,replies=table.clone(seed or {}),{},{},{}
    local p={x=x,y=y,z=z,nx=x+1,ny=y,nz=z,hp=960,mx=960,live=true,target=true,playerKnown=true}
    vise.events={on=function(name,fn) callbacks[name]=fn return 1 end}
    vise.native.available=function() return true end
    vise.input.is_down,vise.input.just_pressed=no,no
    vise.storage.set=storeValue
    vise.storage.get=function(k) return data[k] end
    p.character,p.handle,p.camera=101,player,true
    replies["PLAYER::PLAYER_PED_ID"]=function() return p.handle end
    replies["PLAYER::_GET_CURRENT_PLAYER_ID"]=function() return p.character end
    replies["DLC::GET_IS_LOADING_SCREEN_ACTIVE"]=function() return p.loading==true end
    replies["CAMERA::IS_SCREEN_FADED_OUT"]=function() return p.black==true end
    replies["STREAMING::IS_PLAYER_SWITCH_IN_PROGRESS"]=function() return p.switching==true end
    replies["CAMERA::IS_GAMEPLAY_CAM_RENDERING"]=function() return p.camera end
    replies["ENTITY::GET_ENTITY_COORDS"]=function(h)
        if h==player then
            if not p.playerKnown then error("position unavailable") end
            return p.x,p.y,p.z
        end
        return p.nx,p.ny,p.nz
    end
    replies["ENTITY::DOES_ENTITY_EXIST"]=function() return p.live end
    replies["PED::IS_PED_HUMAN"]=function(h) return h==ped end
    replies["PED::IS_PED_A_PLAYER"]=function(h) return h==player end
    replies["PED::GET_MELEE_TARGET_FOR_PED"]=function() return if p.target then ped else nil end
    replies["ENTITY::GET_ENTITY_HEALTH"]=function() return p.hp end
    replies["ENTITY::GET_ENTITY_MAX_HEALTH"]=function() return p.mx end
    replies["ENTITY::SET_ENTITY_HEALTH"]=function(_,v) p.hp=v end
    replies["ENTITY::SET_ENTITY_MAX_HEALTH"]=function(_,v) p.mx=v end
    replies["PED::SET_PED_MAX_HEALTH"]=replies["ENTITY::SET_ENTITY_MAX_HEALTH"]
    replies["ENTITY::GET_ENTITY_HEIGHT_ABOVE_GROUND"]=function() return 1 end
    p.toasts={}
    vise.gameui={hud=function(kind,title,message)
        assert(kind==11 and title=="Agii's Euphoria")
        table.insert(p.toasts,message)
        return #p.toasts
    end}
    local a=boot()
    if not greet then a.C.hello=ignore end
    if packet~=false then callbacks[detector](packet or installed) end
    a.cfg.tough_on=false
    a.cfg.game_down=0 -- the game's own disabled state has its own tests
    a.cfg.kill_anyone,a.cfg.kill_allies,a.cfg.guns_anywhere=true,true,true
    a.cfg.fight_on,a.cfg.ko_on,a.cfg.fist_ko=true,true,true
    a.cfg.bleed_on,a.cfg.ko_slowmo,a.cfg.revive_on=true,true,true
    return a,p
end
local function tick(n)
    for _=1,n or 1 do callbacks.tick(0.1) end
end
local function move(p,x,y,z)
    p.x,p.y,p.z,p.nx,p.ny,p.nz=x,y,z,x+1,y,z
end
local function noHealthWrites()
    return not calls["ENTITY::SET_ENTITY_HEALTH"] and not calls["ENTITY::SET_ENTITY_MAX_HEALTH"]
        and not calls["PED::SET_PED_MAX_HEALTH"]
end
local function onlyVisualCalls()
    for k in calls do
        if not (string.find(k,"::GET_",1,true) or string.find(k,"::IS_",1,true) or string.find(k,"::_IS_",1,true)
            or k=="PLAYER::PLAYER_PED_ID" or k=="PLAYER::_GET_CURRENT_PLAYER_ID" or k=="ENTITY::DOES_ENTITY_EXIST"
            or k=="PED::APPLY_PED_DAMAGE_PACK"
            or k=="GRAPHICS::_ADD_BLOOD_POOL_AT_COORDS_WITH_PARAMS" or k=="GRAPHICS::_ADD_BLOOD_POOL_AT_COORDS") then
            error("Gameplay call reached the game while in blood-only mode: "..k)
        end
    end
    return true
end

for _,venue in {{"The Cage",-1169.4,1236.3,4.185},{"B.A.M. Backyard",-2822,-3345.5,5.4},{"Under the Causeway",305.6,-1510.1,1.4}} do
    local a,p=start(venue[2],venue[3],venue[4])
    tick()
    check(venue[1].." enters blood-only mode on the first frame",a.C.mode=="blood"
        and a.M.info_text("compat_area")==venue[1] and a.S.count==0 and p.hp==960 and p.mx==960)
    -- Replay a slam, Fight Club's health correction, ordinary blows and
    -- the knockout line observed at 192/960 HP. Do not let Euphoria decide the KO.
    for _,hp in {704,345,628,614,601,587,574,529,517,479,442,404,370,337,303,269,235,202,168,192} do
        p.hp=hp
        tick(2)
        assert(p.hp==hp and p.mx==960 and not a.S.tracked[ped] and a.S.count==0)
    end
    check(venue[1].." preserves Fight Club's own knockout and health bar",p.hp==192 and p.mx==960 and
        a.stats.kos==0 and a.stats.kills==0 and noHealthWrites() and onlyVisualCalls())
    check(venue[1].." shows facial blood and drops",calls["PED::APPLY_PED_DAMAGE_PACK"]
        and calls["GRAPHICS::_ADD_BLOOD_POOL_AT_COORDS_WITH_PARAMS"] and a.C.effects==18)
    p.hp=0
    tick(3)
    check(venue[1].." no revival or forced death at zero HP",p.hp==0 and a.stats.revived==0 and onlyVisualCalls())
    callbacks.unload()
    check(venue[1].." unload is passive",onlyVisualCalls())
end

do
    local a,p=start(-1169,1236,4)
    tick()
    a.S.test_requested=true
    a.M.open=true
    a.M.update_pause()
    a.M.open=false
    a.Lab.run_test()
    a.Lab.sound_on_me(2)
    a.N.set_health(ped,0)
    a.N.set_max_health(ped,80000)
    a.N.injured_walk(ped,true,1)
    a.N.move_rate(ped,0.15)
    a.N.move_limit(ped,0)
    a.N.drunk(ped,true,1)
    a.N.ragdoll(ped,1,500,15000)
    a.P.queue(ped,10,10,10,10,10,10)
    a.T.track(ped)
    a.T.revive(ped,nil)
    tick()
    check("Test shortcut, menu pause and direct setters cannot touch the fight",not a.S.test_requested and
        not a.S.tracked[ped] and #a.S.pushes==0 and p.hp==960 and p.mx==960 and onlyVisualCalls())
    p.playerKnown=false
    tick()
    check("A missed position read retains protection",a.C.mode=="blood" and onlyVisualCalls())
    p.playerKnown=true
    p.x=-1169+45
    tick()
    check("Exit margin prevents boundary chatter",a.C.mode=="blood")
    p.x=-1169+52
    tick()
    check("Player outside still cannot track the fighter inside",not a.C.mode and not a.S.tracked[ped] and noHealthWrites())
    move(p,0,0,1)
    tick()
    check("Away from the venue ordinary reactions return",a.S.tracked[ped] and p.hp==100960)
    move(p,-1169,1236,4)
    p.hp,p.mx=192,960
    table.clear(calls)
    tick()
    check("Entering after Fight Club took control cannot subtract old health",a.C.mode=="blood" and
        p.hp==192 and p.mx==960 and not a.S.tracked[ped] and onlyVisualCalls())
end
do
    local a,p=start(0,0,1)
    tick()
    assert(a.S.tracked[ped])
    a.P.queue(ped,1,1,1,5,5,1)
    a.N.injured_walk(ped,true,1)
    a.N.move_rate(ped,0.5)
    a.N.move_limit(ped,0)
    table.insert(a.Lab.later,{t=a.S.tracked[ped],at=99,n=1})
    move(p,306,-1510,1)
    table.clear(calls)
    tick()
    check("Handoff removes only Agii's prior limp and speed limits without forcing a fall",
        calls["PED::_FAKE_SET_PED_LOCO_INJURED"][2]==false and calls["PED::SET_PED_MOVE_RATE_OVERRIDE"][2]==1
        and calls["PED::SET_PED_MAX_MOVE_BLEND_RATIO"][2]==3 and not calls["PED::_REQUEST_RAGDOLL_FOR_PED"])
    check("Entry first removes only an intact Euphoria health bonus",p.hp==960 and p.mx==960 and #a.S.pushes==0
        and #a.Lab.later==0 and a.S.count==0)
    table.clear(calls)
    p.hp=380
    tick(20)
    check("After handoff no retries or gameplay writes occur",onlyVisualCalls() and p.hp==380)
end
do
    local a,p=start(-1169,1236,4)
    p.target=false
    replies["PED::GET_CLOSEST_PED"]=function(_,_,_,_,_,_,buf)
        buffer.writestring(buf,0,ped)
        return true
    end
    a.cfg.face_from=1
    tick()
    p.hp=900
    tick()
    check("Undercard gets visual blood via the closest-ped fallback",calls["PED::APPLY_PED_DAMAGE_PACK"] and onlyVisualCalls())
    table.clear(calls)
    a.cfg.blood_on=false
    p.hp=400
    tick()
    check("Blood off never falls through to ordinary damage handling",not calls["PED::APPLY_PED_DAMAGE_PACK"] and onlyVisualCalls())
    a.cfg.blood_on=true
    tick()
    check("Blood switch starts with a fresh sample",not calls["PED::APPLY_PED_DAMAGE_PACK"] and onlyVisualCalls())
    a.cfg.enabled=false
    tick()
    check("Master switch off mutes the observer",a.C.info("compat_state")=="Mod off" and onlyVisualCalls())
    p.hp=192
    vise.input.just_pressed=function(k) return k=="R" end
    vise.input.is_down=function(k) return k=="CTRL" or k=="SHIFT" end
    tick()
    vise.input.is_down,vise.input.just_pressed=no,no
    check("Re-enable in the ring shows blood only without replaying an old hit",a.cfg.enabled
        and a.S.note_text=="The Cage - Euphoria blood only" and a.C.info("compat_state")=="Blood only"
        and not calls["PED::APPLY_PED_DAMAGE_PACK"] and p.hp==192 and p.mx==960 and onlyVisualCalls())
    p.hp=181
    tick()
    check("After re-enabling, new hits can show blood without knockouts",calls["PED::APPLY_PED_DAMAGE_PACK"]
        and onlyVisualCalls() and a.stats.kos==0 and p.hp==181)
end

do
    -- A controller can restore HP and maximum on separate ticks. The
    -- existing knockout must not be resumed or cleaned up over its changes.
    local a,p=start(0,0,1)
    tick()
    local t=a.S.tracked[ped]
    assert(t and p.mx==100960)
    t.state,t.rag_lock,t.took_control,t.rag_until="ko",true,true,a.S.now+10
    t.ko_dies,t.bleed_fast=true,100
    a.N.injured_walk(ped,true,1)
    a.N.move_rate(ped,0.4)
    a.N.move_limit(ped,0)
    table.insert(a.Lab.later,{t=t,at=a.S.now,n=1})
    a.P.queue(ped,1,1,1,5,5,1)
    move(p,-1169,1236,4)
    p.hp=192
    table.clear(calls)
    tick()
    check("A partial Fight Club reset never wakes or finishes an old knockout",p.mx==100960 and p.hp==192
        and not a.S.tracked[ped] and #a.S.pushes==0 and #a.Lab.later==0 and onlyVisualCalls())
    p.mx=960
    tick(120)
    check("No delayed bleed, task, revive or get-up write after Fight Club takes over",
        p.hp==192 and p.mx==960 and noHealthWrites() and onlyVisualCalls() and a.stats.kos==0)
end
do
    local a,p=start(0,0,1)
    tick()
    a.S.tracked[ped].rag_lock=true
    move(p,-2822,-3346,5)
    p.hp=0
    replies["ENTITY::IS_ENTITY_DEAD"]=function() return true end
    replies["PED::IS_PED_DEAD_OR_DYING"]=function() return true end
    table.clear(calls)
    tick()
    check("A downed fighter receives no ragdoll unlock or health reset on entry",
        p.hp==0 and a.C.mode=="blood" and onlyVisualCalls())
end
do
    local a,p=start(-1169,1236,4)
    tick()
    a.cfg.face_from=1
    replies["PED::APPLY_PED_DAMAGE_PACK"]=function() error("simulated failed visual") end
    p.hp=192
    tick(3)
    check("A failed face effect cannot enable combat",calls["PED::APPLY_PED_DAMAGE_PACK"]
        and p.hp==192 and not a.S.tracked[ped] and a.C.mode=="blood" and onlyVisualCalls())
end
do
    -- Legacy switches could disable every built-in venue.
    local a,p=start(-2795.4,-3350.3,4.3,{compat_v1="01102"})
    tick()
    check("Old Three venues OFF cannot disable automatic protection at Abel",a.C.mode=="blood"
        and a.C.info("compat_area")=="B.A.M. Backyard" and a.C.info("compat_clubs")=="Auto")
    move(p,-2821.2,-3345.9,4.38)
    for _,hp in {816,791,806,792,801,776,797,339,394,374,386,321,376,375,374,344,369} do
        p.hp=hp
        callbacks[detector](installed)
        tick(2)
        assert(a.S.count==0 and p.hp==hp and p.mx==960 and onlyVisualCalls())
    end
    check("Fight Club detected exactly once despite repeated broadcasts",#p.toasts==1 and
        p.toasts[1]=="Fight Club compatibility detected - Agii's Euphoria  -  Ring protection enabled")
    check("No settings migration or manual compatibility switches",data.compat_v1=="01102" and not a.C.toggle)
    callbacks[detector]({installed=false,loaded=false,venues=""})
    tick(12)
    check("A late negative cannot turn off active protection",a.C.mode=="blood" and onlyVisualCalls())
    -- This point distinguishes the true corner centre from the marker.
    p.x,p.y=-2821.175+49.9,-3345.9
    tick()
    check("Corner-derived exit margin covers the actual B.A.M. ring",a.C.mode=="blood")
    p.x+=0.2
    tick()
    check("Past the outer boundary free roam resumes",not a.C.mode)
end
do
    local a,p=start(-2821.2,-3345.9,4.38,{compat_v1="01112"})
    tick()
    for i=1,240 do
        if i==10 then p.hp=376 end
        if i==151 then p.hp=192 end
        callbacks.tick(1/240)
        assert(a.C.mode=="blood" and a.S.count==0)
    end
    check("A 240 Hz menu and legacy debug save cannot retrigger a KO at the ring",
        p.hp==192 and p.mx==960 and a.stats.kos==0 and onlyVisualCalls())
end
do
    local a,p=start(-1169,1236,4,nil,{installed=false,loaded=false,venues=""})
    tick(15)
    check("No DLL leaves free roam active without a notification",not a.C.mode and a.S.count==1
        and a.C.info("compat_clubs")=="Not found" and #p.toasts==0)
    callbacks[detector](installed)
    tick(2)
    check("Late DLL detection protects the venue before the popup",a.C.mode=="blood"
        and a.S.count==0 and #p.toasts==0 and p.hp==960)
    tick(14)
    check("Late DLL detection confirms protection after gameplay settles",#p.toasts==1)
end
do
    local a,p=start(7,8,55,nil,false)
    tick()
    check("No health writes while first detector event is pending",a.C.mode=="pause" and onlyVisualCalls())
    callbacks[detector]({installed=true,loaded=false,venues="Moved ring|7|8|0|3\n"})
    tick(25)
    check("An installed DLL and relocated venue with unspecified height activate automatically",
        a.C.mode=="blood" and a.C.info("compat_area")=="Moved ring" and #p.toasts==1 and onlyVisualCalls())
    move(p,-1169,1236,4)
    tick(2)
    check("Complete replacement venue list takes precedence over old locations",not a.C.mode)
end
do
    local a,p=start(306,-1510,0.4,{compat_v1="00001"},false)
    tick(50)
    check("Missing detector falls back to known rings without claiming a DLL",a.C.mode=="blood"
        and a.C.info("compat_clubs")=="Default zones" and onlyVisualCalls() and #p.toasts==0)
    callbacks[detector]({installed=true,loaded=true,venues="invalid|x|nan|0|1\n"})
    tick(3)
    check("Malformed venue data keeps ring protection",a.C.mode=="blood" and onlyVisualCalls())
end
do
    local a,p=start(-1169,1236,4)
    vise.gameui.hud=function() error("no HUD") end
    tick(15)
    check("Overlay notification survives game HUD failure",a.S.note_text=="Agii: Fight Club compatibility detected - Agii's Euphoria  -  Ring protection enabled"
        and a.C.mode=="blood" and onlyVisualCalls())
end
do
    local a,p=start(0,0,1,nil,{installed=false,loaded=false,venues=""})
    local send=callbacks[event]
    local hex=string.rep("61",16)
    send({kind="npc",owner="club",id="a",handle=hex,seconds=8})
    send({kind="npc",owner="mission",id="b",handle=hex,seconds=3})
    tick()
    check("Two developers can protect the same NPC",a.C.info("compat_owners")=="2" and a.C.info("compat_npcs")=="1" and noHealthWrites())
    send({kind="release",owner="club",id="a"})
    tick()
    check("Releasing one owner's request preserves the other",a.C.info("compat_owners")=="1" and noHealthWrites())
    tick(35)
    check("An expired request releases the NPC",a.C.info("compat_owners")=="0" and a.S.tracked[ped]~=nil)
    send({kind="pause",owner="mission",id="pause",seconds=4})
    tick()
    check("Temporary suspension releases existing tracking",a.C.mode=="pause" and p.hp==960 and p.mx==960)
    table.clear(calls)
    p.hp=900
    tick(5)
    check("A pause produces no visual writes",not calls["PED::APPLY_PED_DAMAGE_PACK"] and onlyVisualCalls())
    send({kind="release",owner="mission",id="pause"})
    send({kind="zone",owner="club",id="ring",x=1,y=0,z=1,radius=20,seconds=5})
    tick()
    check("Developer area suspends the world loop",a.C.mode=="pause" and not a.S.tracked[ped])
    send({kind="release",owner="club",id="ring"})
    send({kind="pause",owner="bad",id="",seconds=5})
    send({kind="zone",owner="bad",id="z",x=0/0,y=0,z=0,radius=50,seconds=5})
    send({kind="npc",owner="bad",id="h",handle="xx",seconds=5})
    send({kind="pause",owner="bad",id="t",seconds=math.huge})
    tick()
    check("Invalid requests rejected without leaving a pause",not a.C.mode and a.C.info("compat_owners")=="0")
    tick(60)
    check("Other compatible mods announce once each",#p.toasts==2
        and p.toasts[1]=="club compatibility detected - Agii's Euphoria is ready"
        and p.toasts[2]=="mission compatibility detected - Agii's Euphoria is ready")
end

-- Exercise the green text fallback when there is no UI kit in the host.
local function overlay(p)
    p.text={}
    vise.ui.available=function() return true end
    vise.ui.viewport_size=function() return 1920,1080 end
    vise.ui.measure_text=function(s) return #s*7,32 end
    vise.ui.draw_rect=function() end
    vise.ui.draw_text=function(x,y,s,r,g,b,a) table.insert(p.text,{s=s,r=r,g=g,b=b,a=a}) end
end
do
    local a,p=start(-1169,1236,4)
    overlay(p)
    p.loading=true
    tick(55)
    check("A player handle during loading never spends the notice",not a.S.compat_popup and #p.toasts==0)
    check("Ring protection is immediate while the message waits",a.C.mode=="blood" and noHealthWrites() and onlyVisualCalls())
    p.loading,p.character=false,0
    tick(18)
    check("Wait for a story character",not a.S.compat_popup)
    p.character,p.black=101,true
    tick(18)
    check("Wait through a black screen",not a.S.compat_popup)
    p.black,p.switching=false,true
    tick(18)
    check("Wait through character switching",not a.S.compat_popup)
    p.switching,p.camera=false,false
    tick(18)
    check("Do not announce during a non-gameplay camera",not a.S.compat_popup)
    p.camera,p.playerKnown=true,false
    tick(20)
    check("Wait for readable player coordinates",not a.S.compat_popup)
    p.playerKnown=true
    tick(9)
    p.character=202
    tick(9)
    check("Switching the active character restarts the settling period",not a.S.compat_popup)
    a.M.open=true
    tick(30)
    check("The F1 menu cannot consume a queued compatibility popup",not a.S.compat_popup)
    a.M.open=false
    tick(16)
    local banner=a.S.compat_popup
    check("A playable character gets a five-second confirmation",banner and banner.visible and banner.left>4
        and banner.title=="Fight Club compatibility detected" and banner.tone=="green" and #p.toasts==0)
    callbacks.hud()
    local message=p.text[#p.text]
    check("Both lines use green, including the enabled status",string.find(message.s,banner.title,1,true)
        and string.find(message.s,"Ring protection enabled",1,true) and message.g>message.r and message.g>message.b)
    p.black=true
    tick(45)
    check("A later fade hides the popup and pauses its time",a.S.compat_popup==banner and not banner.visible and banner.left>3)
    p.black=false
    tick(17)
    check("The original notice resumes after the fade",a.S.compat_popup==banner and banner.visible)
    for _=1,15 do callbacks[detector](installed) tick(6) end
    check("Repeated detector events cannot restart the popup",not a.S.compat_popup and #p.toasts==0)
    table.clear(calls)
    tick(5)
    check("No extra camera or character checks while idle",not calls["CAMERA::IS_GAMEPLAY_CAM_RENDERING"]
        and not calls["PLAYER::_GET_CURRENT_PLAYER_ID"] and onlyVisualCalls())
end
do
    local a,p=start(-1169,1236,4,nil,{installed=true,loaded=false,venues=detectorRows})
    overlay(p)
    tick(18)
    check("A DLL on disk alone is never a green success",a.S.compat_popup and a.S.compat_popup.tone=="off"
        and a.S.compat_popup.title=="Fight Club files detected" and a.C.mode=="blood")
    callbacks[detector](installed)
    tick(8)
    check("A late DLL load with identical venues upgrades the status",a.S.compat_popup and a.S.compat_popup.tone=="green"
        and a.S.compat_popup.title=="Fight Club compatibility detected" and onlyVisualCalls())
    a.cfg.enabled=false
    tick()
    check("Disabling Agii clears a green status",not a.S.compat_popup)
end
do
    local a,p=start(-1169,1236,4)
    overlay(p)
    a.cfg.enabled=false
    tick(18)
    check("Disabled Agii cannot claim active compatibility",a.S.compat_popup and a.S.compat_popup.tone=="off"
        and a.S.compat_popup.detail=="Agii's Euphoria is off")
    a.cfg.enabled=true
    tick(7)
    check("Enabling an initially disabled mod confirms protection",a.S.compat_popup and a.S.compat_popup.tone=="green")
    vise.native.available=no
    tick(60)
    check("Missing game access suspends the timer",a.S.compat_popup and not a.S.compat_popup.visible)
    vise.native.available=function() return true end
    tick(17)
    check("Returning to the loaded character resumes the notice",a.S.compat_popup and a.S.compat_popup.visible)
end
do
    local a,p=start(-1169,1236,4,nil,{installed=true,loaded=false,venues=detectorRows})
    overlay(p)
    p.loading=true
    tick(20)
    callbacks[detector](installed)
    p.loading=false
    tick(18)
    check("A DLL loaded during startup gets just the final status",a.S.compat_popup and a.S.compat_popup.tone=="green")
    tick(62)
    check("No stale file-only message follows successful detection",not a.S.compat_popup)
end
do
    local a,p=start(5,6,7,nil,{installed=false,loaded=false,venues=""})
    overlay(p)
    for _=1,5 do callbacks[event]({kind="pause",owner="Training",id="one",seconds=25}) end
    callbacks[event]({kind="pause",owner="Gym",id="other",seconds=25})
    tick(18)
    check("Other participating mods use the same green popup",a.S.compat_popup and a.S.compat_popup.tone=="green"
        and a.S.compat_popup.title=="Training compatibility detected")
    tick(57)
    check("Different mod notices are shown one at a time",a.S.compat_popup and a.S.compat_popup.title=="Gym compatibility detected")
    tick(65)
    check("Duplicate requests cannot flood the HUD",not a.S.compat_popup and #p.toasts==0)
end
-- An explicit handoff or new target must still be checked between two
-- scheduled updates of a quiet NPC.
for _,case in {"custom","target","queue","idle"} do
    local a,p=start(0,0,1)
    a.cfg.kill_anyone=false
    tick()
    local t=assert(a.S.tracked[ped])
    p.target=false
    a.S.melee_target=nil
    t.slot=a.S.wtick%2
    assert(not a.T.due(ped,t,(a.S.wtick+1)%2))
    if case=="custom" then
        callbacks[event]({kind="npc",owner="fight",id="A",handle=string.rep("61",16),seconds=2})
    else
        p.nx,p.ny,p.nz=-1169,1236,4
        p.target=case=="target"
        if case=="queue" then
            a.P.queue(ped,1,1,1,5,5,1)
            table.insert(a.Lab.later,{t=t,at=a.S.now,n=1})
        end
    end
    table.clear(calls)
    tick()
    if case=="custom" or case=="target" then
        check("Immediate protection on an idle frame - "..case,not a.S.tracked[ped] and p.hp==960 and p.mx==960)
    else
        check("Idle frame cannot write over a remote venue - "..case,noHealthWrites()
            and #a.S.pushes==0 and #a.Lab.later==0 and not calls["PED::_REQUEST_RAGDOLL_FOR_PED"])
        tick(26) -- a passer-by is looked up once a second
        check("Remote handoff within a second - "..case,not a.S.tracked[ped] and p.hp==960 and p.mx==960)
    end
end

-- Story missions and cutscenes --------------------------------------------------------------------------
local absent={installed=false,loaded=false,venues=""}
local function said(p,words)
    local n=0
    for _,l in p.logs do if string.find(l,words,1,true) then n+=1 end end
    return n
end
local function storyStart(mode,story)
    local p
    vise.story=story or {is_mission_active=function()
        if p and p.busy then return nil,"unavailable" end
        return p~=nil and p.mission==true
    end}
    local a
    a,p=start(0,0,1,nil,absent)
    a.cfg.missions,a.cfg.kill_anyone=mode or a.cfg.missions,false
    p.logs={}
    vise.log=function(s) table.insert(p.logs,s) end
    replies["ANIMSCENE::_IS_CUTSCENE_PLAYING"]=function() return p.scene==true end
    replies["CAMERA::IS_GAMEPLAY_CAM_RENDERING"]=function() return p.scene~=true or p.normalView==true end
    replies["ENTITY::IS_ENTITY_A_MISSION_ENTITY"]=function(h) return h==ped and p.theirs==true end
    tick(8)
    return a,p
end
do
    local a,p=storyStart()
    check("Free roam runs as always",not a.C.mode and a.S.tracked[ped] and p.hp==100960)
    p.mission=true
    tick(6)
    check("A mission starts: the mod rests and hands everyone back",a.C.mode=="pause" and a.S.count==0
        and p.hp==960 and p.mx==960)
    check("The menu says why",a.C.info("compat_state")=="Paused" and a.C.info("compat_area")=="Mission")
    check("One note about it",string.find(a.S.note_text,"rests during the mission",1,true)~=nil)
    table.clear(calls)
    p.hp=0
    tick(20)
    check("Someone the mission wants down stays down",noHealthWrites() and onlyVisualCalls() and a.S.count==0)
    p.hp,p.scene=960,true
    a.S.note_text=""
    tick(6)
    check("A cutscene inside it changes nothing",a.C.mode=="pause" and a.C.info("compat_area")=="Cutscene")
    p.scene=false
    tick(6)
    check("And brings no second note",a.C.info("compat_area")=="Mission" and a.S.note_text=="")
    p.busy=true
    tick(8)
    check("VISE too busy to answer for a moment: still the mission",a.C.mode=="pause" and a.C.info("compat_area")=="Mission")
    p.busy=false
    p.mission=false
    tick(8)
    check("After the mission everyone is watched again",not a.C.mode and a.S.tracked[ped] and p.hp==100960
        and a.S.note_text=="Euphoria normal reactions restored")
end
do
    local a,p=storyStart()
    a.S.note_text=""
    p.scene=true
    tick(6)
    check("A cutscene outside a mission pauses the mod without a word",a.C.mode=="pause" and p.hp==960 and a.S.note_text=="")
    tick(400)
    check("However long it takes",a.C.mode=="pause" and p.hp==960 and said(p,"the mod goes on")==0)
    p.scene=false
    tick(8)
    check("And it goes on after it",not a.C.mode and a.S.tracked[ped]~=nil and a.S.note_text=="")
    check("The log tells both",said(p,"cutscene: one is playing")==1 and said(p,"cutscene: over after")==1)
end
do
    -- the game says "cutscene" while you just walk around
    local a,p=storyStart()
    p.scene,p.normalView=true,true
    tick(6)
    check("A cutscene with the normal camera pauses it at first",a.C.mode=="pause")
    local seconds=a.S.real
    while a.C.mode and a.S.real-seconds<30 do tick(1) end
    check("But not for longer than about five seconds",not a.C.mode and a.S.real-seconds<6.5)
    tick(8)
    check("People are watched again",a.S.tracked[ped]~=nil and p.hp==100960 and said(p,"the normal camera is still on")==1)
    tick(200)
    check("It stays that way",not a.C.mode and said(p,"cutscene: one is playing")==1)
    p.scene=false
    tick(8)
    p.scene,p.normalView=true,false
    tick(40)
    check("A real one after it still pauses the mod",a.C.mode=="pause" and p.hp==960)
    p.scene=false
    tick(8)
    for _=1,60 do
        p.scene=true tick(3)
        p.scene=false tick(3)
    end
    check("A flickering answer doesn't fill the log",said(p,"cutscene:")<=90 and not a.C.mode)
end
do
    local a,p=storyStart(2)
    p.mission=true
    tick(8)
    check("Spare story people: the others still react",not a.C.mode and a.S.tracked[ped] and p.hp==100960)
    p.theirs=true
    tick(40)
    check("Someone the mission brought is left alone",not a.C.mode and not a.S.tracked[ped] and p.hp==960 and p.mx==960)
    table.clear(calls)
    a.N.ragdoll(ped,1,500,15000)
    a.P.queue(ped,10,10,10,10,10,10)
    tick(20)
    check("Nothing of the mod reaches them",noHealthWrites() and not calls["PED::_REQUEST_RAGDOLL_FOR_PED"] and #a.S.pushes==0)
    p.mission=false
    tick(8)
    check("After the mission they count again",a.S.tracked[ped] and p.hp==100960)
end
do
    local a,p=storyStart(3)
    p.mission,p.theirs=true,true
    tick(8)
    check("Stay on: missions change nothing",not a.C.mode and a.S.tracked[ped] and p.hp==100960)
    p.scene=true
    tick(6)
    check("But cutscenes still pause it",a.C.mode=="pause" and p.hp==960)
end
do
    local a,p=storyStart(1,{})
    p.mission=true
    tick(80)
    check("An older VISE without the mission check: said once, and the mod runs",not a.C.mode and a.S.tracked[ped]~=nil
        and said(p,"can't tell when one runs")==1)
    p.scene=true
    tick(6)
    check("Cutscenes work there too",a.C.mode=="pause")
    a,p=storyStart(1,{is_mission_active=function() error("no") end})
    tick(80)
    check("A mission check that fails doesn't stop the mod",not a.C.mode and a.S.tracked[ped]~=nil)
end
vise.story=nil
do -- The start message. This suite has no menu kit, so it's the one that says why the menu can't open.
    greet=true
    local none={installed=false,loaded=false,venues=""}
    local a,p=start(5,6,7,nil,none)
    overlay(p)
    p.loading=true
    tick(40)
    check("The start message waits until you're in the game",not a.S.compat_popup)
    p.loading=false
    tick(18)
    local s=a.S.compat_popup
    check("Without VISE's menu files it says so, and what to do",s and s.tone=="off" and string.find(s.detail,"ui_kit.luau is missing",1,true)
        and string.find(s.detail,"Install VISE again",1,true))
    tick(60)
    check("It goes away",not a.S.compat_popup)
    tick(200)
    check("And doesn't come back",not a.S.compat_popup and #p.toasts==0)
    a,p=start(-1169,1236,4)
    overlay(p)
    tick(18)
    check("Fight Club's message comes first",a.S.compat_popup and a.S.compat_popup.title=="Fight Club compatibility detected")
    tick(58)
    check("And then what's wrong with the menu",a.S.compat_popup and a.S.compat_popup.title=="Agii's Euphoria")
    a,p=start(-1169,1236,4,nil,none)
    overlay(p)
    p.loading=true
    tick(5)
    callbacks[detector](installed)
    p.loading=false
    tick(18)
    local first=a.S.compat_popup and a.S.compat_popup.title
    tick(58)
    check("Fight Club can't push that message away",first=="Agii's Euphoria"
        and a.S.compat_popup and a.S.compat_popup.title=="Fight Club compatibility detected")
    greet=false
end
print(passed,"compatibility checks passed")
