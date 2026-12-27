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
    -- The game's list: the 23 nearest around someone, people in cars and animals too. Everybody has one, unless p.lone.
    p.others=0
    replies["PED::GET_PED_NEARBY_PEDS"]=function(k,buf,types)
        if k==player then p.asked+=1 else p.others+=1 end
        if p.dead_call then error("not now") end
        assert((k==player or who[k]~=nil) and types==-1 and buffer.readu32(buf,0)==0 and buffer.readu32(buf,4)==0,"asked with a clean buffer")
        p.of=k
        buffer.writeu32(buf,0,p.at%2^32)
        buffer.writeu32(buf,4,p.at//2^32)
    end
    vise.memory=if options and options.old then nil else {read=function(address,size)
        p.read+=1
        if address~=0x1F2_3456_7890 then return nil end
        local list=p.list
        if p.of~=player and (p.lone or list) then
            list={}
        elseif list==nil then
            list={}
            local me=who[p.of] or {x=0,y=0}
            local function far(w) return math.sqrt((w.x-me.x)^2+(w.y-me.y)^2) end
            for k,w in who do
                if k~=p.of and not w.gone and not w.hidden and far(w)<60 then table.insert(list,k) end
            end
            table.sort(list,function(a,b) local da,db=far(who[a]),far(who[b]) return if da==db then a<b else da<db end)
            for i=#list,24,-1 do list[i]=nil end
        end
        local b=buffer.create(size)
        buffer.writeu32(b,p.count,#list)
        buffer.writeu32(b,12,32)
        for i,k in list do buffer.writestring(b,24+i*16,k) end
        return b
    end}
    -- VISE's own list of everyone in the game: only in new versions of it
    p.pool,p.snaps=nil,0
    vise.version=function()return {version=options and options.vise or "0.9.10",abi_major=1,abi_minor=0}end
    vise.native.resolve=function(name)
        return if string.find(name,"_POOL_",1,true) and not (options and options.vise) then nil else "0x1"
    end
    local snap={}
    replies["VISE::_POOL_SNAPSHOT"]=function(kind)
        assert(kind==0 and options.vise,"only where it exists")
        p.snaps+=1
        table.clear(snap)
        if p.no_pool then return 0 end
        if not p.without_you then table.insert(snap,player) end
        for k,w in who do if not w.gone then table.insert(snap,k) end end
        table.sort(snap)
        return #snap
    end
    replies["VISE::_POOL_SNAPSHOT_AT"]=function(kind,i) assert(kind==0 and snap[i+1]~=nil) return snap[i+1] end
    local a=boot()
    a.cfg.enabled,a.cfg.tough_on,a.cfg.guard_on,a.cfg.kill_anyone=true,false,false,false
    a.cfg.game_down=0 -- the game's own disabled state has its own tests
    a.cfg.log_hits,a.cfg.nearby_on=true,true
    for k,v in options or {} do if k~="old" and k~="vise" then a.cfg[k]=v end end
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
    check("A crowd: five at a time, all 23 on the list within a second",first==5 and a.S.count>=23)
    check("A full list isn't everyone, so it goes on looking",a.Scan.nb_full==true and p.others>0)
    p.run(2)
    check("Through the people around you: all 60, two seconds later",a.S.count==60 and p.said("the people around you have lists too"))
    p.writes=0
    local asked=p.asked
    p.run(5)
    check("Then nothing is written any more, and your own list is asked twice a second",p.writes==0 and p.asked-asked<=11)
    for k=1,60 do p.who[id(k)].x+=70 end
    for k=61,120 do p.add(k,3+(k-60)*0.8) end
    p.run(4)
    local all=true
    for k=61,120 do all=all and a.S.tracked[id(k)]~=nil end
    check("You walk on: those you left make room for those around you",all and a.S.count==a.K.MAX_TRACKED)
    p.writes=0
    p.run(3)
    check("And nobody goes back and forth",p.writes==0)
    a,p=start()
    p.lone=true
    for k=1,60 do p.add(k,3+k*0.8) end
    p.run(10)
    check("Nobody else has a list: the 23 nearest, and it stops asking",a.S.count==23 and p.others==40
        and p.times("the people around you have no lists of their own here")==1)
    p.run(115)
    check("For two minutes",p.others>40 and p.others<=80)
    a,p=start()
    for k=1,40 do p.add(k,3+k*0.8,{car=k<=20}) end
    p.run(3)
    check("People in cars take places on the list, those behind them are found all the same",a.S.count==20)
    a,p=start()
    for k=1,92 do p.add(k,3+(k-60)*0.8) end
    p.run(1.5)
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
    -- people in cars: watched the moment they're out
    local a,p=start()
    p.weapon=PISTOL
    for k=1,6 do p.add(k,k*6,{car=true}) end
    p.add(7,12)
    p.run(5)
    check("People in cars aren't watched",a.S.count==1)
    p.who[id(4)].car=false
    p.run(0.12)
    check("But the moment they get out",a.S.tracked[id(4)]~=nil and p.who[id(4)].hp==100200)
    p.who[id(5)].gone=true
    p.run(5)
    check("Someone who's gone: no matter",a.S.count==2)
    a,p=start()
    for k=1,30 do p.add(k,k*2,{car=k%2==0}) end
    p.run(4)
    local before=p.exists
    p.run(4)
    check("Half of them in cars: the others are watched, without much asking around",a.S.count==15 and p.exists-before<1500)
end
do
    -- VISE 1.1 and newer: a list of everyone in the game
    local a,p=start({vise="1.1.0"})
    for k=1,70 do p.add(k,4+k) end
    for k=71,300 do p.add(k,150+k) end
    p.run(1.2)
    check("A new VISE knows everyone in the game: whoever is near is watched within a second",a.S.count==70 and a.Scan.finder_text()=="everyone"
        and p.said("VISE lists everyone in the game (300 right now)"))
    check("The game's list isn't needed then",p.asked==0 and p.others==0 and a.Scan.nb_full==false)
    p.writes=0
    local snaps=p.snaps
    p.run(5)
    check("Asked twice a second, and nothing is written",p.snaps-snaps<=11 and p.writes==0)
    p.who[id(200)].x=60
    p.run(6)
    check("Someone far off comes near",a.S.tracked[id(200)]~=nil)
    for k=301,340 do p.add(k,3+(k-300)*0.1) end
    p.run(3)
    local all=true
    for k=301,340 do all=all and a.S.tracked[id(k)]~=nil end
    check("More people than places: the nearest have them",all and a.S.count==a.K.MAX_TRACKED and a.S.tracked[id(70)]==nil and a.S.tracked[id(5)]~=nil)
    p.writes=0
    p.run(3)
    check("And they keep them",p.writes==0)
    a,p=start({vise="1.1.0",old=true})
    p.add(1,20)
    p.run(1)
    check("It needs nothing else",a.S.count==1 and a.Scan.finder_text()=="everyone")
    a,p=start({vise="1.0.1"})
    p.add(1,20)
    p.run(1)
    check("1.0 could do it too, but slowly: the game's list",p.snaps==0 and a.S.count==1 and a.Scan.finder_text()=="game list")
    a,p=start({vise="2.0"})
    p.add(1,20)
    p.run(1)
    check("Later ones as well",a.Scan.finder_text()=="everyone")
    a,p=start({vise="1.1.0"})
    p.without_you=true
    p.add(1,20)
    p.run(3)
    check("A list without you on it isn't used: the game's own list",a.S.count==1 and a.Scan.finder_text()=="game list" and p.snaps==3
        and p.times("VISE's list of everyone can't be used (1 people, you aren't one of them)")==1)
    p.without_you=false
    p.run(61)
    check("A minute later it gets another chance",a.Scan.finder_text()=="everyone" and a.S.count==1)
    a,p=start({vise="1.1.0"})
    p.no_pool=true
    p.add(1,20)
    p.run(1)
    check("Nor an empty one",a.S.count==1 and a.Scan.finder_text()=="game list")
    vise.version=nil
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
    p.run(0.2)
    local t=a.S.tracked[id(1)]
    check("Somebody else sets someone's health: watched on with that",a.S.count==1 and t~=nil and t.base_max==300 and t.last_hp==300
        and w.hp==300 and w.mx==300 and not a.T.holds[id(1)])
    check("The log has the numbers",p.said("someone's health isn't what the mod left: 300 of 300, it was 100200 of 100200 (hidden 100000, watch)")
        and p.said("Watched from there"))
    p.run(2.5)
    check("Two seconds later the hidden health is back on",a.S.tracked[id(1)]==t and w.mx==100300 and w.hp==100300 and t.buffer==100000)
    w.mx,w.hp=250,250
    p.run(5)
    t=a.S.tracked[id(1)]
    check("A second time: watched on, but without hidden health from now on",t~=nil and w.mx==250 and w.hp==250 and t.buffer==0)
    p.writes=0
    for i=1,20 do
        w.mx,w.hp=220+10*i,180-i
        p.run(0.5)
    end
    check("Then a new maximum is just that, however often",a.S.tracked[id(1)]==t and t.base_max==420 and t.last_hp==160 and t.wounds==0 and p.writes==0)
    a,p=start()
    for k=1,20 do p.add(k,k*2) end
    p.run(1)
    for k=1,20 do p.who[id(k)].mx+=50 p.who[id(k)].hp+=50 end
    p.writes=0
    p.run(1)
    local same,own=0,0
    for k=1,20 do
        local x=a.S.tracked[id(k)]
        if x and x.base_max==250 and x.buffer==100000 and a.T.real(x)==250 and x.wounds==0 then same+=1 end
    end
    for k=1,20 do a.T.forget(a.S.tracked[id(k)],true,"idle") if p.who[id(k)].hp==250 and p.who[id(k)].mx==250 then own+=1 end end
    check("The game gives 20 people 50 more health, as it does: watched on, and let go with exactly that",same==20 and own==20
        and p.said("someone has a new maximum: 100250 of 100250, it was 100200 of 100200 (hidden 100000, watch). Taken over"))
    a,p=start()
    p.weapon=PISTOL
    p.add(1,0,{y=10})
    p.run(0.5)
    a.T.hold(id(1),true)
    a.T.forget(a.S.tracked[id(1)],true,"idle")
    p.run(0.2)
    check("Someone left alone for a moment",a.S.tracked[id(1)]==nil and a.T.holds[id(1)]~=nil)
    p.shoot(id(1),0,10)
    p.run(0.3)
    p.who[id(1)].hp-=30
    p.fire=true
    p.run(0.04)
    p.fire=false
    p.run(0.2)
    check("Aim at them and they're watched at once",a.S.tracked[id(1)]~=nil and not a.T.holds[id(1)] and p.said("hit (watch): gun"))
    a,p=start()
    p.weapon=PISTOL
    p.add(1,0,{y=10})
    p.run(0.5)
    local fights=0
    w=p.who[id(1)]
    p.ray={0,10,1.6,id(1)}
    for i=1,100 do -- another mod that sets their health ten times a second, while you aim at them
        w.mx,w.hp=250,150+i
        p.writes=0
        p.run(0.1)
        if p.writes>0 then fights+=1 end
    end
    check("Another mod that never stops setting it wins after "..fights.." tries, and they're still watched",fights<=3
        and a.S.tracked[id(1)]~=nil and w.mx==250 and a.S.tracked[id(1)].buffer==0)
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
