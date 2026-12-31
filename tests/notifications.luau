-- Draw the real script using the installed VISE menu toolkit's offline recorder.
local player=string.rep("p",16)
local logs={}
vise.events={on=function(name,fn) callbacks[name]=fn return 1 end}
vise.log=function(message)
    table.insert(logs,message)
    if string.find(message,"failed",1,true) then print(message) end
end
vise.native.available=function() return true end
replies["PLAYER::PLAYER_PED_ID"]=function() return player end
replies["PLAYER::_GET_CURRENT_PLAYER_ID"]=function() return 99 end
replies["ENTITY::DOES_ENTITY_EXIST"]=function() return true end
replies["ENTITY::GET_ENTITY_COORDS"]=function() return -1169,1236,4 end
replies["CAMERA::IS_GAMEPLAY_CAM_RENDERING"]=function() return true end
local toasts={}
vise.gameui.notice=function(kind,title,body,picture,seconds)
    assert(kind=="toast" and title=="" and picture==nil)
    table.insert(toasts,{body=body,seconds=seconds})
    return #toasts
end
local function last() return toasts[#toasts].body end
-- INSERT SCRIPT
local passed=0
local function check(label,ok)
    assert(ok,label)
    passed+=1
    print("PASS",label)
end
local function tick(n)
    for _=1,n or 1 do callbacks.tick(0.1) end
end
local function findRow(list,label)
    for _,row in list.rows do
        if row.label==label then return row end
    end
    error("Missing row "..label)
end
local function findSpec(key)
    for _,tab in M.specs do
        for _,spec in tab do
            if spec.key==key then return spec end
        end
    end
    error("Missing control "..key)
end
assert(UI and M.page and not callbacks.hud)
UI.draw.use("record")
UI.draw.backend=function() return "game" end
local function openMenu()
    M.page:open()
    M.page:set_tab(M.save_tab)
    tick(2)
    assert(UI.is_open(M.page))
end
tick(17)
check("Startup toast has the menu shortcut",#toasts==1 and toasts[1].seconds==5
    and last()=="Agii's Euphoria is ready - F1 or R1 + D-pad Up opens the menu")
cfg.menu_vk=0
M.announced=false
tick(110)
check("Disabled keyboard shortcut is omitted",last()=="Agii's Euphoria is ready - R1 + D-pad Up opens the menu")
cfg.menu_vk=0x70
check("Ring entry appears once between greetings",#toasts==3 and toasts[2].body=="The Cage - Euphoria blood only")
callbacks["agiis_euphoria.detector.v1"]({installed=true, loaded=true, venues="The Cage|-1169|1236|4|40\n"})
tick(17)
check("Compatibility uses VISE",string.find(last(),"Ring protection enabled",1,true))
tick(80)
check("No duplicate HUD callback",not callbacks.hud)
openMenu()
for _,name in {"Realistic","Cinematic","Brutal"} do
    local list=M.page.tabs[M.save_tab].list
    list:_activate(findRow(list,name))
    tick()
    check(name.." confirms in the open Save tab",last()==name.." preset ON")
end
for i,tab in M.page.tabs do
    M.page:set_tab(i)
    tick()
    check("Room for prompts on "..tab.name,#UI.draw.state.record<=360)
end
local spec=findSpec("ground_fight")
M.set_from_ui(spec,false)
tick(3)
check("Toggle shows the real OFF value",last()=="Ground fight  OFF")
local count=#toasts
M.set_from_ui(spec,false)
tick(3)
check("A no-op cannot repeat a toast",#toasts==count)
M.set_from_ui(spec,true)
tick(3)
check("Toggle shows the real ON value",last()=="Ground fight  ON")
local pad=findSpec("pad_open")
local choice=if M.choice_index(pad)==1 then 2 else 1
M.set_from_ui(pad,choice)
tick(3)
check("Choice shows the readable option",last()==pad.label.."  "..pad.options[choice])
local before=#logs
count=#toasts
local damage=findSpec("gun_damage")
for i=41,70 do M.set_from_ui(damage,i) end
tick(3)
check("Holding a slider sends one final value without logging every step",
    #logs==before and #toasts==count+1 and last()=="Body shot damage  70%" and cfg.gun_damage==0.7)
tick(25)
check("No backlog of old slider values",#toasts==count+1)
M.standard_shots()
check("The damage shortcut has its own confirmation",last()=="Standard shot damage applied")
M.page:close()
tick(3)
M.load_defaults()
check("Full Standard confirms separately",last()=="Standard preset ON")
cfg.enabled=false
M.load_preset(3)
check("A preset chosen while disabled reports the mod is off",last()=="Brutal selected (mod off)"
    and not cfg.enabled)
cfg.enabled=true
tick()
local touched=0
for _,tab in M.specs do
    for _,s in tab do
        if s.k=="s" or s.k=="c" or s.k=="t" then
            local old=cfg[s.key]
            local value=if s.k=="s" then (if M.ui_value(s)==s.hi then s.lo else s.hi)
                elseif s.k=="c" then (if M.choice_index(s)==1 then 2 else 1) else not old
            if s.k~="c" or s.options[value] then
                S.pending_setting=nil
                M.set_from_ui(s,value)
                assert(type(S.pending_setting)=="string" and #S.pending_setting>0,s.key)
                touched+=1
                cfg[s.key]=old
            end
        end
    end
end
check("All menu control formats can be displayed",touched>200)

-- Use the installed VISE menu's polling and action queue, including an
-- ambiguous frame where a controller mapper sends both Accept and Back.
replies["ENTITY::GET_ENTITY_COORDS"]=function() return 0,0,1 end
cfg.enabled,cfg.menu_pause=true,true
local requests=0
local original=Scan.crosshair_ped
Scan.crosshair_ped=function() requests+=1 return nil end
local function mainTest()
    UI.input.set_test({})
    if not UI.is_open(M.page) then M.page:open() end
    M.page:set_tab(1)
    local list=M.page.tabs[1].list
    list.selected=table.find(list.rows,findRow(list,"Run test"))
    tick(4)
    assert(M.open and M.paused and not C.mode)
end
local function pad(held)
    UI.input.set_test(held)
    tick()
    UI.input.set_test({})
    tick(3)
end
mainTest()
pad({back=true})
check("B on Run test only closes the menu",not M.open and requests==0 and not S.test_requested)
mainTest()
pad({accept=true,back=true})
check("B overrides a simultaneous Accept on Run test",not M.open and requests==0 and not S.test_requested)
mainTest()
pad({accept=true})
check("A on Run test still selects a target once",not M.open and requests==1 and not S.test_requested)
UI.input.set_test(nil)
Scan.crosshair_ped=original

-- The controller through the real menu kit. In the game the kit reads the same buttons by the same names.
local R1,UP,DOWN,B=0x110AD1D2,0x911CB09E,0x4403F97F,0x308588E6
local held,kept={},0
replies["PAD::IS_CONTROL_PRESSED"]=function(_,hash) return held[hash]==true end
local controls={}
for action,hash in {up=UP,down=DOWN,back=B,tab_right=R1} do
    controls[action]=function() return held[hash]==true end
end
UI.input.use_game_controls(controls,function() kept+=1 end)
local function hold(n,...)
    held={}
    for _,h in {...} do held[h]=true end
    tick(n)
end
local function where()
    return M.page.tab,M.page.tabs[M.page.tab].list.selected
end
cfg.pad_open,cfg.pad_press=3,1
M.page:set_tab(1)
hold(3)
local tab,row=where()
hold(3,R1)
assert(not M.open)
hold(1,R1,UP)
check("Hold R1, press D-pad Up: the real menu opens with the controller's buttons",UI.is_open(M.page) and UI.input.device()=="pad")
hold(12,R1,UP)
local tab2,row2=where()
check("The press that opened it does nothing in it",M.open and tab2==tab and row2==row and kept>=12)
hold(2)
hold(1,DOWN) hold(2)
tab2,row2=where()
check("Then the D-pad moves in it",tab2==tab and row2>row)
hold(1,R1) hold(1,R1,UP) hold(3)
tab2=where()
check("In the menu R1 is the next tab, and with Up it stays open",M.open and tab2==tab+1)
hold(1,B) hold(3)
check("B closes it",not M.open)
hold(3,R1) hold(2,R1,UP) hold(3)
check("And R1 + D-pad Up opens it again",M.open)
hold(1,B) hold(3)
local rows=0
for _,spec in M.specs[1] do
    if spec.key=="pad_open" or spec.key=="pad_press" then
        rows+=1
        assert(#spec.options==(if spec.key=="pad_open" then 7 else 4) and #M.MORE[spec.key]>80 and spec.desc)
    end
end
check("Both controller rows are in Main with their longer text",rows==2)
hold(3)
callbacks.trouble=true
local run_actions=M.run_actions
M.run_actions=function() error("made up") end
tick(40)
check("Update errors use VISE",string.find(last(),"can't run right now",1,true))
M.run_actions=run_actions
tick(90)
callbacks.trouble=nil
M.start_capture()
check("Changing the key prompts once through VISE",string.find(last(),"Press a new menu key",1,true)
    and toasts[#toasts].seconds==10)
callbacks.unload()
print(passed,"notification checks passed")
