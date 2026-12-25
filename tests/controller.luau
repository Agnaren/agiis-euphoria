-- Opening the menu with a controller: hold a button, press a direction on the D-pad.
local function boot()
-- INSERT SCRIPT
    return {S=S,M=M,C=C,Pd=Pd,cfg=cfg,DEFAULTS=DEFAULTS,serialize=serialize}
end

local passed=0
local function check(message,ok)
    assert(ok,message)
    passed+=1
    print("PASS",message)
end
local player=string.rep("p",16)
local PHONE=0x4CF871D0
-- what a button does in this simulated game: its three names, VISE's own pad read, and the action itself
local BUTTON={
    R1={0x110AD1D2,0x91E9231C,0x17BEC168,"RB",0xDE794E3E}, L1={0xCBD5B26E,0xE624C062,0xE885EF16,"LB",0xAC4BD4F1},
    L2={0x26E9DC00,0x2B314A1E,0x51104035,"LT",0xF84FA74F}, R2={0x8CC9CD42,0x26E9CD17,0x6FED71BC,"RT",0x07CE1E61},
    Up={0x911CB09E,0x0DC15ADD,0x6319DB71,"DPAD_UP",PHONE}, Down={0x4403F97F,0xB1DA5574,0x05CA7C52,"DPAD_DOWN",0x972F8D1E},
    Left={0xAD7FCC5B,0x1AF81D9E,0xA65EBAB4,"DPAD_LEFT"}, Right={0x65F9EC5B,0x82A9B758,0xDEB34313,"DPAD_RIGHT",0xF1301666},
}
local HOLD={{},{"R1","L1"},{"R1"},{"L1"},{"L2"},{"R2"},{"L2","R2"}}
local PRESS={"Up","Down","Left","Right"}

