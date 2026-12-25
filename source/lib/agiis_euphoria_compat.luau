-- Agii's Euphoria by Agnar. Combat tracking never owns the visual observers.
local Compat = {version = "7.6.0"}
local EVENT = "agiis_euphoria.compat.v1"
local DETECTOR = "agiis_euphoria.detector.v1"

-- Defaults for a missing helper or unreadable file. Ring centres verified
-- against Fight Club VI 0.3.13-beta. The approach covers the hosts and crowd.
local defaults = {
	{name="The Cage", x=-1169.4, y=1236.3, z=4.185, radius=40},
	{name="B.A.M. Backyard", x=-2821.175, y=-3345.9, z=4.38, radius=40},
	{name="Under the Causeway", x=305.6, y=-1510.1, z=0.4, radius=40},
}
local pending = {name="Checking mods"}
local mission = {name="Mission", story=true}
local cutscene = {name="Cutscene", story=true}
local unreadable = {name="Waiting for position"}
local function number(n, bound)
	return type(n) == "number" and math.abs(n) <= bound
end

local function area(x, y, z, radius)
	return number(x, 100000) and number(y, 100000) and number(z, 10000)
		and number(radius, 300) and radius >= 2
end

local function inside(zone, x, y, z, extra)
	local dx, dy = x - zone.x, y - zone.y
	return dx*dx + dy*dy <= (zone.radius + extra)^2
		and (zone.noHeight or math.abs(z - zone.z) <= 15 + extra * 0.5)
end

local function clean(name)
	if not name then return "" end
	return string.sub(string.match(name, "^%s*(.-)%s*$") or "", 1, 48)
end

local function ringCentre(parts)
	local x,y,z=0,0,0
	for i=3,6 do
		local p=string.split(parts[i],",")
		local a,b,c=tonumber(p[1]),tonumber(p[2]),tonumber(p[3])
		if #p~=3 or not area(a,b,c,2) then return nil end
		x+=a/4
		y+=b/4
		z+=c/4
	end
	return {x=x,y=y,z=z}
end

local function venues(rows)
	-- A venue row is the marker. If four corners exist, the fight actually
	-- takes place at their mean. Fight Club accepts zero as unspecified Z.
	local result, byName, corners = {}, {}, {}
	for _,row in string.split(rows,"\n") do
		local fields=string.split(row,"|")
		if fields[1]=="@ring" and #fields==6 then
			local ctr=ringCentre(fields)
			if ctr then corners[clean(fields[2])]=ctr end
		elseif #fields==5 then
			local name=clean(fields[1])
			local x,y,z,r=tonumber(fields[2]),tonumber(fields[3]),tonumber(fields[4]),tonumber(fields[5])
			if #result<64 and name~="" and not byName[name] and area(x,y,z,r) then
				local v={name=name,x=x,y=y,z=z,radius=math.max(40,r+10),noHeight=z==0}
				byName[name]=v
				table.insert(result,v)
			end
		end
	end
	for name,centre in corners do
		local v=byName[name]
		if v then
			v.x,v.y,v.z=centre.x,centre.y,centre.z
			v.noHeight=centre.z==0
		end
	end
	if #result==0 then return defaults end
	return result
end

local function tag(s)
	return type(s)=="string" and #s>0 and #s<=40 and string.match(s,"^[%w_.-]+$") ~= nil
end

local function decodeHandle(hex)
	if type(hex)~="string" or #hex~=32 or not string.match(hex,"^%x+$") then return nil end
	return (string.gsub(hex,"%x%x",function(pair) return string.char(assert(tonumber(pair,16))) end))
end

-- The settings as files. The plugin keeps them in mods/AgiisEuphoria: settings.json is always a copy of
-- the settings as they are now, and every save in the menu has its own file in Saves. A file someone puts
-- in there becomes a save. VISE's storage stays the real thing: without the plugin only the files are missing.
local ASK = "agiis_euphoria.files.v1"
local ANSWER = "agiis_euphoria.files.answer.v1"
local FOLDER = "mods/AgiisEuphoria"

