-- Finding people: the game's own list, who is in your sights, and what the log says about your shots.
-- The game's search for the closest person finds nobody here, like it mostly does in the real game.
local function boot()
-- INSERT SCRIPT
    return {S=S,T=T,M=M,U=U,N=N,Scan=Scan,cfg=cfg,P=P,F=F,C=C,Rl=Rl,K=K}
end

local passed=0
local function check(message,ok)
    assert(ok,message)
    passed+=1
    print("PASS",message)
end
local player,MATE,PISTOL=string.rep("p",16),string.rep("m",16),0x63701876
local function id(i) return string.format("%016d",i) end
local function start(options)
    data, callbacks, calls, replies = {}, {}, {}, {}
    local p={who={},writes=0,logs={},asked=0,exists=0,at=0x1F2_3456_7890,count=8,weapon=0,read=0}
    local who=p.who
    vise.native.available=function()return true end
    vise.log=function(s)
        assert(not string.find(s,"update failed",1,true),s)
        table.insert(p.logs,s)
    end
    vise.input.is_down,vise.input.just_pressed=no,no
    local function of(k,name) local w=who[k] return w and w[name] end
    replies["PLAYER::PLAYER_PED_ID"]=function()return player end
    replies["ENTITY::DOES_ENTITY_EXIST"]=function(k)
        p.exists+=1
        assert(#k==16)
        return k==player or (who[k]~=nil and not who[k].gone)
    end
    replies["PED::IS_PED_HUMAN"]=function(k)return k==player or (who[k]~=nil and not who[k].animal) end
    replies["PED::IS_PED_A_PLAYER"]=function(k)return k==player end
    replies["PED::IS_PED_DEAD_OR_DYING"]=function(k)return of(k,"dead")==true end
    replies["PED::IS_PED_IN_ANY_VEHICLE"]=function(k)return if k==player then p.driving==true else of(k,"car")==true end
    replies["ENTITY::GET_ENTITY_SPEED"]=function()return p.speed or 0 end
    replies["ENTITY::GET_ENTITY_COORDS"]=function(k)local w=who[k] return if w then w.x else 0,if w then w.y else 0,1 end
    replies["ENTITY::GET_ENTITY_HEALTH"]=function(k)return if who[k] then who[k].hp else 200 end
    replies["ENTITY::GET_ENTITY_MAX_HEALTH"]=function(k)return if who[k] then who[k].mx else 200 end
    replies["ENTITY::SET_ENTITY_HEALTH"]=function(k,n)
        p.writes+=1
        local w=who[k]
        if w.odd then w.hp=77 else w.hp=math.min(n,w.mx) end -- the game never gives more than their maximum
    end
    local function setMax(k,n)
        p.writes+=1
        local w=who[k]
        if w.scales then w.hp=math.floor(w.hp*n/w.mx) end
        w.mx=n
        w.hp=math.min(w.hp,n)
    end
    replies["ENTITY::SET_ENTITY_MAX_HEALTH"],replies["PED::SET_PED_MAX_HEALTH"]=setMax,setMax
    replies["ENTITY::GET_ENTITY_HEIGHT_ABOVE_GROUND"]=function()return 1 end
    replies["ENTITY::IS_ENTITY_A_PED"]=function(k)return who[k]~=nil and not who[k].thing end
    replies["PED::_GET_PED_TOTAL_ARMOUR"]=function(k)return of(k,"armour") or 0 end
    replies["PED::GET_CLOSEST_PED"]=function()return false end
    replies["WEAPON::GET_SELECTED_PED_WEAPON"]=function()return p.weapon end
    replies["PED::IS_PED_SHOOTING"]=function(k)return k==player and p.fire==true end
    replies["CAMERA::GET_GAMEPLAY_CAM_COORD"]=function()return 0,0,1.6 end
    replies["CAMERA::GET_GAMEPLAY_CAM_ROT"]=function()return 0,0,0 end
    replies["SHAPETEST::START_EXPENSIVE_SYNCHRONOUS_SHAPE_TEST_LOS_PROBE"]=function()return if p.ray then 1 else 0 end
    replies["SHAPETEST::GET_SHAPE_TEST_RESULT"]=function(_,hit,pos,normal,ent)
        assert(buffer.readstring(ent,0,16)==string.rep("\0",16),"asked with a clean buffer")
        buffer.writeu8(hit,0,1)
        for i=1,3 do buffer.writef32(pos,(i-1)*8,p.ray[i]) end
        buffer.writef32(normal,8,-1)
        if p.ray[4] then buffer.writestring(ent,0,p.ray[4]) end
        return 2
    end
    replies["PED::GET_PED_NEARBY_PEDS"]=function(k,buf,types)
        p.asked+=1
        if p.dead_call then error("not now") end
        assert(k==player and types==-1 and buffer.readu32(buf,0)==0 and buffer.readu32(buf,4)==0,"asked with a clean buffer")
        buffer.writeu32(buf,0,p.at%2^32)
        buffer.writeu32(buf,4,p.at//2^32)
    end
    vise.memory=if options and options.old then nil else {read=function(address,size)
        p.read+=1
        if address~=0x1F2_3456_7890 then return nil end
        local list=p.list
        if list==nil then
            list={}
            for k,w in who do
                if not w.gone and not w.hidden and math.sqrt(w.x^2+w.y^2)<60 and #list<32 then table.insert(list,k) end
            end
            table.sort(list)
        end
        local b=buffer.create(size)
        buffer.writeu32(b,p.count,#list)
        buffer.writeu32(b,12,32)
        for i,k in list do buffer.writestring(b,24+i*16,k) end
        return b
    end}
    local a=boot()
    a.cfg.enabled,a.cfg.tough_on,a.cfg.guard_on,a.cfg.kill_anyone=true,false,false,false
    a.cfg.log_hits,a.cfg.nearby_on=true,true
    for k,v in options or {} do if k~="old" then a.cfg[k]=v end end
    a.F.wall_ok=true
    function p.add(k,x,more)
        local w={x=x,y=0,hp=200,mx=200}
        for n,v in more or {} do w[n]=v end
        who[id(k)]=w
        return id(k)
    end
    function p.run(s) for _=1,math.max(1,math.floor(s*25+0.5)) do callbacks.tick(0.04) end end
    function p.said(text) return string.find(table.concat(p.logs,"\n"),text,1,true)~=nil end
    function p.times(text) return select(2,string.gsub(table.concat(p.logs,"\n"),string.gsub(text,"%p","%%%0"),"")) end
    function p.shoot(ent,x,y,z) -- one shot at what the ray ends on
        p.ray={x,y,z or 1.6,ent}
        p.run(0.08)
        p.fire=true
        callbacks.tick(0.04)
        p.fire=false
    end
    return a,p
end

do
    local a,p=start()
    for k=1,3 do p.add(k,k*8) end
    p.run(0.2)
    check("Nobody watched yet: one look at the game's list is enough",a.S.count==3 and p.who[id(1)].hp==100200)
    check("The log says when",p.said("the game's list of people nearby works (3 people, 0 s after the start)"))
    check("The menu too",a.Scan.finder_text()=="game list")
    p.add(4,40)
    p.run(0.6)
    check("Someone new is watched half a second later",a.S.tracked[id(4)]~=nil)
    a,p=start()
    p.run(3)
    check("Nobody around: it keeps looking, and the old finder too",a.S.count==0 and p.asked>=5 and not a.Scan.nb_ok and a.Scan.nb_tries==0)
    p.add(1,20)
    p.run(0.6)
    check("Until someone is there",a.S.tracked[id(1)]~=nil)
end
do
    local a,p=start()
    p.list={}
    for k=1,6 do table.insert(p.list,id(500+k)) end -- not a list of people: nobody of that name exists
    p.run(1)
    local touched=calls["PED::IS_PED_HUMAN"]~=nil or p.writes>0
    check("A list that makes no sense touches nobody",a.S.count==0 and not a.Scan.nb_ok and not touched)
    p.run(40)
    check("It's asked less often then, but never given up",a.Scan.nb_tries>=11 and p.asked<=a.Scan.nb_tries+2 and a.Scan.nb_next<=a.S.real+5)
    check("The log says once what it looks like",p.times("can't be read yet")==1 and p.times("nearby list: ")==1)
    check("Next to a handle it should hold",p.said("someone watched: "..string.rep("70",16)))
    p.list=nil
    p.add(1,10)
    p.run(6)
    check("As soon as it makes sense it's used",a.Scan.nb_ok and a.S.tracked[id(1)]~=nil)
    a,p=start()
    p.add(1,10,{x=900})
    p.list={id(1)}
    p.run(3)
    check("Nobody on it is anywhere near: that's no list of people nearby",not a.Scan.nb_ok and a.S.count==0)
    a,p=start()
    p.add(1,10,{animal=true})
    p.run(3)
    check("Only a dog: not yet",not a.Scan.nb_ok)
    p.add(2,12)
    p.run(3.2)
    check("A dog and someone with it: yes",a.Scan.nb_ok and a.S.count==1)
    a,p=start()
    for k=1,5 do p.add(k,k*5) end
    p.who[id(3)].gone=true
    p.list={id(1),id(2),id(3),id(4),id(5)}
    p.run(0.3)
    check("Someone who has just gone doesn't matter",a.Scan.nb_ok and a.S.count==4)
    a,p=start()
    p.count=16
    p.add(1,10)
    p.run(0.3)
    check("The count is found where VISE's own menu reads it, too",a.S.count==1)
    a,p=start()
    p.at=0
    p.add(1,10)
    p.run(2)
    check("No address: nothing is read",p.read==0 and a.S.count==0)
end
do
    local a,p=start()
    for k=1,60 do p.add(k,3+k*0.8) end
    callbacks.tick(0.04)
    local first=a.S.count
    p.run(1)
    check("A crowd: five at a time, all 32 on the list within a second",first==5 and a.S.count==32)
    check("A full list isn't everyone, so the old finder looks too",a.Scan.nb_full~=false)
    for k=1,60 do p.who[id(k)].x+=90 end -- (from 150 m on they are let go anyway)
    for k=61,92 do p.add(k,3+(k-60)*0.8) end
    p.run(1.5)
    local all=true
    for k=61,92 do all=all and a.S.tracked[id(k)]~=nil end
    check("You walk on: those you left make room for those around you",all and a.S.count<=40)
    p.writes=0
    p.run(3)
    check("And nobody goes back and forth",p.writes==0)
    for k=1,60 do p.who[id(k)].gone=true end
    for k=93,99 do p.add(k,10) end
    a.S.tracked[id(61)].wounds=1
    p.list={}
    for k=62,93 do table.insert(p.list,id(k)) end
    p.run(1.5)
    check("Someone hurt keeps their place",a.S.tracked[id(61)]~=nil and a.S.tracked[id(93)]~=nil)
    a,p=start()
    p.add(1,20)
    p.run(40)
    local t=a.S.tracked[id(1)]
    check("Around for 40 seconds: watched all the time",t~=nil and p.who[id(1)].hp==100200)
    p.who[id(1)].hidden=true
    p.run(27)
    check("Not around any more: let go, with their own health",a.S.tracked[id(1)]==nil and p.who[id(1)].hp==200 and p.who[id(1)].mx==200)
end
do
    local a,p=start()
    p.add(1,15)
    p.driving,p.speed=true,12
    p.run(0.6)
    check("In a car the people around you are watched too",a.S.in_vehicle and a.S.tracked[id(1)]~=nil)
    a,p=start({car_scan=false})
    p.add(1,15)
    p.driving,p.speed=true,12
    p.run(1)
    check("Not with Watch people ahead off",a.S.count==0)
    p.weapon=PISTOL
    p.run(1)
    check("Unless there's a gun in your hand",a.S.weapon_cls=="gun" and a.S.count==1)
    a,p=start({nearby_on=false})
    p.add(1,15)
    p.run(1)
    check("Find everyone off: nobody",a.S.count==0 and p.asked==0 and a.Scan.finder_text()=="off")
end
do
    local a,p=start()
    p.add(1,15)
    p.dead_call=true
    p.run(3)
    check("The game doesn't answer: asked again every second",p.asked>=3 and p.asked<=4 and not a.Scan.nb_off)
    p.run(3)
    check("Five times: the old finder, and the log says so once",a.Scan.nb_off and a.Scan.finder_text()=="old finder"
        and p.times("can't be used right now")==1)
    p.dead_call=false
    p.run(31)
    check("Half a minute later it gets another chance",a.Scan.finder_text()=="game list" and a.S.count==1)
    a,p=start({old=true})
    p.add(1,15)
    p.run(2)
    check("A VISE that can't read it: the old finder, without errors",p.asked==0 and a.Scan.finder_text()=="old finder")
end
do
    local a,p=start()
    p.weapon=PISTOL
    p.add(1,120,{x=0,y=120}) -- far beyond the list
    p.run(1)
    check("Far off nobody is watched",a.S.count==0)
    p.ray={0,120,1.6,id(1)}
    p.run(0.2)
    check("In your sights they are: the ray says who it is",a.S.tracked[id(1)]~=nil and a.Scan.far_h==id(1) and p.said("the game says who is in your sights"))
    a,p=start()
    p.weapon=PISTOL
    p.add(1,0,{y=120,thing=true})
    p.ray={0,120,1.6,id(1)}
    p.run(0.5)
    check("A car in your sights isn't someone",a.S.count==0)
    p.ray={0,120,1.6,player}
    p.run(0.2)
    p.ray={0,120,1.6,id(77)}
    p.run(0.2)
    p.ray={0,120,1.6}
    p.run(0.2)
    check("Nor are you, nothing at all, or a wall",a.S.count==0)
    p.add(2,0,{y=126})
    p.ray={0,120,1.6,id(2)}
    p.run(0.2)
    check("Nor someone who isn't where the ray ended",a.S.count==0)
end
do
    local a,p=start()
    p.weapon=PISTOL
    p.add(1,0,{y=10})
    p.add(2,0,{y=20,car=true})
    p.add(3,0,{y=15,armour=60})
    p.run(1)
    check("Someone in a car isn't watched",a.S.count==2)
    p.shoot(id(2),0,20)
    check("The log says so when you shoot at them",p.said("you shot at someone the mod doesn't watch: in a car"))
    p.shoot(id(1),0,10)
    p.who[id(1)].hp-=30
    p.run(0.6)
    check("A shot that lands says nothing more",p.said("hit (watch): gun") and not p.said("took nothing"))
    p.shoot(id(3),0,15)
    p.run(0.6)
    check("One that doesn't: who, how far off and what they wear",p.said("your shot at someone (watch, 15 m) took nothing: health 200 of 200, armour 60"))
    p.run(20)
    check("Now and then: who is watched, who isn't and why, and what your shots did",
        p.said("people: 3 near you (game list), 2 watched, not watched: 1 in a car; gun, your last shots: 3, 3 of them at someone, 1 hits, 0 blows"))
    local n=#p.logs
    a.cfg.log_hits=false
    p.shoot(id(2),0,20)
    p.run(60)
    check("Log hits off: none of that",#p.logs==n)
end
do
    -- the game (or another mod) changes somebody's health
    local a,p=start()
    p.add(1,10)
    p.run(0.3)
    local w=p.who[id(1)]
    w.mx,w.hp=300,300
    p.run(1)
    check("Someone's maximum changed: left alone for a moment",a.S.count==0 and a.T.holds[id(1)]~=nil and w.hp==300 and w.mx==300)
    check("The log has the numbers",p.said("someone's health isn't what the mod left: 300 of 300, it was 100200 of 100200 (hidden 100000, watch)"))
    p.run(5)
    check("Then watched again",a.S.tracked[id(1)]~=nil and w.mx==100300)
    w.mx,w.hp=250,250
    p.run(9)
    check("A second time: after a bit longer, and without hidden health",a.S.tracked[id(1)]~=nil and w.mx==250 and w.hp==250)
    p.writes=0
    w.mx,w.hp=220,180
    p.run(1)
    local t=a.S.tracked[id(1)]
    check("From then on a new maximum is just that",t~=nil and t.base_max==220 and t.last_hp==180 and t.wounds==0 and p.writes==0)
    a,p=start()
    p.add(1,10,{hp=250})
    p.run(0.3)
    t=a.S.tracked[id(1)]
    check("More health than their maximum: watched all the same",t~=nil and t.buffer==100000 and p.who[id(1)].hp==100200)
    a.T.forget(t,true,"idle")
    check("And let go with a health that fits",p.who[id(1)].hp==200 and p.who[id(1)].mx==200)
    a,p=start()
    p.add(1,10,{hp=150,scales=true})
    p.run(0.3)
    t=a.S.tracked[id(1)]
    check("Health that grows with the maximum: they still have what they had",t~=nil and a.T.real(t)==150 and p.who[id(1)].hp==100150)
    a,p=start()
    p.add(1,10,{odd=true})
    p.run(6)
    check("Hidden health that doesn't take comes off again, or nobody could kill them",p.who[id(1)].mx==200 and p.who[id(1)].hp<=200)
    a,p=start()
    p.add(1,10,{hp=100130,mx=100200})
    a.T.hold(id(1),true)
    p.run(5)
    check("Left with hidden health and on hold: that comes off too",a.S.tracked[id(1)]~=nil and a.T.real(a.S.tracked[id(1)])==130)
end
print(passed,"checks on finding people passed")
