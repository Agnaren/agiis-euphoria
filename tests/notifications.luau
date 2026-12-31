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
local overlayDraws=0
vise.ui.viewport_size=function() return 1920,1080 end
vise.ui.draw_text=function() overlayDraws+=1 end
vise.ui.draw_rect=ignore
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
assert(UI and M.page and M.notice_hud)
local draw=UI.draw
-- Send the game drawing path into the recorder. The renderer itself still
-- calculates all glyphs, font sizes, rectangles and screen positions.
draw.use("record")
draw.backend=function() return "game" end
local function pieces() return draw.state.record end
local function greenCount()
    local n=0
    for _,part in pieces() do
        if part[1]=="glyph" and part[7]==255 and part[6]==108 and part[8]==160 then n+=1 end
    end
    return n
end
local function openMenu()
    M.page:open()
    M.page:set_tab(M.save_tab)
    tick(2)
    assert(UI.is_open(M.page))
end
tick(17)
local hello=S.compat_popup
check("The start message says how the menu opens",hello and hello.title=="Agii's Euphoria is ready"
    and hello.detail=="Pause > Agii's Euphoria or R1 + D-pad Up opens the menu" and hello.tone=="green")
check("Every letter of it is on the screen",greenCount()==#string.gsub(hello.title..hello.detail," ",""))
tick(60)
check("For five seconds",not S.compat_popup and greenCount()==0)
S.player=nil
C.hello("Pause > Agii's Euphoria")
callbacks["agiis_euphoria.detector.v1"]({installed=true, loaded=true, venues="The Cage|-1169|1236|4|40\n"})
tick(17)
check("The game HUD receives the enabled popup",S.compat_popup and S.compat_popup.visible
    and S.compat_popup.tone=="green" and not M.notice_error and M.notice_frame==S.real)
check("Kit renders both lines of green text",greenCount()>50)
callbacks.hud()
check("The VISE overlay does not duplicate a rendered popup",overlayDraws==0)
for _,screen in {{1280,720},{1920,1080},{3440,1440},{1024,768}} do
    draw.set_screen(screen[1],screen[2])
    tick()
    local bg
    for _,part in pieces() do
        if part[1]=="rect" and part[6]==4 and part[7]==36 and part[8]==24 and part[5]==94 then bg=part end
        assert(part[2]>=0 and part[3]>=0 and part[2]+part[4]<=draw.width() and part[3]+part[5]<=draw.height())
    end
    check("Centered detection panel fits "..screen[1].."x"..screen[2],
        bg and math.abs(bg[2]+bg[4]/2-draw.width()/2)<0.05 and greenCount()>50)
end
tick(60)
check("The five-second confirmation clears the screen",not S.compat_popup and greenCount()==0)
tick(20)
check("The start message doesn't come on top of it",not S.compat_popup)
cfg.enabled=false
C.hello("Pause > Agii's Euphoria")
tick(17)
check("Not when another one has said it",not S.compat_popup)
cfg.enabled=true
draw.set_screen(1920,1080)
openMenu()
for _,name in {"Realistic","Cinematic","Brutal"} do
    local list=M.page.tabs[M.save_tab].list
    list:_activate(findRow(list,name))
    tick()
    check(name.." confirms in the open Save tab",S.note_text==name.." preset ON" and S.note_tone=="green"
        and greenCount()>=#name+8 and not M.notice_error and M.notice_frame==S.real)
end
for _,density in {"normal","compact"} do
    UI.set_density(density)
    tick()
    local panel
    for _,p in pieces() do
        if p[1]=="rect" and p[6]==4 and p[7]==36 and p[8]==24 then panel=p end
    end
    check("Preset feedback stays above the tabs at "..density.." density",panel and panel[2]>300
        and panel[2]+panel[4]<draw.width() and panel[3]+panel[5]<UI.look.page.tab_y)
end
for i,tab in M.page.tabs do
    M.page:set_tab(i)
    tick()
    check("Room for prompts with feedback on "..tab.name,#pieces()<=360 and greenCount()>0)
end
local spec=findSpec("ground_fight")
M.set_from_ui(spec,false)
check("Toggle shows the real OFF value",S.note_text=="Ground fight  OFF" and S.note_tone=="off")
local expiry=S.note_until
tick()
M.set_from_ui(spec,false)
check("A no-op cannot keep a notice alive",S.note_until==expiry)
M.set_from_ui(spec,true)
check("Toggle shows the real ON value",S.note_text=="Ground fight  ON" and S.note_tone=="green")
local pad=findSpec("pad_open")
local choice=if M.choice_index(pad)==1 then 2 else 1
M.set_from_ui(pad,choice)
check("Choice shows the readable option",S.note_text==pad.label.."  "..pad.options[choice])
local before=#logs
local damage=findSpec("gun_damage")
for i=41,70 do M.set_from_ui(damage,i) end
check("Holding a slider replaces one line without logging every step",
    #logs==before and S.note_text=="Body shot damage  70%" and cfg.gun_damage==0.7)
tick(25)
check("No backlog of old slider values",not M.notice_text() and greenCount()==0)
check("Short detail fits while a notification is using the sprite budget",
    M.notice_detail("Choose an option.\n**Left:** lower.\n**Right:** higher.",320)=="Choose an option.")
M.standard_shots()
check("The damage shortcut has its own confirmation",S.note_text=="Standard shot damage applied")
M.page:close()
tick(3)
M.load_defaults()
check("Full Standard confirms separately",S.note_text=="Standard preset ON")
cfg.enabled=false
M.load_preset(3)
check("A preset chosen while disabled reports the mod is off",S.note_text=="Brutal selected (mod off)"
    and S.note_tone=="off" and not cfg.enabled)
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
                M.set_from_ui(s,value)
                assert(type(S.note_text)=="string" and #S.note_text>0,s.key)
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
overlayDraws=0
callbacks.hud()
check("When the update can't run, VISE's own overlay shows the message",overlayDraws>0 and C.stalled)
M.run_actions=run_actions
tick(90)
overlayDraws=0
callbacks.hud()
check("Running again, the menu kit draws the messages",overlayDraws==0 and not C.stalled)
callbacks.trouble=nil
callbacks.unload()
check("Reload removes the old HUD callback",not M.notice_hud)
print(passed,"notification checks passed")
