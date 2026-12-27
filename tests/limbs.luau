-- Bodies that can lose limbs for as long as they lie there: the switch, what the script asks the plugin for, and what
-- the menu and the log say about it. The plugin is made up here; the real one has its own test (detector_host.cpp).
local function boot()
-- INSERT SCRIPT
    return {S=S,M=M,C=C,cfg=cfg,defaults=DEFAULTS}
end

local passed=0
local function check(label,ok)
    assert(ok,label)
    passed+=1
    print("PASS",label)
end
local ASK,DETECTOR="agiis_euphoria.limbs.v1","agiis_euphoria.detector.v1"
local player=string.rep("p",16)

-- kind: what this plugin can do ("works", "other", "unknown", "refused"), "old" (a plugin from before), "none", "deaf"
-- (it never hears us), "stuck" (it can't put the limit back) or "broken" (asking fails)
local function start(kind,options)
    data,callbacks,calls,replies={},{},{},{}
    local p={state="off",asked={},logs={},wait=0,keys={}}
    vise.log=function(s) table.insert(p.logs,s) end
    vise.native.available=function() return true end
    vise.input.is_down,vise.input.just_pressed=no,no
    vise.storage.set=storeValue
    vise.storage.get=function(k) return data[k] end
    vise.story={is_mission_active=function() return p.mission==true end}
    vise.events={on=function(name,fn) callbacks[name]=fn return 1 end,emit=function(name,payload)
        if name~=ASK then return 0 end
        assert(type(payload)=="table" and type(payload.on)=="boolean","Only on or off")
        table.insert(p.asked,payload.on)
        if kind=="broken" then error("no") end
        if kind~="deaf" then p.wish=payload.on end
        return 1
    end}
    replies["PLAYER::PLAYER_PED_ID"]=function() return player end
    replies["ENTITY::DOES_ENTITY_EXIST"]=function(h) return h==player end
    replies["ENTITY::GET_ENTITY_COORDS"]=function() return 0,0,1 end
    replies["ENTITY::GET_ENTITY_HEALTH"]=function() return 200 end
    replies["ENTITY::GET_ENTITY_MAX_HEALTH"]=function() return 200 end
    replies["ANIMSCENE::_IS_CUTSCENE_PLAYING"]=function() return p.scene==true end
    replies["CAMERA::IS_GAMEPLAY_CAM_RENDERING"]=function() return p.scene~=true end
    if options then data.cfg=options end
    local a=boot()
    p.say=function()
        if kind=="none" then return end
        callbacks[DETECTOR]({installed=false,loaded=false,venues="",files=true,limbs=if kind=="old" then nil else p.state})
    end
    -- The plugin answers right away when it was asked, and says how it is every two seconds.
    p.tick=function(n)
        for _=1,n or 1 do
            callbacks.tick(0.1)
            p.wait+=0.1
            if p.wish~=nil then
                p.state=if kind=="works" or kind=="deaf" then (if p.wish then "on" else "off")
                    elseif kind=="refused" then (if p.wish then "refused" else "off")
                    elseif kind=="stuck" then (if p.wish then "on" else p.state) else kind
                p.wish,p.wait=nil,2
            end
            if p.wait>=2 then
                p.wait=0
                p.say()
            end
        end
    end
    p.said=function(words)
        local n=0
        for _,l in p.logs do if string.find(l,words,1,true) then n+=1 end end
        return n
    end
    p.last=function() return p.asked[#p.asked] end
    p.row=function() return a.M.info_text("compat_limbs") end
    return a,p
end

do -- the switch in the menu
    local a,p=start("works")
    check("On from the start",a.defaults.late_limbs==true and a.cfg.late_limbs==true)
    local tab,at
    for t,rows in a.M.specs do
        for i,row in rows do if row.key=="late_limbs" then tab,at=rows,i end end
    end
    check("The line under it says if it works",tab~=nil and tab[at].label=="Dismember any time" and tab[at+1].id=="compat_limbs"
        and tab[at-1].key=="corpse_bleed")
end
do -- a plugin that can do it
    local a,p=start("works")
    check("Nothing is asked before the plugin is there",#p.asked==0 and p.row()=="starting")
    p.tick(40)
    check("Then once, and it works",#p.asked==1 and p.last()==true and p.state=="on" and p.row()=="yes")
    p.tick(400)
    check("Never again as long as nothing changes",#p.asked==1 and p.said("bodies: they can lose limbs for as long as they lie there")==1)
    a.cfg.late_limbs=false
    p.tick(40)
    check("Switched off: 10 seconds again",#p.asked==2 and p.last()==false and p.state=="off" and p.row()=="off")
    a.cfg.late_limbs=true
    p.tick(40)
    check("And on again, without a second line in the log",#p.asked==3 and p.state=="on"
        and p.said("bodies: they can lose limbs for as long as they lie there")==1)
    a.cfg.enabled=false
    p.tick(40)
    check("The whole mod off: the game's own way",#p.asked==4 and p.state=="off" and p.row()=="off")
    a.cfg.enabled=true
    p.tick(40)
    check("Mod on: back",#p.asked==5 and p.state=="on")
    p.mission=true
    p.tick(40)
    check("In a mission the mod rests, and so does this",a.C.mode=="pause" and #p.asked==6 and p.state=="off" and p.row()=="the mod rests")
    p.mission=false
    p.tick(60)
    check("It comes back after it",a.C.mode==nil and #p.asked==7 and p.state=="on" and p.row()=="yes")
    p.scene=true
    p.tick(20)
    check("The same in a cutscene",a.C.mode=="pause" and p.state=="off")
    p.scene=false
    p.tick(60)
    check("And after it",a.C.mode==nil and p.state=="on")
    -- the plugin was reloaded and knows nothing any more
    local n=#p.asked
    p.state="off"
    p.tick(60)
    check("A plugin that starts over is asked again",#p.asked==n+1 and p.state=="on")
    callbacks.unload("removed")
    p.tick(0)
    check("When the script goes, the limit comes back",p.last()==false and #p.asked==n+2)
    callbacks.unload("removed")
    check("Once",#p.asked==n+2)
end
do -- off from an earlier session
    local a,p=start("works","late_limbs=false;_r=6")
    p.tick(100)
    check("Off stays off: nothing is ever asked",a.cfg.late_limbs==false and #p.asked==0 and p.state=="off" and p.row()=="off")
    callbacks.unload("removed")
    check("Also not at the end",#p.asked==0)
    a,p=start("works","late_limbs=false;_r=6")
    p.state="on" -- the last run of the script never got to say goodbye
    p.tick(60)
    check("A limit that's still lifted from before comes back",#p.asked==1 and p.last()==false and p.state=="off")
    a,p=start("works")
    p.state="on"
    p.tick(100)
    check("Lifted already and wanted: nothing to ask",#p.asked==0 and p.row()=="yes")
end
for kind,row in {other="yes, by another mod",unknown="no, other game version",refused="no, Windows said no"} do
    local a,p=start(kind)
    p.tick(600)
    check("Asked once, said once ("..kind..")",#p.asked==1 and p.row()==row and p.said("bodies: ")==1)
    a.cfg.late_limbs=false
    p.tick(100)
    a.cfg.late_limbs=true
    p.tick(100)
    check("The switch still works ("..kind..")",#p.asked==3 and p.row()==row and p.said("bodies: ")==1 and p.said("an update failed")==0)
end
do -- nobody there, or nobody who understands
    local a,p=start("none")
    p.tick(100)
    check("Without the plugin nothing is asked, and the menu says so",#p.asked==0 and p.row()=="no, plugin missing")
    a,p=start("old")
    p.tick(100)
    check("An old plugin file: the menu says so",#p.asked==0 and p.row()=="no, old plugin file")
    a,p=start("deaf")
    p.tick(600)
    check("One that never answers is asked at most once per packet",#p.asked>=1 and #p.asked<=31 and p.said("an update failed")==0)
    a,p=start("stuck")
    p.tick(100)
    a.cfg.late_limbs=false
    p.tick(600)
    check("One that can't put it back is asked once a second at most",p.row()=="yes" and #p.asked>=2 and #p.asked<=62)
    a,p=start("broken")
    p.tick(600)
    check("Asking that fails stops nothing",#p.asked>=1 and #p.asked<=31 and p.said("an update failed")==0)
    a,p=start("works")
    p.tick(40)
    for _,junk in {5,true,{},{on=true},""} do
        callbacks[DETECTOR]({installed=false,loaded=false,venues="",limbs=junk})
        p.tick(1)
    end
    p.tick(40)
    check("Junk in a packet changes nothing",p.state=="on" and p.row()=="yes" and p.said("an update failed")==0)
    vise.events=nil
end
vise.story=nil
print(string.format("PASS  %d checks on cutting up bodies",passed))