local function settingsFiles(ctx)
	local S,Sv,Store,M,K=ctx.S,ctx.Sv,ctx.Store,ctx.M,ctx.K
	local note,log=ctx.note,ctx.log
	local Files={}
	local requests,answers={},{}
	local ready,failed,changed,looking,byHand=false,false,false,false,false
	local fresh,nextCopy,from=ctx.fresh==true,0,nil
	local added,unread,spared,full={},{},{},nil

	-- VISE takes at most 4 KB in one text of an event.
	local function pieces(text)
		local list={}
		for i=1,#text,4000 do table.insert(list,string.sub(text,i,i+3999)) end
		return list
	end

	local function joined(p)
		if type(p.cfg)~="table" then return "" end
		for _,piece in p.cfg do if type(piece)~="string" then return "" end end
		return table.concat(p.cfg)
	end

	local function ask(op,name,text)
		if #requests<64 then
			table.insert(requests,{op=op,name=name,version=Compat.version,id=from,cfg=if text then pieces(text) else nil})
		end
	end

	local function look()
		if looking then return end -- the numbers of its files only hold until the next look
		looking,full=true,nil
		table.clear(added)
		table.clear(unread)
		table.clear(spared)
		ask("look")
	end

	local function same(a,b)
		for _,k in ctx.keys do if not ctx.same(a[k],b[k]) then return false end end
		return true
	end

	-- One file of the Saves folder. A name we don't have is a new save. A name we do have with other
	-- settings in it (a friend's, or changed by hand) comes in next to ours, so nothing gets lost.
	local function take(p)
		local name=Sv.clean(if type(p.name)=="string" then p.name else "")
		if name=="" then name="Imported" end
		local values,_,rev=Store.decode(joined(p),true)
		if not values then
			table.insert(unread,name)
			return
		end
		local i=Sv.index(name)
		if i then
			local ok,mine=Store.read("save:"..Sv.names[i])
			mine=if ok then Store.decode(mine,true) else nil
			if mine and same(mine,values) then return end
			local base,n=string.sub(string.match(name,"^(.-) %d+$") or name,1,17),2
			while Sv.index(base.." "..n) do n+=1 end
			name=base.." "..n
		end
		local parts={}
		for _,k in ctx.keys do
			if values[k]~=nil then table.insert(parts,k.."="..tostring(values[k])) end
		end
		table.insert(parts,"_r="..rev)
		from=p.id
		if Sv.change(name,table.concat(parts,";")) then
			table.insert(added,name)
		else
			full=name
			if i then spared[Sv.names[i]]=true end -- no room for it: leave the file as it is
		end
		from=nil
	end

	local function looked()
		for _,name in Sv.names do
			local ok,text=Store.read("save:"..name)
			if ok and type(text)=="string" and not spared[name] then ask("save",name,text) end
		end
		local msg
		if #added>0 then
			M.rows_changed()
			msg=if #added==1 then "New save from a file: "..added[1] else #added.." new saves from files"
		elseif full then msg="No room for "..full..": delete a save, then look again"
		elseif byHand and #unread>0 then msg="Can't read "..unread[1]..": no settings of this mod in it"
		elseif byHand then msg="No new files in "..FOLDER.."/Saves" end
		if msg then note(msg) end
		log(string.format("files: %d saves in %s/Saves, %d new, %d unreadable%s",#Sv.names,FOLDER,#added,#unread,
			if #unread>0 then " ("..table.concat(unread,", ")..")" else ""))
		looking,byHand=false,false
	end

	-- Fight Club's detector says every two seconds that the plugin is there.
	function Files.hello()
		if ready then return end
		ready=true
		-- No settings at all (VISE's folder was deleted): the copy brings them back.
		if fresh then ask("restore") else changed=true end
		look()
	end

	function Files.changed()
		changed=true
	end

	-- A save was written, or deleted if there's no text.
	function Files.save(name,text)
		if not text then ask("delete",name) elseif ready then ask("save",name,text) end
	end

	function Files.look()
		if not ready then
			note("Files need plugins/AgiisCompatibility.asi from the same ZIP")
		else
			byHand=true
			look()
		end
	end

	function Files.info()
		if not ready then return if S.real<8 then "Starting" else "Plugin missing" end
		return if failed then "Can't write files" else FOLDER
	end

	-- One answer or one request a tick.
	function Files.tick()
		if not ready then return end
		local p=table.remove(answers,1)
		if p then
			if p.op=="file" then take(p)
			elseif p.op=="looked" then looked()
			elseif p.op=="settings" and fresh then
				fresh,changed=false,true
				local text=joined(p)
				if text~="" and ctx.unpack(text,true)>0 then M.after_load("Your settings are back, from "..FOLDER) end
			elseif p.op=="wrote" then
				failed=p.ok~=true
				if failed then ctx.log_once("files","files: can't write in "..FOLDER..", settings and saves are only in VISE's storage") end
			end
			return
		end
		if changed and not fresh and #requests==0 and S.real>=nextCopy then
			changed,nextCopy=false,S.real+2
			ask("settings",nil,ctx.pack())
		end
		local request=table.remove(requests,1)
		if request then pcall(ctx.events.emit,ASK,request) end
	end

	if ctx.events and type(ctx.events.on)=="function" then
		pcall(ctx.events.on,ANSWER,function(p)
			if type(p)=="table" and #answers<128 then table.insert(answers,p) end
		end)
	end
	return Files
end

-- The controller (Main > Pad: hold and Pad: press). Hold a button, press a direction on the D-pad: the menu opens,
-- B closes it. The game knows each button by three names (its menus, its scripts, its front end), and which of them
-- it passes on changes: on foot, in a car, with the weapon wheel out. VISE's own pad read sees a button whatever the
-- game does with it, but not every pad. So all of them count, and what the button does in the game (play) as well.
local BUTTONS={
	R1={pad="RB",0x110AD1D2,0x91E9231C,0x17BEC168},
	L1={pad="LB",0xCBD5B26E,0xE624C062,0xE885EF16},
	R2={pad="RT",0x8CC9CD42,0x26E9CD17,0x6FED71BC,play={0x07CE1E61,0x5B9FD4E2}}, -- shoot, accelerate
	L2={pad="LT",0x26E9DC00,0x2B314A1E,0x51104035,play={0xF84FA74F,0x6E1F639B}}, -- aim, brake
}
-- stick: the left stick pushed that way (on foot, in a car, in a menu). The game's menus may take it for the D-pad.
local PRESS={
	{name="D-pad Up",pad="DPAD_UP",0x911CB09E,0x0DC15ADD,0x6319DB71,
		play={0x4CF871D0},stick={0x8FD015D8,0xDEBD7EF6,0x9CA97399}}, -- the phone
	{name="D-pad Down",pad="DPAD_DOWN",0x4403F97F,0xB1DA5574,0x05CA7C52,
		play={0x972F8D1E,0x0F39B3D4},stick={0xD27782E3,0x16D73E1D,0x63898D36}}, -- character wheel, map
	{name="D-pad Left",pad="DPAD_LEFT",0xAD7FCC5B,0x1AF81D9E,0xA65EBAB4,
		play={},stick={0x7065027D,0x9DF54706,0x06C089D4}},
	{name="D-pad Right",pad="DPAD_RIGHT",0x65F9EC5B,0x82A9B758,0xDEB34313,
		play={0xF1301666},stick={0xB4E465B4,0x97A8FD98,0x5BDBE841}}, -- headlights
}
local HOLD={false,{"R1","L1"},{"R1"},{"L1"},{"L2"},{"R2"},{"L2","R2"}} -- pad_open
local WAY={"menu","pad","front","VISE","game"}
local QUIET_S=1.2

local function controller(ctx)
	local Pd,M,S,cfg=ctx.Pd,ctx.M,ctx.S,ctx.cfg
	local call,log,input=ctx.call,ctx.log,ctx.input
	local told,down,since,missed,misses=false,false,nil,false,0
	local known={}
	for i=1,#PRESS do known[i]={[4]=true} end

	Pd.MORE={
		pad_open="New in v7.6: hold R1 and press D-pad Up to open this menu, or pick your own buttons. On an Xbox pad R1 is RB, L1 is LB, R2 is RT and L2 is LT. The button you hold still does what it does in the game: R1 takes cover, L2 aims and R2 shoots. If another mod opens its menu with the same buttons, pick others here or use the key.",
		pad_press="In the game D-pad Up takes out your phone. The first time it can come out together with this menu; after that the mod keeps it away while you hold the button above. Down opens the character wheel, and Right switches the headlights in a car.",
	}

	local function on(hash)
		local ok,held=call("PAD::IS_CONTROL_PRESSED","i32,u32->b",0,hash)
		return ok and held==true
	end
	local function any(list)
		for _,hash in list or {} do
			if on(hash) then return true end
		end
		return false
	end
	local function pad(name)
		local read=input.pad_is_down
		if not read then return false end
		local ok,held=pcall(read,name)
		return ok and held==true
	end
	-- How a button comes through, as in WAY: 1 to 3 the game's names for it, 4 VISE's own pad read.
	local function look(b)
		if pad(b.pad) then return 4 end
		for i=1,3 do
			if on(b[i]) then return i end
		end
		return nil
	end

	local function buttons()
		return HOLD[cfg.pad_open],PRESS[cfg.pad_press] or PRESS[1]
	end
	function Pd.text()
		local hold,press=buttons()
		return if hold then " or "..table.concat(hold," + ").." + "..press.name else ""
	end

	-- Once a session, into vise.log: what VISE's own pad read sees of the controller.
	local function tell()
		local function ask(f)
			if not f then return "-" end
			local ok,v=pcall(f)
			return if ok then tostring(v) else "-"
		end
		log("VISE's own pad read: backend "..ask(input.pad_backend)..", connected "..ask(input.pad_connected)
			..", type "..ask(input.pad_type)..", name "..ask(input.pad_name))
	end

	local function released(hold,press)
		-- With Log hits on: the button was held, but the D-pad never came. Good to know when someone says it fails.
		if missed and since and cfg.log_hits and misses<8 and S.real-since>=0.25 then
			misses+=1
			log(string.format("controller: %s held for %.1f s, no %s came through",
				table.concat(hold," + "),S.real-since,press.name))
		end
		down,since,missed=false,nil,false
	end

	function Pd.tick()
		if not told then
			told=true
			tell()
		end
		local hold,press=buttons()
		if not hold or M.page==nil or M.capturing or M.in_kb then
			down,since,missed=false,nil,false
			return
		end
		if M.open then
			-- The buttons are the menu's own now. They have to be let go before they open it again.
			down,since,missed=true,nil,false
			return
		end
		local via
		for _,name in hold do
			local b=BUTTONS[name]
			local way=look(b) or (any(b.play) and 5)
			if not way then
				released(hold,press)
				return
			end
			via=via or way
		end
		if not since then since,missed=S.real,not down end
		-- The D-pad does something in the game too: Up takes out the phone. When the held button comes by a name
		-- that has brought this direction before, the game doesn't get the direction for a moment. Never without
		-- that proof and never for long: if it doesn't come by that name this time, what it does in the game counts.
		local ways,quiet=known[cfg.pad_press] or known[1],false
		if ways[via] and S.real-since<QUIET_S then
			for _,hash in press.play do
				quiet=call("PAD::DISABLE_CONTROL_ACTION","i32,u32,b->",0,hash,false)
			end
		end
		local how=look(press)
		if (how==1 or how==3) and any(press.stick) then
			how=if on(press[2]) then 2 else nil -- walking with the stick up; one thumb can't be on the D-pad as well
		end
		if how then
			ways[how]=true
		elseif not quiet and any(press.play) then
			how=5
		end
		if not how then
			down=false
			return
		end
		missed=false
		if down then return end
		down=true
		log(string.format("controller: %s + %s opens the menu (%s, %s)",table.concat(hold," + "),press.name,WAY[via],WAY[how]))
		pcall(function() ctx.UI.input.set_device("pad") end) -- the menu shows the controller's buttons at once
		M.toggle()
	end

	-- With Log hits on: what the controller sent while the menu was open, written into vise.log when it closes. A
	-- button that never shows up here never reached the game.
	local WATCH={up=PRESS[1],down=PRESS[2],left=PRESS[3],right=PRESS[4],LB=BUTTONS.L1,RB=BUTTONS.R1,
		A={pad="A",0x43DBF61F,0x37933367,0xC7B5340A},B={pad="B",0x308588E6,0x22A3B800,0x156F7119}}
	local got,was,opened={},false,0
	local function count(k) got[k]=(got[k] or 0)+1 end
	function Pd.menu(open)
		if open and cfg.log_hits then
			if not was then was,opened=true,S.real end
			for name,b in WATCH do
				for i=1,3 do
					if on(b[i]) then count(name.."/"..WAY[i]) end
				end
				if pad(b.pad) then count(name.."/"..WAY[4]) end
			end
		elseif was then
			was=false
			local parts={}
			for k,n in got do table.insert(parts,k.." "..n) end
			table.sort(parts)
			table.clear(got)
			log(string.format("controller in the menu (%.0f s, ticks held; the keyboard counts too): %s",S.real-opened,
				if #parts>0 then table.concat(parts,", ") else "nothing came through"))
		end
	end
end

-- VISE stops an update for good when an error gets out of it, or when it runs into a limit (too many steps in
-- one go). Then the menu key was dead too, and everyone the mod watched kept the hidden health: nobody could
-- kill them any more. So others stand by. When the one at work goes quiet, the next lets everyone go and
-- carries on. The last one only lets everyone go and says so.
local function standBy(ctx)
	local C,M,S,log=ctx.C,ctx.M,ctx.S,ctx.log
	local LAST=5
	C.stand_by=function(on_tick,beat,release)
		local turn,beats,bad,wait=1,0,0,0
		local function free()
			local ok,err=pcall(release,"idle")
			if not ok then log("could not let everyone go: "..tostring(err)) end
		end
		local function say(text)
			C.stalled,M.notice_frame=true,nil -- the menu kit doesn't draw now, VISE's own overlay does
			ctx.note(text,"off",true)
		end
		for n=1,LAST do
			local seen,quiet,shown=-1,0,0
			on_tick(function(dt)
				if n==turn and n<LAST then
					beats+=1
					if wait>0 then wait-=1 return end
					local ok,err=pcall(beat,dt)
					if ok then bad,C.stalled=0,nil return end
					bad+=1
					local why=string.sub(tostring(err),1,150)
					ctx.log_once("tick "..why,"an update failed: "..why)
					free()
					if bad==30 then say("Agii's Euphoria has an error and can't run right now. Please send us vise.log.") end
					if bad>=30 then wait=60 end -- keep trying, now and then
				elseif n==turn then
					shown+=if type(dt)=="number" then dt else 0.03
					if shown>30 then S.note_until=0 end
				elseif n==turn+1 then
					quiet=if beats==seen then quiet+1 else 0
					seen=beats
					if quiet<3 then return end
					turn,bad,wait=n,0,0
					free()
					if n<LAST then
						log("VISE stopped the mod's update (see the lines above). It starts again by itself")
						ctx.note("Agii's Euphoria had an error and started again. Please send us vise.log.","off",true)
						S.note_until=S.real+8
						return
					end
					log("Agii's Euphoria stopped. The lines above say why; it runs again when you restart the game")
					if M.paused then -- the menu was open: the game must not stay frozen
						M.paused=false
						ctx.call("MISC::SET_TIME_SCALE","f32->",1.0)
					end
					say("Agii's Euphoria stopped because of an error. Please send us vise.log, then restart the game.")
					S.note_until=math.huge
				end
			end)
		end
	end
end

function Compat.install(ctx)
	local C,S,cfg=ctx.C,ctx.S,ctx.cfg
	local N,B,T,Scan=ctx.N,ctx.B,ctx.T,ctx.Scan
	local call,valid,note,log=ctx.call,ctx.valid,ctx.note,ctx.log
	local requests,observers,protected={},{},{}
	local zone,nextLook,sweep,nextSweep=nil,0,0,0
	local activeOwners,count,protectedCount=0,0,0
	local clubs=defaults
	local listening,detected,loaded,previousRows=false,nil,false,nil
	local notifications,announced={},{}
	local nextNotice,nextCheck,readyAt=0,0,nil
	local lastPlayer,lastCharacter,reportedFile=nil,nil,false
	local waitingForEnable=false
	C.files=settingsFiles(ctx)
	controller(ctx)
	standBy(ctx)
	local nextStory,inMission,inScene,noted=0,false,false,false
	local storyPeople,storyMiss={},0
	local scene,scenesSeen=nil,0
	C.effects=0

	local HELLO=0
	local keys,trouble="",nil

	local function announce(name)
		if announced[name] or #notifications>=16 then return end
		announced[name]=true
		if notifications[1]==HELLO and not trouble then notifications[1]=nil end -- this one says that it's ready, too
		table.insert(notifications,name)
	end

	-- Everybody sees once that the mod runs and what opens the menu, or why it can't.
	function C.hello(open,wrong)
		keys,trouble=open,wrong
		if wrong or (#notifications==0 and next(announced)==nil) then table.insert(notifications,HELLO) end
	end

	-- The game creates a player handle long before the loading screen ends.
	-- Wait for a stable character and visible gameplay. This gates only the
	-- popup. Protection still starts on the very first detector event.
	local function playing()
		if not S.player or ctx.M.open or ctx.M.capturing or ctx.M.in_kb then
			readyAt=nil
			return false
		end
		if S.real>=nextCheck or lastPlayer~=S.player then
			nextCheck=S.real+0.12
			local ok,id=call("PLAYER::_GET_CURRENT_PLAYER_ID","->u32")
			local _,loading=call("DLC::GET_IS_LOADING_SCREEN_ACTIVE","->b")
			local _,black=call("CAMERA::IS_SCREEN_FADED_OUT","->b")
			local _,switching=call("STREAMING::IS_PLAYER_SWITCH_IN_PROGRESS","->b")
			local cameraOk,gameplay=call("CAMERA::IS_GAMEPLAY_CAM_RENDERING","->b")
			local character=if ok and type(id)=="number" then id else nil
			local ready=character~=0 and (character~=nil or N.flag("PED::IS_PED_A_PLAYER",S.player))
				and loading~=true and black~=true and switching~=true and not (cameraOk and gameplay==false)
				and N.exists(S.player) and not N.is_dead(S.player) and N.coords(S.player)
			if not ready then
				readyAt=nil
			elseif not readyAt or lastPlayer~=S.player or lastCharacter~=character then
				readyAt=S.real+1.2
			end
			lastPlayer,lastCharacter=S.player,character
		end
		return readyAt~=nil and S.real>=readyAt
	end

	local function notify()
		if waitingForEnable and cfg.enabled and loaded then
			waitingForEnable=false
			announced["Fight Club"]=nil
			announce("Fight Club")
		end
		local popup=S.compat_popup
		if not popup and #notifications==0 then
			readyAt=nil
			return
		end
		local ready=playing()
		if popup then
			-- Count visible time only. A fade, character switch or F1 menu
			-- must not consume the rest of the five-second confirmation.
			if popup.visible then popup.left-=S.real-popup.sample end
			popup.visible,popup.sample=ready,S.real
			if popup.left<=0 or popup.enabled~=cfg.enabled or (popup.club and popup.loaded~=loaded) then
				S.compat_popup=nil
				nextNotice=S.real+0.3
			end
			return
		end
		if not ready or S.real<nextNotice then return end
		local name=table.remove(notifications,1)
		local club=name=="Fight Club"
		local title=if name==HELLO then "Agii's Euphoria is ready" else name.." compatibility detected"
		local detail=if name==HELLO then keys.." opens the menu" else "Agii's Euphoria is ready"
		local tone="green"
		if name==HELLO and (trouble or not cfg.enabled) then
			title,tone=if trouble then "Agii's Euphoria" else "Agii's Euphoria is off","off"
			detail=trouble or detail
		elseif club and not loaded then
			title,detail,tone="Fight Club files detected","Waiting for Fight Club to load","off"
			reportedFile=true
		elseif not cfg.enabled then
			detail,tone="Agii's Euphoria is off","off"
			if club then waitingForEnable=true end
		elseif club then
			detail=if clubs==defaults then "Agii's Euphoria enabled for default rings"
				else "Agii's Euphoria  -  Ring protection enabled"
		end
		local message=title.." - "..detail
		if ctx.M.can_draw_popup() then
			S.compat_popup={title=title,detail=detail,tone=tone,visible=true,left=5,sample=S.real,
				enabled=cfg.enabled,club=club,loaded=loaded}
			log(message)
			return
		end
		nextNotice=S.real+5
		-- Hosts without either drawing surface can still show a stock toast.
		local ui=ctx.gameui
		if ui and type(ui.hud)=="function" then
			local ok,id=pcall(ui.hud,11,"Agii's Euphoria",message,nil,5)
			if ok and type(id)=="number" then
				log(message)
				return
			end
		end
		note("Agii: "..message,tone)
	end

	function C.suspend_notice()
		readyAt=nil
		if S.compat_popup then S.compat_popup.visible=false end
	end

	-- Legacy compat_v1 switches are deliberately ignored. A saved
	-- preset cannot turn protection off. Only the detector reports absence.
	local function discovery(p)
		if type(p)~="table" or type(p.installed)~="boolean" or type(p.loaded)~="boolean"
			or type(p.venues)~="string" or #p.venues>16384 then return end
		if p.files==true then C.files.hello() end
		if p.loaded and not p.installed then return end
		if detected==true and not p.installed then return end
		if detected==p.installed and loaded==p.loaded and previousRows==p.venues then return end
		detected,loaded,previousRows=p.installed,p.loaded,p.venues
		if detected then
			clubs=venues(p.venues)
			log(string.format("Fight Club DLL %s, %d venues (%s)",if p.loaded then "loaded" else "found",
				#clubs,if clubs==defaults then "defaults" else "venues.txt"))
			if loaded and reportedFile then
				announced["Fight Club"],reportedFile=nil,false
			end
			announce("Fight Club")
		else
			clubs={}
			log("Fight Club DLL absent, automatic venue protection idle")
		end
	end

	-- VISE scripts send plain data. No native calls run in the event handler.
	-- Each owner/id pair expires independently, even if a script disappears.
	local function receive(p)
		if type(p)~="table" or not tag(p.owner) or not tag(p.id) then return end
		local key = p.owner.."/"..p.id
		if p.kind=="release" then
			requests[key]=nil
			return
		end
		if not number(p.seconds,120) or p.seconds<1 then return end
		local request = {kind=p.kind, name=p.owner, expires=S.real+p.seconds, key=key}
		if p.kind=="npc" then
			local h = decodeHandle(p.handle)
			if not valid(h) then return end
			request.handle=h
		elseif p.kind=="zone" then
			if not area(p.x,p.y,p.z,p.radius) then return end
			request.x,request.y,request.z,request.radius=p.x,p.y,p.z,p.radius
		elseif p.kind~="pause" then return end
		if not requests[key] then
			local n=0
			for _ in requests do n+=1 end
			if n>=64 then return end
		end
		requests[key]=request
		announce(p.owner)
	end
	if ctx.events and type(ctx.events.on)=="function" then
		local ok,token=pcall(ctx.events.on,DETECTOR,discovery)
		listening=ok and type(token)=="number"
		pcall(ctx.events.on,EVENT,receive)
	end

	local owners={}
	local function refresh()
		if count==0 and not next(requests) then return nil end
		table.clear(protected)
		table.clear(owners)
		activeOwners,count,protectedCount=0,0,0
		local paused
		for k,r in requests do
			if r.expires<=S.real then
				requests[k]=nil
			else
				if not owners[r.name] then
					owners[r.name]=true
					activeOwners+=1
				end
				count+=1
				if r.kind=="pause" then paused=r end
				if r.handle and not protected[r.handle] then
					protected[r.handle]=true
					protectedCount+=1
				end
			end
		end
		return paused
	end

	local function findArea(x,y,z,extra)
		-- A developer zone is a full exclusion. It overrides visual zones.
		for _,r in requests do
			if r.kind=="zone" and inside(r,x,y,z,extra) then return r end
		end
		for _,v in clubs do if inside(v,x,y,z,extra) then return v end end
		return nil
	end

	-- A cutscene has a camera of its own. When the game says one is playing and the normal camera stays on
	-- for five seconds, you're simply playing, and the mod goes on. vise.log says so each time (the first
	-- 40 of a session): a pause without a word looks just like a mod that doesn't work.
	local function lookAtScene()
		local ok,playing=call("ANIMSCENE::_IS_CUTSCENE_PLAYING","->b")
		local say=if scenesSeen<=40 then log else function() end
		if not ok or playing~=true then
			if scene then say(string.format("cutscene: over after %.0f s",S.real-scene.since)) end
			scene=nil
		elseif not scene then
			scene={since=S.real,normal=0}
			scenesSeen+=1
			if scenesSeen<=40 then log("cutscene: one is playing, the mod rests") end
		elseif scene.normal<10 then
			local okCamera,normal=call("CAMERA::IS_GAMEPLAY_CAM_RENDERING","->b")
			scene.normal=if okCamera and normal==true then scene.normal+1 else 0
			if scene.normal==10 then say("cutscene: the normal camera is still on, so the mod goes on") end
		end
		inScene=scene~=nil and scene.normal<10
	end

	-- The story. A mission waits for its people to do what it planned: to fall, to lose a fight, to play a
	-- scene. Hidden health and our reactions get in the way of that, so the mod rests until it's over.
	-- The game's own mission switch comes from VISE. Without an answer for five seconds (an older VISE, a
	-- game version it doesn't know) only cutscenes count; a single miss changes nothing.
	local function lookAtStory()
		if S.real<nextStory or not S.player then return end
		nextStory=S.real+0.5
		lookAtScene()
		local was=inMission
		local story=ctx.story
		local ok,running=false,nil
		if type(story)=="table" and type(story.is_mission_active)=="function" then ok,running=pcall(story.is_mission_active) end
		if ok and type(running)=="boolean" then
			inMission,storyMiss=running,0
		else
			storyMiss+=1
			if storyMiss==10 then
				inMission=false
				log("missions: this VISE can't tell when one runs, only cutscenes pause the mod")
			end
		end
		if inMission~=was then
			table.clear(storyPeople)
			if not inMission then noted=false end
			log(if not inMission then "missions: over" elseif cfg.missions==1 then "missions: one is running, the mod rests"
				elseif cfg.missions==2 then "missions: one is running, its people are left alone" else "missions: one is running, the mod stays on")
		end
	end

	-- 'Spare story people': is this someone the running mission brought? (looked at every few seconds)
	local function fromStory(h)
		local seen=storyPeople[h]
		if not seen or S.real>=seen.again then
			local ok,his=call("ENTITY::IS_ENTITY_A_MISSION_ENTITY","h->b",h)
			seen={yes=ok and his==true,again=S.real+3}
			storyPeople[h]=seen
		end
		return seen.yes
	end

	local function aliveZone(v)
		if not v then return false end
		if v.key then return requests[v.key] and requests[v.key].kind=="zone" end
		return table.find(clubs,v)~=nil
	end

	local function locate()
		local pause = refresh()
		if pause then return "pause",pause end
		lookAtStory()
		if inScene then return "pause",cutscene end
		if inMission and cfg.missions==1 then return "pause",mission end
		if #clubs==0 and count==0 then return nil,nil end
		-- Do not touch a custom fight before the detector's first broadcast.
		if listening and detected==nil and S.real<4 then return "pause",pending end
		if not S.player then return C.mode,zone end
		local known,x,y,z = N.player_position()
		if not known then
			if C.mode then return C.mode,zone end
			if #clubs>0 then return "pause",unreadable end
			return nil,nil
		end
		local nextZone = findArea(x,y,z,0)
		if aliveZone(zone) and not (nextZone and nextZone.key) then
			local current = if zone.key then requests[zone.key] else zone
			if inside(current,x,y,z,10) then nextZone=current end
		end
		if nextZone then return if nextZone.key then "pause" else "blood", nextZone end
		return nil,nil
	end

	-- Check the NPC as well as the player, including distant targets.
	-- Cache within one script tick across aim, melee, nearby and damage scans.
	local cache = {}
	function C.blocked(h)
		if C.mode or protected[h] then return true end
		if cache[h]~=nil then return cache[h] end
		local story=inMission and cfg.missions==2 and fromStory(h)
		if not story and #clubs==0 and count==0 then return false end
		local known,x,y,z = N.coords(h)
		local result = story or not known or findArea(x,y,z,10)~=nil
		cache[h]=result
		return result
	end

	function C.info(id)
		if id=="compat_state" then
			if not cfg.enabled then return "Mod off" end
			if C.mode=="pause" then return "Paused" end
			return if C.mode=="blood" then "Blood only" else "Normal"
		elseif id=="compat_area" then return if zone then zone.name else "-"
		elseif id=="compat_clubs" then
			if detected==nil then return if listening and S.real<4 then "Checking" else "Default zones" end
			return if detected then "Auto" else "Not found"
		elseif id=="compat_owners" then return tostring(activeOwners)
		elseif id=="compat_npcs" then return tostring(protectedCount)
		elseif id=="compat_effects" then return tostring(C.effects) end
		return ""
	end

	-- A separate read-only sample of living, human, non-player opponents.
	-- Never consume damage records or infer a knockout. A refill, changed max
	-- or new target just establishes a fresh baseline.
	local function sample(h)
		if not valid(h) or h==S.player or protected[h] or not N.exists(h) then return end
		local obs=observers[h]
		if not obs then
			local okHuman,human=call("PED::IS_PED_HUMAN","h->b",h)
			local okPlayer,player=call("PED::IS_PED_A_PLAYER","h->b",h)
			if not okHuman or human~=true or not okPlayer or player~=false then return end
			local size=0
			for _ in observers do size+=1 end
			if size>=24 then return end
			obs={handle=h,face=0,face_shown=0,drip_n=0,hits=0,nextDrop=0}
			observers[h]=obs
		end
		obs.seen=S.real
	end

	function C.visuals()
		if C.mode~="blood" or not cfg.enabled or not cfg.blood_on or not S.player
			or not zone or S.real<nextLook then return end
		nextLook=S.real+0.08
		local okTarget,h=call("PED::GET_MELEE_TARGET_FOR_PED","h->h",S.player)
		if okTarget then sample(h) end
		-- Also find undercard fighters when the player is watching from the side.
		sweep=(sweep+1)%8
		local angle=sweep*math.pi/4
		sample(Scan.closest(zone.x+math.cos(angle)*2,zone.y+math.sin(angle)*2,zone.z+1,5))
		for handle,obs in observers do
			if protected[handle] or S.real-obs.seen>2.5 or not N.exists(handle) then
				observers[handle]=nil
				continue
			end
			local found,x,y,z=N.coords(handle)
			if not found or not inside(zone,x,y,z,0) then
				observers[handle]=nil
				continue
			end
			local hp,mx=N.health(handle),N.max_health(handle)
			if not number(hp,2147483647) or not number(mx,2147483647) or hp<=0 or mx<=0 or hp>mx then
				observers[handle]=nil
				continue
			end
			if obs.mx==mx and obs.hp>hp then
				obs.hits+=1
				if obs.hits>=cfg.face_from and cfg.face_blood then
					B.face(obs,0.13,cfg.face_max)
				end
				if obs.hits>=cfg.drip_hits and S.real>=obs.nextDrop and cfg.face_drips then
					B.face_drip(obs)
					obs.nextDrop=S.real+1.2
				end
				C.effects+=1
			elseif obs.mx~=mx then
				obs.hits,obs.face,obs.face_shown,obs.drip_n=0,0,0,0
			end
			obs.hp,obs.mx=hp,mx
		end
	end

	function C.refresh(release, worldDue)
		table.clear(cache)
		local mode,candidate=locate()
		if mode~=C.mode or candidate~=zone then
			if mode and not C.mode then
				-- One final handoff of verified Euphoria-owned state. Finish
				-- before any visual sampling or developer-controlled gameplay.
				release("zone")
			end
			local changed=mode~=C.mode or not zone or not candidate or zone.name~=candidate.name
			if changed then
				table.clear(observers)
				nextLook, C.effects = 0,0
				if cfg.enabled and candidate~=pending and candidate~=unreadable then
					if mode=="blood" then
						note(candidate.name.." - Euphoria blood only")
						log(string.format("Ring %.2f %.2f %.2f, entry %.0f m, tracked %d",
							candidate.x,candidate.y,candidate.z,candidate.radius,S.count))
					elseif candidate==cutscene or (not mode and zone==cutscene) then
						-- no words over a scene
					elseif candidate==mission then
						if not noted then note("Euphoria rests during the mission  -  Main > In missions") end
						noted=true
					elseif mode=="pause" then note("Euphoria paused by "..candidate.name)
					elseif zone~=pending and zone~=unreadable then note("Euphoria normal reactions restored") end
				end
			end
			C.mode,zone=mode,candidate
		end
		local story=inMission and cfg.missions==2
		if C.mode or not cfg.enabled or (#clubs==0 and count==0 and not story) then return end
		-- Menu drawing can run at 240 Hz. Check the player every frame, but
		-- only rescan the crowd when it can act or a mod requests protection.
		if not worldDue and count==0 then return end
		-- Idle bystanders only run on their assigned update. Check them before
		-- that update. Developer requests, overrides and queued effects still
		-- get immediate checks. New targets also check C.blocked in T.track.
		local slot=(S.wtick+1)%2
		for h,t in S.tracked do
			if (count>0 or t.unprot or t.took_control or t.rag_lock or T.due(h,t,slot))
				and C.blocked(h) then T.forget(t,true,"zone") end
		end
		for h in T.cleanup do
			if C.blocked(h) then T.hold(h,true) end
		end
		for i=#S.pushes,1,-1 do
			if C.blocked(S.pushes[i].handle) then table.remove(S.pushes,i) end
		end
		for i=#S.reflexes,1,-1 do
			if C.blocked(S.reflexes[i].h) then table.remove(S.reflexes,i) end
		end
		for i=#S.corpses,1,-1 do
			local h=S.corpses[i].handle
			if C.blocked(h) then
				S.corpse_set[h]=nil
				table.remove(S.corpses,i)
			end
		end
	end

	-- Defence in depth for shortcuts, menu actions and future gameplay code.
	-- Only the observer may draw blood. Paused zones have no visual writes.
	local reads = {
		["PLAYER::PLAYER_PED_ID"]=true, ["MISC::GET_GAME_TIMER"]=true,
		["PLAYER::_GET_CURRENT_PLAYER_ID"]=true, ["DLC::GET_IS_LOADING_SCREEN_ACTIVE"]=true,
		["CAMERA::IS_SCREEN_FADED_OUT"]=true, ["CAMERA::IS_GAMEPLAY_CAM_RENDERING"]=true,
		["STREAMING::IS_PLAYER_SWITCH_IN_PROGRESS"]=true, ["PED::IS_PED_DEAD_OR_DYING"]=true,
		["ENTITY::GET_ENTITY_COORDS"]=true, ["ENTITY::DOES_ENTITY_EXIST"]=true,
		["ENTITY::GET_ENTITY_HEALTH"]=true, ["ENTITY::GET_ENTITY_MAX_HEALTH"]=true,
		["ENTITY::GET_ENTITY_HEIGHT_ABOVE_GROUND"]=true,
		["PED::GET_PED_BONE_COORDS"]=true, ["PED::GET_CLOSEST_PED"]=true,
		["PED::IS_PED_A_PLAYER"]=true, ["PED::IS_PED_HUMAN"]=true,
		["PED::GET_MELEE_TARGET_FOR_PED"]=true, ["PAD::IS_CONTROL_PRESSED"]=true,
		["ANIMSCENE::_IS_CUTSCENE_PLAYING"]=true,
	}
	local blood = {
		["PED::APPLY_PED_DAMAGE_PACK"]=true,
		["GRAPHICS::_ADD_BLOOD_POOL_AT_COORDS"]=true,
		["GRAPHICS::_ADD_BLOOD_POOL_AT_COORDS_WITH_PARAMS"]=true,
	}
	function C.allowed(name)
		return reads[name] or (C.mode=="blood" and C.drawing and blood[name])
	end
	function C.tick()
		notify()
		C.files.tick()
		if C.mode and cfg.enabled and not ctx.M.was_enabled and zone and zone~=pending and zone~=unreadable then
			note(if C.mode=="blood" then zone.name.." - Euphoria blood only"
				elseif zone.story then "Euphoria rests: "..string.lower(zone.name) else "Euphoria paused by "..zone.name)
		end
		-- Establish a new baseline after a disabled interval. Hits that took
		-- place while off must never be replayed when the switch is restored.
		if C.mode and (not cfg.enabled or not cfg.blood_on or not S.player) then
			table.clear(observers)
			nextLook=0
		end
		if not cfg.enabled or C.mode~="blood" then return end
		C.drawing=true
		local okDraw,err=pcall(C.visuals)
		C.drawing=false
		if not okDraw then
			ctx.log_once("compat_visuals","Blood display unavailable, protection remains on: "..tostring(err))
		end
		-- Leave evidence of the active mode even with hit logging turned off.
		if S.real>=nextSweep then
			nextSweep=S.real+(if cfg.log_hits then 5 else 30)
			log(string.format("compatibility: %s, %s, %d HP drops observed, %d requests, %d tracked",
				C.info("compat_state"),C.info("compat_area"),C.effects,count,S.count))
		end
	end
end

return Compat