-- way: which names the game passes on (1 menu, 2 scripts, 3 front end, 4 VISE's pad read, 5 the action itself)
local function start(settings,stored)
    data,callbacks,calls,replies=stored or {},{},{},{}
    local p={down={},off={},opens=0,phone=0,phoneWas=false,reads=0,blocks=0,logs={},stick={},
        way={[1]=true,[5]=true}}
    vise.log=function(s) table.insert(p.logs,s) end
    vise.native.available=function() return true end
    vise.input.is_key_down,vise.input.is_down,vise.input.just_pressed=no,no,no
    vise.input.pad_is_down=function(name)
        if not p.way[4] then return false end
        for b in p.down do if BUTTON[b][4]==name then return true end end
        return false
    end
    replies["PLAYER::PLAYER_PED_ID"]=function() return player end
    replies["ENTITY::DOES_ENTITY_EXIST"]=function() return true end
    replies["ENTITY::GET_ENTITY_COORDS"]=function() return 0,0,1 end
    replies["PAD::IS_CONTROL_PRESSED"]=function(index,hash)
        assert(index==0 and type(hash)=="number")
        p.reads+=1
        if p.off[hash] then return false end
        if p.stick[hash] then return true end
        for b in p.down do
            local own=p.way[b] or p.way
            for i,h in BUTTON[b] do if h==hash and own[i] then return true end end
        end
        return false
    end
    replies["PAD::DISABLE_CONTROL_ACTION"]=function(index,hash,related)
        assert(index==0 and related==false)
        p.off[hash]=true
        p.blocks+=1
    end
    local a=boot()
    a.cfg.log_hits=false
    for k,v in settings or {} do a.cfg[k]=v end
    a.M.page={}
    a.M.toggle=function() p.opens+=1 a.M.open=true end
    -- The menu kit keeps the phone's button from the game while a menu is open, and until every button is let go.
    local kit=false
    local function update()
        callbacks.tick(1/30)
        kit=a.M.open or (kit and next(p.down)~=nil)
        if kit then p.off[PHONE]=true end
    end
    -- One frame: the script's update, then the game looks at the phone's button (p.first: the other way round).
    local function phone()
        local now=p.down.Up and p.way[5] and not p.off[PHONE]
        if now and not p.phoneWas then p.phone+=1 end
        p.phoneWas=now
    end
    function p.run(n,...)
        p.down={}
        for _,b in {...} do p.down[b]=true end
        for _=1,n do
            if p.first then phone() table.clear(p.off) update()
            else table.clear(p.off) update() phone() end
        end
    end
    function p.close() a.M.open=false end
    -- hold, press, let go: did the menu open?
    function p.try(hold,press)
        local before=p.opens
        p.run(3,table.unpack(hold))
        local all=table.clone(hold)
        table.insert(all,press)
        p.run(3,table.unpack(all))
        p.close()
        p.run(2)
        return p.opens-before
    end
    p.run(2)
    p.reads,p.blocks=0,0
    return a,p
end

do
    local a,p=start()
    check("R1 and D-pad Up is the standard",a.DEFAULTS.pad_open==3 and a.DEFAULTS.pad_press==1 and a.Pd.text()==" or R1 + D-pad Up")
    check("Hold R1, press D-pad Up: the menu opens",p.try({"R1"},"Up")==1)
    p.run(10,"R1")
    check("R1 alone does nothing",p.opens==1)
    p.run(10,"Up")
    check("D-pad Up alone does nothing",p.opens==1)
    p.run(2)
    p.run(2,"Up") p.run(3,"Up","R1")
    check("It also opens when Up came first",p.opens==2)
    p.close()
    p.run(60,"Up","R1")
    check("Buttons still held after closing don't open it again",p.opens==2)
    p.run(5,"R1")
    p.run(1,"R1","Up")
    check("One update of a quick tap is enough",p.opens==3)
    p.run(40,"R1","Up")
    check("Once per press",p.opens==3)
end

do -- which of its names the game passes on changes
    local names={"its menus","its scripts","its front end","VISE's pad read"}
    for i=1,4 do
        for j=1,5 do
            local _,p=start()
            p.way={R1={[i]=true},Up={[j]=true},[4]=i==4 or j==4,[5]=j==5}
            local n=p.try({"R1"},"Up")+p.try({"R1"},"Up")+p.try({"R1"},"Up")
            assert(n==3,"R1 by "..names[i]..", Up by "..(names[j] or "the phone")..": "..n.." of 3")
        end
    end
    check("R1 and Up open it by whichever name the game passes them on",true)
end

do -- every choice in the menu
    for h,hold in HOLD do
        for k,press in PRESS do
            local a,p=start({pad_open=h,pad_press=k})
            assert(p.try(if h==1 then {"R1"} else hold,press)==(if h==1 then 0 else 1),a.Pd.text())
            -- any other single button with any direction, and the right button with another direction
            for b in BUTTON do
                if #b==2 and b~="Up" and not (#hold==1 and hold[1]==b) then
                    for _,d in PRESS do assert(p.try({b},d)==0,a.Pd.text().." opened with "..b.." + "..d) end
                end
            end
            for _,d in PRESS do assert(d==press or p.try(hold,d)==0,a.Pd.text().." opened with "..d) end
        end
    end
    check("Every choice works, and only with its own buttons",true)
    local a,p=start({pad_open=5})
    check("L2 and D-pad Up, for example",a.Pd.text()==" or L2 + D-pad Up" and p.try({"L2"},"Up")==1 and p.try({"R1"},"Up")==0)
    p.way={L2={[5]=true},Up={[5]=true},[5]=true}
    check("Also when the game only says that you aim",p.try({"L2"},"Up")==1)
    a.cfg.pad_open=1
    check("Off is off",p.try({"L2"},"Up")==0 and a.Pd.text()=="" and p.reads>0)
    a.cfg.pad_open,a.cfg.pad_press=99,0
    p.run(5,"R1","Up")
    check("A broken setting can't do harm",p.opens==2)
end

do -- the left stick
    local _,p=start()
    p.way={R1={[1]=true},[5]=true}
    p.stick={[0x911CB09E]=true,[0x6319DB71]=true,[0x8FD015D8]=true}
    p.run(60,"R1")
    check("Walking with the stick up and taking cover doesn't open it",p.opens==0)
    p.stick={[0x911CB09E]=true,[0xDEBD7EF6]=true}
    p.run(60,"R1")
    check("Nor does the stick in a car",p.opens==0)
    p.stick={[0x911CB09E]=true,[0x8FD015D8]=true,[0x0DC15ADD]=true}
    p.run(3,"R1")
    check("Where the game's scripts see the D-pad itself, a stick that sticks doesn't matter",p.opens==1)
    p.close()
    p.stick={}
    p.run(2)
    check("The D-pad still does",p.try({"R1"},"Up")==1)
end

do -- the phone
    for _,first in {false,true} do
        local a,p=start()
        p.first=first
        p.run(30,"R1")
        assert(p.blocks==0)
        check("Nothing is kept from the game before the D-pad is known to come through",true)
        assert(p.try({"R1"},"Up")==1)
        local n=p.phone
        for _=1,20 do assert(p.try({"R1"},"Up")==1) end
        check("After the first time the phone stays in the pocket",n<=1 and p.phone==n)
        p.run(3,"Up")
        check("Without R1 the phone comes out as always",p.phone==n+1 and p.opens==21)
        p.run(2)
        -- Now the game stops passing the D-pad on by that name: the phone's own button has to do.
        p.way={R1={[1]=true},Up={[5]=true},[5]=true}
        p.run(3,"R1")
        p.run(45,"R1","Up")
        check("A press is never lost for it",p.opens==22)
        p.close() p.run(2)
        p.run(45,"R1") p.run(2,"R1","Up")
        check("Nor after holding R1 for a while",p.opens==23)
        a.cfg.pad_open=1
        p.close() p.run(2)
        p.blocks=0
        p.run(30,"R1") p.run(30,"R1","Up")
        check("Off keeps nothing from the game",p.blocks==0)
    end
    local _,p=start()
    p.way={[4]=true,[5]=true}
    p.first=false
    for _=1,5 do assert(p.try({"R1"},"Up")==1) end
    check("With a pad VISE sees, the phone never comes out",p.phone==0)
end

do -- when it must not open
    local a,p=start()
    a.M.capturing,a.M.capture_until=true,a.S.real+60
    p.run(5,"R1","Up")
    a.M.capturing=false
    check("Not while you pick a menu key",p.opens==0)
    p.run(2)
    a.M.in_kb=true
    p.run(5,"R1","Up")
    a.M.in_kb=false
    check("Not while you type a name",p.opens==0)
    p.run(2)
    a.M.open=true
    p.run(5,"R1","Up")
    check("In the menu the buttons belong to the menu",p.opens==0)
    p.close() p.run(3,"R1","Up")
    check("And not right after it closes",p.opens==0)
    p.run(1)
    check("The next press counts",p.try({"R1"},"Up")==1)
    a.M.page=nil
    p.run(5,"R1","Up")
    check("Without the menu kit nothing happens",p.opens==1)
end

do -- where the mod rests, nothing is kept from the game, but the menu opens
    local a,p=start()
    for _=1,2 do assert(p.try({"R1"},"Up")==1) end
    local refresh=a.C.refresh
    a.C.refresh=function() a.C.mode="story" end
    p.run(3)
    p.blocks=0
    local n=p.try({"R1"},"Up")
    p.way={R1={[1]=true},Up={[5]=true},[5]=true}
    n+=p.try({"R1"},"Up")
    a.C.refresh=refresh
    check("In a mission the menu opens and the game keeps every button",n==2 and p.blocks==0)
end

do -- the cost, and what the log says
    local _,p=start()
    p.run(300)
    check("Three questions to the game per update while R1 is up: "..p.reads/300,p.reads<=3*300)
    p.reads=0
    p.run(300,"R1")
    check("A few more while it is held: "..p.reads/300,p.reads<=6*300)
    local b,q=start({log_hits=true})
    table.clear(q.logs)
    q.try({"R1"},"Up")
    local text=table.concat(q.logs,"\n")
    check("The log says how the buttons came through",string.find(text,"controller: R1 + D-pad Up opens the menu (menu, menu)",1,true)~=nil)
    for _=1,20 do q.run(20,"R1") q.run(2) end
    text=table.concat(q.logs,"\n")
    local _,n=string.gsub(text,"controller: R1 held for 0%.%d s, no D%-pad Up came through","")
    check("With Log hits on it tells when the D-pad never came, a few times",n==8 and b.cfg.log_hits)
    check("One line about VISE's own pad read",select(2,string.gsub(table.concat(p.logs,"\n"),"VISE's own pad read","")) == 1)
    b.M.open=true
    local menu=b.Pd.menu
    for _=1,4 do q.run(1,"Up") menu(true) end
    menu(false)
    text=table.concat(q.logs,"\n")
    check("The report of what came through in the menu still works",string.find(text,"ticks held; the keyboard counts too): up/menu 4",1,true)~=nil)
end

do -- settings from before
    local a=start()
    local function file(rev,open)
        local parts,n={},0
        for k,v in a.DEFAULTS do
            if k~="pad_press" then
                n+=1
                table.insert(parts,k.."="..tostring(if k=="pad_open" then open else v))
            end
        end
        if rev then table.insert(parts,"_r="..rev) n+=1 end
        return {cfg_version=10,cfg=table.concat(parts,";")..";_n="..n}
    end
    local b=start(nil,file(nil,2))
    check("R1 + L1 + Up was the old standard: it becomes R1 + Up once",b.cfg.pad_open==3 and b.cfg.pad_press==1)
    b=start(nil,file(2,2))
    check("Also from the first 7.6.0 test build",b.cfg.pad_open==3)
    b=start(nil,file(3,2))
    check("Chosen again, R1 + L1 stays",b.cfg.pad_open==2)
    check("Off and R1 stay what they were",start(nil,file(nil,1)).cfg.pad_open==1 and start(nil,file(nil,3)).cfg.pad_open==3)
end

print(passed,"controller checks passed")
