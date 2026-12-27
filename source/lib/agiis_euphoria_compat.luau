-- Agii's Euphoria by Agnar. Combat tracking never owns the visual observers.
local Compat = {version = "7.6.4"}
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

-------------------------------------------------------------------------------------------------
-- Standards that changed. A setting still on the old one takes the new one, once: _r in the stored text says
-- how many of these changes it has seen. Named saves too. A number someone picked themselves stays.
-------------------------------------------------------------------------------------------------
local RENEWED = {
	-- 1: v7.5.6
	{ hit_flinch_chance = { 0.6 }, sucker_chance = { 0.3 }, give_up = { 0.5 }, drip_hits = { 14 }, drip_max = { 6, 12 },
		trail_max = { 10 },
		guard_on = { false } }, -- up to v7.5.4 that was "Damage test", an experiment; Block criticals took over its name
	{}, -- 2: v7.5.7, the punches (below)
	{}, -- 3: v7.6.0, the controller (below)
	-- 4: v7.6.2: a body punch counts, a beaten face bleeds and drips sooner, every hit gets a flinch
	{ ko_body = { 0.15 }, face_from = { 6 }, drip_hits = { 10 }, hit_flinch_chance = { 0.9 } },
	-- 5: v7.6.3: fewer fights end early
	{ sucker_chance = { 0.1 }, daze_at = { 0.7 }, daze_fight = { 0.4 } },
	{}, -- 6: v7.6.4: shots to the head, and what the guns do on Brutal (below)
}
-- how many punches to the head a knockout takes, by the preset the settings come from (slump_s tells which):
-- v7.5.7's, v7.6.2's (too short), and today's in between. Up to v7.5.6 it was 22 to 34 with every preset.
local FISTS = {
	[20] = { 8, 14, 5, 8, 7, 11 }, [40] = { 12, 20, 7, 11, 10, 15 }, [45] = { 16, 26, 8, 13, 12, 18 },
	[75] = { 22, 34, 10, 16, 15, 22 },
}

-- Shots to the head, by preset (slump_s again; Standard has the defaults). Since v7.6.2 far fewer live through the
-- first one, and most of those who do keep getting up until they die of it. The presets take these numbers from here.
-- (v7.6.3: Standard kills more often, and a shotgun always does. v7.6.4: a little less often again.)
Compat.HEADS = {
	[20] = { head_fatal_chance = 0.8, head_max = 2, hs_again = 0.6, hs_ups_min = 1, hs_ups_max = 2, hs_out_min_s = 5,
		hs_out_max_s = 10, pi_head = 1.4, sm_head = 1.4, ri_head = 1.8, sg_head = 2.5, ot_head = 1.5 },
	[40] = {},
	[45] = { head_fatal_chance = 0.5, head_max = 3, hs_again = 1.0, hs_ups_min = 2, hs_ups_max = 4, hs_out_min_s = 3,
		hs_out_max_s = 6, pi_head = 0.6, sm_head = 0.7, ri_head = 1.0, sg_head = 2.0, ot_head = 0.8 },
	[75] = { head_fatal_chance = 1.0, head_max = 2, hs_again = 1.0, hs_ups_min = 2, hs_ups_max = 5, hs_out_min_s = 5,
		hs_out_max_s = 10, pi_head = 1.1, sm_head = 1.1, ri_head = 1.5, sg_head = 2.4, ot_head = 1.1 },
}
-- what they were before v7.6.2: Instant death, Dies later, Headshots to kill, and each gun's Headshot (Brutal had its own)
local HEADS_WAS = {
	[20] = { head_instant = 0.5, head_fatal_chance = 0.6, head_max = 3 },
	[40] = { head_instant = 0.1, head_fatal_chance = 0.45, head_max = 3 },
	[45] = { head_instant = 0.2, head_fatal_chance = 0.3, head_max = 3 },
	[75] = { head_instant = 0.05, head_fatal_chance = 0.45, head_max = 3 },
}
local GUNS_WAS = { pi_head = { 0.8, 0.5 }, sm_head = { 0.9, 0.6 }, ri_head = { 1.2, 0.9 }, sg_head = { 1.5, 1.2 },
	ot_head = { 1.0, 0.7 } }
-- and in v7.6.2, where v7.6.3 changed them
local HEADS_762 = {
	[20] = { sg_head = 2.0 }, [45] = { sg_head = 1.3 }, [75] = { sg_head = 1.8, pi_head = 1.2, sm_head = 1.2, ot_head = 1.2 },
	[40] = { head_max = 3, pi_head = 0.8, sm_head = 0.9, ri_head = 1.2, sg_head = 1.5, ot_head = 1.0 },
}
-- in v7.6.3, where v7.6.4 changed them
local HEADS_763 = {
	[40] = { pi_head = 1.4, sm_head = 1.4, ri_head = 1.8, ot_head = 1.5 }, [75] = { pi_head = 1.2, sm_head = 1.2, ot_head = 1.2 },
}
-- the shotgun's Body damage before v7.6.3, and now
local SHOTGUN_WAS = { [20] = 2.2, [40] = 1.3, [45] = 1.4, [75] = 1.1 }
Compat.SHOTGUN = { [20] = 2.6, [40] = 1.6, [45] = 1.7, [75] = 1.8 }
-- What the guns do on Brutal: more of everything than on Standard. From v7.5.6 to v7.6.3 it was less (BRUTAL_WAS), so
-- that people lived longer, and Brutal felt weaker than Standard.
Compat.BRUTAL = {
	pi_body = 1.2, pi_down = 1.6, pi_bleed = 1.2, sm_body = 1.1, sm_down = 1.4, sm_bleed = 1.2, ri_body = 1.5, ri_down = 1.8,
	ri_bleed = 1.5, sg_down = 2.6, sg_bleed = 1.7, sn_body = 2.4, sn_down = 2.2, sn_bleed = 1.8, ot_body = 1.4, ot_down = 1.7,
	ot_bleed = 1.4,
}
local BRUTAL_WAS = {
	pi_body = 0.7, pi_down = 0.9, pi_bleed = 1.0, sm_body = 0.7, sm_down = 0.8, sm_bleed = 1.0, ri_body = 1.0, ri_down = 1.2,
	ri_bleed = 1.3, sg_down = 2.2, sg_bleed = 1.5, sn_body = 1.7, sn_down = 1.8, sn_bleed = 1.6, ot_body = 0.9, ot_down = 1.1,
	ot_bleed = 1.1,
}

local function same(a, b): boolean
	return if type(a) == "number" and type(b) == "number" then math.abs(a - b) < 1e-6 else a == b
end

-- values: the settings read (changed here). in_use: the ones in use, not a named save. Returns how many changed.
function Compat.renew(values: { [string]: any }, rev: number?, in_use: boolean, defaults: { [string]: any }): number
	local n, seen = 0, rev or 0
	local function pair(a: string, b: string, was: { number }, to: { number }): boolean
		if same(values[a], was[1]) and same(values[b], was[2]) then
			values[a], values[b] = to[1], to[2]
			n += 2
			return true
		end
		return false
	end
	-- a number still on its old standard goes to the new one; one that isn't there had the old one, too
	local function move(k: string, old: { any }, to: any)
		local v = values[k]
		for _, o in old do
			if (v == nil or same(v, o)) and not same(v, to) then
				values[k] = to
				n += 1
				return
			end
		end
	end
	local f = FISTS[values.slump_s]
	local brutal = same(values.head_instant, 0.05) -- Brutal's up to v7.6.0
	local function fists(from: number)
		for _, g in { f or FISTS[40], if f == nil then FISTS[75] else nil } do
			if pair("ko_fist_min", "ko_fist_max", { g[from], g[from + 1] }, { g[5], g[6] }) then
				return
			end
		end
	end
	if seen < 4 then
		-- the shots to the head: only numbers still on that preset's old ones. With an Instant death of their own,
		-- the guns stay as they are, too.
		local kind = if brutal then 75 elseif HEADS_WAS[values.slump_s] then values.slump_s else 40
		local was, now = HEADS_WAS[kind], Compat.HEADS[kind]
		local own = values.head_instant ~= nil and not same(values.head_instant, was.head_instant)
		if seen < 2 then
			-- the long fights of before v7.5.7: a save from then was made to have them
			local g = f or FISTS[if in_use then 40 else 75]
			pair("ko_fist_min", "ko_fist_max", { 22, 34 }, { g[5], g[6] })
		else
			fists(1)
		end
		pair("body_hits_min", "body_hits_max", { 35, 50 }, { defaults.body_hits_min, defaults.body_hits_max })
		for k, old in was do
			move(k, { old }, if now[k] ~= nil then now[k] else defaults[k])
		end
		if not own then
			for k, guns in GUNS_WAS do
				move(k, if kind == 75 then guns else { guns[1] }, if now[k] ~= nil then now[k] else defaults[k])
			end
		end
		for k, to in now do
			if was[k] == nil and GUNS_WAS[k] == nil then
				move(k, { defaults[k] }, to) -- new in v7.6.2
			end
		end
	elseif seen == 4 then
		fists(3)
		local kind = if HEADS_762[values.slump_s] then values.slump_s else 40
		if same(values.head_instant, defaults.head_instant) then
			for k, old in HEADS_762[kind] do
				local to = Compat.HEADS[kind][k]
				move(k, { old }, if to ~= nil then to else defaults[k])
			end
		end
	elseif seen == 5 then
		local kind = if Compat.HEADS[values.slump_s] then values.slump_s else 40
		if HEADS_763[kind] and same(values.head_instant, defaults.head_instant) then
			for k, old in HEADS_763[kind] do
				local to = Compat.HEADS[kind][k]
				move(k, { old }, if to ~= nil then to else defaults[k])
			end
		end
		if kind == 75 then
			move("sg_body", { 1.4 }, Compat.SHOTGUN[75])
		end
	end
	if seen < 6 and (same(values.slump_s, 75) or (seen < 4 and brutal)) then
		for k, to in Compat.BRUTAL do
			move(k, { BRUTAL_WAS[k], defaults[k] }, to) -- (up to v7.5.4 Brutal had Standard's guns)
		end
	end
	if seen < 5 then
		local kind = if SHOTGUN_WAS[values.slump_s] then values.slump_s else 40
		move("sg_body", { SHOTGUN_WAS[kind] }, Compat.SHOTGUN[kind])
	end
	-- v7.6.0: it was R1 + L1 and Up, which often didn't work (L1 opens the weapon wheel too)
	if in_use and seen < 3 and same(values.pad_open, 2) then
		values.pad_open = defaults.pad_open
		n += 1
	end
	for r = seen + 1, #RENEWED do
		for k, olds in RENEWED[r] do
			for _, old in olds do
				if same(values[k], old) and not same(old, defaults[k]) then
					values[k] = defaults[k]
					n += 1
					break
				end
			end
		end
	end
	return n
end

-------------------------------------------------------------------------------------------------
-- Shot in the head, dying of it, and not staying down (state "fade"): out cold for a moment, then up again, a
-- hand on the head, screaming and dripping blood. A few steps, a stumble, the knees go and they lie there out
-- cold. Again and again, until they don't get up any more: one last seizure, and it's over.
-------------------------------------------------------------------------------------------------
local function fading(ctx)
	local cfg, S, K, N, T = ctx.cfg, ctx.S, ctx.K, ctx.N, ctx.T
	local W, P, U, Fx = ctx.W, ctx.P, ctx.U, ctx.Fx
	local call, log, rand, rand_range = ctx.call, ctx.log, ctx.rand, ctx.rand_range
	local Fd = { WALK = 0.5, PUSH = 3.0, UP_MAX = 7.0 } -- their part of Hold on; when to help them up, and when to give up on it
	W.Fd = Fd

	-- the legs give way: limp where they are, out cold for s seconds
	local function drop(t: { [string]: any }, s: number)
		t.phase = "lie"
		t.phase_end = S.now + s
		t.grace_until = S.now + 0.8
		t.balance_at = -1
		t.ground_since = -1
		W.silence(t)
		W.hold_down(t, K.HOLD_MS)
		local max_h, max_up = P.caps(false)
		P.queue(t.handle, 0, 0, 0, max_h, max_up, K.DEATH_CLAMP_S)
	end

	-- they don't get up any more
	local function last(t: { [string]: any })
		W.start_ko(t, "head", string.format("head wound: stays down (got up %d of %d times)", t.ups, t.ups_max), true)
		if cfg.seizure_chance > 0 then
			t.ko_seize = true
		end
	end

	-- down again: out cold, or for good
	local function down(t: { [string]: any })
		if t.ups >= t.ups_max then
			last(t)
		else
			drop(t, rand_range(cfg.hs_out_min_s, cfg.hs_out_max_s))
			S.last_event = "head wound: the legs give way"
		end
	end

	local function cry(t: { [string]: any })
		if S.now >= t.next_sound then
			N.sound(t.handle, if rand() < 0.75 then "scream" else "moan")
			t.next_sound = S.now + N.cry_gap(1.2, 2.4)
		end
	end

	-- W.head_survivor sets the wound; they go down from the shot first
	function W.start_fade(t: { [string]: any })
		local h = t.handle
		Fx.stop(t)
		t.state, t.kind = "fade", "fade"
		t.fatal, t.live = true, false
		t.mult = rand_range(0.8, 1.2)
		t.ups = 0
		t.ups_max = math.max(1, ctx.rand_int(cfg.hs_ups_min, cfg.hs_ups_max))
		t.wound_arm = if rand() < 0.6 then K.IK_RIGHT else K.IK_LEFT
		t.next_fdrip = S.now + 1
		t.drip_until = S.now + 600
		W.hold(t)
		W.take_control(h)
		if cfg.downed_drop_gun then
			call("WEAPON::MAKE_PED_DROP_WEAPON", "h,b,i32,b,b->h", h, false, 0, false, false)
		end
		call("PED::SET_PED_CAN_ARM_IK", "h,b->", h, true)
		drop(t, rand_range(2.0, 4.0))
		S.last_event = "shot in the head: down, but not dead"
		if cfg.log_hits then
			log(string.format("shot in the head: gets up %d times before the end", t.ups_max))
		end
	end

	function U.TICK.fade(t: { [string]: any })
		local h = t.handle
		if cfg.bleed_on then
			t.bleed_slow = math.max(t.bleed_slow, 0.013) -- it doesn't stop: drops where they walk, a pool where they lie
		end
		if t.phase == "lie" then
			if W.keep_down(t) then
				t.phase_end = math.max(t.phase_end, S.now + 1) -- you carry them: their time stands still
			elseif S.now >= t.phase_end then
				t.ups += 1
				t.phase = "rise"
				t.pushed = false
				t.phase_end = S.now + Fd.PUSH
				t.end_t = S.now + Fd.UP_MAX
				W.unsilence(t)
				W.let_up(t)
				t.next_sound = S.now + rand_range(0.2, 0.7)
				S.last_event = string.format("head wound: gets up again (%d of %d)", t.ups, t.ups_max)
				if cfg.log_hits then
					log(S.last_event)
				end
			end
			return
		end
		cry(t)
		if t.phase == "rise" then
			if T.upright(t) then
				t.phase = "walk"
				t.need_task = true
				t.balance_at = -1
				t.ground_since = -1
				t.end_t = S.now + math.clamp(rand_range(cfg.head_min_s, cfg.head_max_s) * Fd.WALK, 4, 12)
				t.next_lurch = S.now + rand_range(2.2, 3.8)
				t.drunk = true
				N.drunk(h, true, 0.9)
				if cfg.wounded_walk then
					N.injured_walk(h, true, 1.0)
				end
			elseif S.now >= t.end_t then
				last(t) -- never made it up
			elseif not t.pushed and S.now >= t.phase_end and not N.getting_up(h) then
				t.pushed = true -- still lying there: one short limp moment, the game stands them up after it
				call("PED::_UNBLOCK_PED_GETUP", "h->", h)
				N.ragdoll(h, K.RELAX, 200, 400)
			end
			return
		end
		-- on their feet
		local up, steady = W.footing(t)
		if up then
			t.ground_since = -1
			if t.need_task then
				t.need_task = false
				W.stagger_away(t)
			end
			W.hands(t)
		elseif T.on_ground(t) and not N.getting_up(h) then
			if t.ground_since < 0 then
				t.ground_since = S.now
			elseif S.now - t.ground_since > 0.9 then
				down(t) -- a stumble too much
				return
			end
		else
			t.ground_since = -1
		end
		if S.now >= t.end_t and (steady or S.now >= t.end_t + 5) then
			down(t)
		elseif steady and cfg.head_stumble and S.now >= t.next_lurch then
			t.next_lurch = S.now + rand_range(2.2, 3.8)
			W.lurch(t, cfg.stagger_lurch_force * 0.6, cfg.lurch_pulse_ms * 0.6)
		end
	end

	-- A shot to the body that ends it: likelier with every one, and much likelier once their own health is gone. At
	-- once, if the game doesn't let them fall: nobody stands there taking shots.
	function W.fade_ends(t: { [string]: any }, hit: { [string]: any }): boolean
		local lying, real = t.phase == "lie", T.real(t)
		local p = cfg.downed_finish * (if hit.cls == "blade" then 3 elseif lying or hit.down then 1 else 0.6)
		return real <= -0.5 * T.real_max(t) or (lying and (t.down_miss or 0) >= 3)
			or W.body_ends(t, if real <= 0 then math.max(p, 0.3) else p)
	end

	function U.HIT.fade(t: { [string]: any }, hit: { [string]: any }, _hp: number)
		ctx.B.on_hit(t, hit)
		local lying = t.phase == "lie"
		local head = hit.cls ~= "other" and (hit.zone == "head" or hit.zone == "neck") -- (theirs still names your bone)
		if hit.cls == "car" then
			t.free_until = S.now + 4
			W.collapse(t, 0, "head wound: run over")
		elseif hit.takedown or (if head then hit.cls == "gun" and W.head_ends(t.hs, hit.wm, lying or hit.down)
			else hit.cls ~= "fist" and W.fade_ends(t, hit)) then
			W.collapse(t, if lying then 0 else 0.6, "head wound: finished off", nil, nil, lying)
		elseif head and hit.cls ~= "fist" then
			last(t) -- another one in the head: they stay down
		elseif lying then
			t.phase_end += rand_range(1.0, 2.5) -- it takes them longer
		else
			N.voice(t, "scream", 0.3)
			down(t)
		end
	end
end

-------------------------------------------------------------------------------------------------
-- Finding people (v7.6.2). The game keeps a list of everyone around you. Up to v7.6.0 the mod only used it once it
-- already watched two of the people on it, and the game's search for the closest person hardly ever finds anyone.
-- So it could take minutes until someone was watched, and until then no shot showed. One good look is enough now.
-------------------------------------------------------------------------------------------------
local NOBODY = string.rep("\0", 16)

local function finder(ctx)
	local S, K, cfg, C, N, T, F = ctx.S, ctx.K, ctx.cfg, ctx.C, ctx.N, ctx.T, ctx.F
	local U, Rl, Scan, memory = ctx.U, ctx.Rl, ctx.Scan, ctx.memory
	local call, valid, log = ctx.call, ctx.valid, ctx.log

	Scan.nb = buffer.create(2048)
	Scan.nb_mem = nil :: buffer? -- the last copy, for the log
	Scan.nb_ok = false -- it makes sense in this game
	Scan.nb_off = false -- it can't be asked right now
	Scan.nb_full = nil :: boolean? -- false: the last list held everyone
	Scan.nb_n = 0 -- how many were on it
	Scan.nb_tries, Scan.nb_fails = 0, 0
	Scan.nb_next = 0.0
	Scan.neighbours = table.create(32) :: { string }

	-- The game makes a new list each time and answers with its address. In 1.0.2.1 it says how many at +8, and
	-- 16-byte handles start at +40, 32 at most (VISE's notes). It is gone a frame later, so it is copied at once.
	function Scan.nb_list(): { string }
		local out = Scan.neighbours
		table.clear(out)
		local at = buffer.readu32(Scan.nb, 0) + buffer.readu32(Scan.nb, 4) * 2 ^ 32
		local mem = if at >= 65536 and at < 2 ^ 47 then memory.read(at, 552) else nil
		Scan.nb_mem = mem
		if mem then
			local n = buffer.readu32(mem, 8)
			if n == 0 or n > 32 then n = buffer.readu32(mem, 16) end -- where VISE's own menu reads it
			for i = 1, math.min(32, n) do
				local h = buffer.readstring(mem, 24 + i * 16, 16)
				if h == NOBODY then
					break
				end
				if h ~= S.player then
					table.insert(out, h)
				end
			end
		end
		return out
	end

	-- Are these people? Someone the mod watches is on it, or: they are all there (one may have just gone) and one
	-- of them is a human close by.
	local function people_on(list: { string }): boolean
		local here, gone, near = 0, 0, false
		for _, h in list do
			if S.tracked[h] then
				return true
			elseif not N.exists(h) then
				gone += 1
			else
				here += 1
				if not near then
					local ok, human = call("PED::IS_PED_HUMAN", "h->b", h)
					near = ok and human == true and N.dist(h) < 90
				end
			end
		end
		return near and gone * 4 <= here
	end

	-- once, if it still makes no sense: what it starts with, next to a handle it should hold
	local function report()
		local function hex(s: string): string
			return (string.gsub(s, ".", function(c) return string.format("%02X", string.byte(c)) end))
		end
		log("finding people: the game's list of people nearby can't be read yet; the old finder stays")
		log(string.format("nearby list: %s, someone watched: %s", if Scan.nb_mem then hex(buffer.readstring(Scan.nb_mem, 0, 72))
			else "nothing at " .. hex(buffer.readstring(Scan.nb, 0, 8)), hex(next(S.tracked) or S.player or "")))
	end

	---------------------------------------------------------------------------------------------
	-- For the log (Main > Log hits): who is watched, who isn't and why, and what became of your shots
	---------------------------------------------------------------------------------------------
	local left = {} :: { [string]: number } -- why the others on the list aren't watched
	local seen = { next = 10.0, shots = 0, at = 0, hits = 0, blows = 0, said = 0, shot_t = -9.0 }
	local open = nil :: { [string]: any }? -- your last shot at someone, until it shows
	Scan.ray_h = nil :: string? -- who the last ray from your crosshair ended on
	Scan.ray_t = -10.0

	local function why(h: string): string
		if T.holds[h] or T.cleanup[h] then
			return "on hold"
		elseif S.corpse_set[h] or N.is_dead(h) then
			return "dead"
		elseif C.blocked(h) then
			return "kept out"
		elseif Rl.ally(h) and not Rl.fair(h) then
			return "on your side"
		end
		local ok, v = call("PED::IS_PED_IN_ANY_VEHICLE", "h,b,b,b->b", h, false, false, false)
		if ok and v == true then
			return "in a car"
		end
		ok, v = call("PED::IS_PED_HUMAN", "h->b", h)
		if ok and v ~= true then
			return "an animal"
		end
		return if S.count >= K.MAX_TRACKED then "no room" else "new"
	end

	local function say(text: string)
		if seen.said < 20 then
			seen.said += 1
			log(text)
		end
	end

	local logged = U.log_hit
	U.log_hit = function(t, hit, hp)
		t.felt_t = S.now
		if hit.cls == "gun" or hit.cls == "rubber" then
			seen.hits += 1
		elseif hit.cls ~= "car" then
			seen.blows += 1
		end
		return logged(t, hit, hp)
	end

	-- your shots: at someone the mod doesn't watch, or one that took nothing from someone it does
	local function trace()
		if open and S.now - open.at > 0.35 then
			local t = open.t
			if S.tracked[t.handle] == t and (t.felt_t or -9) < open.at and t.state ~= "car" then
				local hp = N.health(t.handle)
				say(string.format("your shot at someone (%s, %.0f m) took nothing: health %s of %s, armour %.0f", t.state,
					N.dist(t.handle), tostring(hp and hp - t.buffer), tostring(t.base_max), Rl.armour(t.handle)))
			end
			open = nil
		end
		if S.shot_t ~= S.now or S.weapon_cls ~= "gun" then
			return
		end
		if S.now - seen.shot_t > 0.08 then
			seen.shots += 1
		end
		seen.shot_t = S.now
		local h = Scan.ray_h
		if h == nil or S.now - Scan.ray_t > 0.1 then
			return
		end
		seen.at += 1
		local t = S.tracked[h]
		if t == nil then
			say("you shot at someone the mod doesn't watch: " .. why(h))
		elseif open == nil then
			open = { t = t, at = S.now }
		end
	end

	local function status()
		if S.real < seen.next then
			return
		end
		local busy = S.weapon_cls == "gun" or seen.shots + seen.hits + seen.blows > 0
		seen.next = S.real + (if busy then 20 else 60)
		local bare, others = 0, {}
		for _, t in S.tracked do
			if t.buffer <= 0 then
				bare += 1
			end
		end
		for name, n in left do
			table.insert(others, n .. " " .. name)
		end
		table.sort(others)
		log(string.format("people: %d near you (%s), %d watched%s%s; %s%s, your last shots: %d, %d of them at someone, %d hits, %d blows",
			Scan.nb_n, Scan.finder_text(), S.count, if bare > 0 then string.format(" (%d without hidden health)", bare) else "",
			if #others > 0 then ", not watched: " .. table.concat(others, ", ") else "",
			if S.in_vehicle then "in a car, " else "", S.weapon_cls, seen.shots, seen.at, seen.hits, seen.blows))
		seen.shots, seen.at, seen.hits, seen.blows = 0, 0, 0, 0
	end

	---------------------------------------------------------------------------------------------
	-- Everyone around you at once, so they all have their hidden health before the first shot (and bodies there count
	-- as your kills). True when the list held everyone: then nobody else has to look.
	---------------------------------------------------------------------------------------------
	local function look(): boolean
		if S.real < Scan.nb_next then
			return Scan.nb_full == false
		end
		Scan.nb_next = S.real + 0.5
		Scan.nb_full = nil
		buffer.fill(Scan.nb, 0, 0)
		if not call("PED::GET_PED_NEARBY_PEDS", "h,buf,i32->", S.player, Scan.nb, -1) then
			error("the game didn't answer")
		end
		local people = Scan.nb_list()
		Scan.nb_n = #people
		if #people > 0 and not Scan.nb_ok then
			if not people_on(people) then
				table.clear(people)
				Scan.nb_tries += 1
				Scan.nb_next = S.real + math.min(5, Scan.nb_tries) -- never given up, just asked less often
				if Scan.nb_tries == 10 then report() end
				return false
			end
			Scan.nb_ok = true
			log(string.format("finding people: the game's list of people nearby works (%d people, %.0f s after the start)",
				#people, S.real))
		end
		Scan.nb_fails, Scan.nb_off = 0, false
		if #people == 0 then
			table.clear(left)
			return false -- nobody: the old finder looks too
		end
		Scan.nb_full = #people >= 32 -- more than it can hold: the same
		for _, h in people do
			local t = S.tracked[h]
			if t then t.seen_t = S.now end -- still around: they keep their place and their hidden health
		end
		local new = 0
		for _, h in people do
			if S.tracked[h] == nil and valid(h) and not T.holds[h] and not T.cleanup[h] and not S.corpse_set[h]
				and S.now >= (S.reject[h] or 0) and N.exists(h) then
				if new == 5 then
					Scan.nb_next = S.real + 0.1 -- a few at a time, so a crowd causes no hitch
					break
				elseif S.count >= K.MAX_TRACKED and not T.make_room(true) then
					break
				end
				new += 1
				T.track(h)
			end
		end
		if cfg.log_hits and S.real >= seen.next - 0.6 then -- (the last look before the next line)
			table.clear(left)
			for _, h in people do
				if S.tracked[h] == nil then
					local r = why(h)
					left[r] = (left[r] or 0) + 1
				end
			end
		end
		table.clear(people)
		return Scan.nb_full == false
	end

	function Scan.nearby(): boolean
		if cfg.log_hits then
			trace()
		end
		local all = false
		if cfg.nearby_on and memory ~= nil and not (S.in_vehicle and S.weapon_cls ~= "gun" and not (cfg.car_on and cfg.car_scan)) then
			local ok, res = pcall(look)
			if ok then
				all = res
			else
				Scan.nb_fails += 1
				Scan.nb_full = nil
				Scan.nb_next = S.real + (if Scan.nb_fails < 5 then 1 else 30)
				if Scan.nb_fails == 5 then
					Scan.nb_off = true
					log("finding people: the game's list of people nearby can't be used right now; the old finder looks: " .. tostring(res))
				end
			end
		else
			Scan.nb_full = nil
		end
		if cfg.log_hits then
			status()
		end
		return all
	end

	-- Who the last ray (F.ray) ended on: the game says so. Someone standing right there, or nobody.
	function Scan.ray_ped(x: number, y: number, z: number): string?
		local h = buffer.readstring(F.ent_buf, 0, 16)
		if not valid(h) or h == S.player or not N.exists(h) then
			return nil
		end
		if S.tracked[h] == nil then
			local ok, ped = call("ENTITY::IS_ENTITY_A_PED", "h->b", h)
			if not ok or ped ~= true then
				return nil
			end
		end
		local ok, px, py, pz = N.coords(h)
		if not ok or (px - x) ^ 2 + (py - y) ^ 2 > 2.25 or math.abs(pz - z) > 2.5 then
			return nil
		end
		Scan.ray_h, Scan.ray_t = h, S.now
		ctx.log_once("ray_ped", "aim: the game says who is in your sights")
		return h
	end

	-- for the menu
	function Scan.finder_text(): string
		return if not cfg.nearby_on then "off" elseif Scan.nb_off or memory == nil then "old finder"
			elseif Scan.nb_ok then "game list" else "testing"
	end
end

-------------------------------------------------------------------------------------------------
-- Takedowns, staying down and walking off hurt (v7.6.3).
-- Someone you tackle lies there in an animation of the game: no ragdoll, and as tall as on their feet. The mod took
-- them for standing, told them to fight on, and they were up before you could hit them. Now it looks at their bones,
-- and gives you a few seconds for the next blow.
-------------------------------------------------------------------------------------------------
local function brawl(ctx)
	local cfg, S, K, N, T, B = ctx.cfg, ctx.S, ctx.K, ctx.N, ctx.T, ctx.B
	local W, F, H, U, Scan = ctx.W, ctx.F, ctx.H, ctx.U, ctx.Scan
	local call, log, chance, rand, rand_range = ctx.call, ctx.log, ctx.chance, ctx.rand, ctx.rand_range
	local FIGHT = { watch = true, rocked = true, daze = true }
	local on_ground, upright = T.on_ground, T.upright

	local function in_car(h: string): boolean
		local ok, r = call("PED::IS_PED_IN_ANY_VEHICLE", "h,b,b,b->b", h, false, false, false)
		return ok and r == true
	end

	local function fighting(h: string): boolean
		if S.player == nil then
			return false
		end
		local ok, r = call("PED::IS_PED_IN_COMBAT", "h,h->b", h, S.player)
		return ok and r == true
	end

	-- does the body lie flat: the hips by the ground, or low with the head level with them?
	function F.lying(h: string): (boolean, number, number)
		local okp, px, py, pz = N.bone_pos(h, K.PELVIS)
		local okh, hx, hy, hz = N.bone_pos(h, K.HEAD_BONE)
		if not okp or not okh then
			return false, 0, 0
		end
		local ok, _, _, z = N.coords(h)
		local hag = if ok then N.hag(h) else nil
		local hips = if hag ~= nil then pz - (z - hag) else 0.5
		local rise = hz - pz
		return hips < 0.35 or (hips < 0.65 and math.abs(rise) < 0.3 and (hx - px) ^ 2 + (hy - py) ^ 2 > 0.16), hips, rise
	end

	-- the same for someone you're fighting (nobody else is worth the calls)
	function F.flat(t: { [string]: any }): boolean
		local now = S.now
		if now < (t.flat_next or 0) then
			return t.flat == true
		end
		t.flat_next = now + 0.07
		t.flat = S.player ~= nil and not S.in_vehicle
			and (now - t.last_punch < 12 or now - (t.held_t or -99) < 3 or t.handle == S.melee_target)
			and N.dist(t.handle) < 3.6 and F.lying(t.handle)
		return t.flat
	end

	function T.on_ground(t: { [string]: any }): boolean
		return on_ground(t) or F.flat(t)
	end

	function T.upright(t: { [string]: any }): boolean
		return t.pin == nil and upright(t) and not F.flat(t)
	end

	-------------------------------------------------------------------------------------------------
	-- Punches: the tackle itself, and the ones on someone lying there
	-------------------------------------------------------------------------------------------------
	-- A tackle starts with a blow to the leg. Nothing may keep them on their feet now, or give them something else to do.
	local function tackled(t: { [string]: any })
		if t.rag_lock then
			F.unlock(t)
		end
		t.punches += 1
		t.last_punch = S.now
		t.fight_next = S.now + 3
		t.tackle_t = S.now
		t.pinned = nil -- they were on their feet
		F.fair(t)
		call("PED::_BLOCK_PED_GETUP_FOR_TIME", "h,i32->", t.handle, 2500)
		N.voice(t, "hit", 0.4)
		S.last_event = "taken down"
	end

	local function doomed(t: { [string]: any }): boolean -- (elsewhere the mark can be an old one)
		return t.state == "daze" and t.fatal == true
	end

	-- rising: they're on their way up. It counts, but nothing stops them.
	local function ground(t: { [string]: any }, hit: { [string]: any }, lethal: boolean, rising: boolean)
		local bat = hit.cls == "blunt"
		t.punches += 1
		t.last_punch = S.now
		local ko = cfg.ko_on and (hit.crit or not bat and cfg.fist_ko)
		if hit.takedown or lethal then
			if ko then
				W.start_ko(t, if bat then "bat" else "fist", if hit.takedown then "taken down" else "beaten unconscious", doomed(t))
				F.ko_fx()
			else
				W.collapse(t, 0, "beaten to death")
			end
			return
		end
		if not bat then
			F.fair(t)
		end
		F.ko_points(t, hit, if hit.soft then 1.5 else 1)
		F.tire(t, 0.04)
		if cfg.ko_on and t.ko_frac >= 1 then
			W.start_ko(t, if bat then "bat" else "fist", "beaten unconscious", doomed(t))
			F.ko_fx()
			return
		end
		if t.pin then
			t.pin.hits += 1
			t.pin.till = math.max(t.pin.till, S.now + 2.4)
		end
		if rising then
			N.voice(t, "hit", 0.5)
			S.last_event = "hit while getting up (" .. hit.zone .. ")"
			return
		end
		F.ground_hit(t)
		S.last_event = "hit on the ground (" .. hit.zone .. ")"
	end

	for st in FIGHT do
		local was = U.HIT[st]
		U.HIT[st] = function(t: { [string]: any }, hit: { [string]: any }, hp: number)
			local fist = hit.cls == "fist" and cfg.fight_on
			if fist or hit.cls == "blunt" then
				local up = N.getting_up(t.handle)
				if hit.down or up then
					B.on_hit(t, hit)
					ground(t, hit, hp - t.buffer <= 0, up and not F.lying(t.handle))
					return
				elseif fist and hit.zone == "leg" and hit.raw <= 60 and not hit.takedown and not hit.soft and hp > t.buffer then
					tackled(t)
					return
				end
			end
			was(t, hit, hp)
			if fist and hit.zone == "leg" and t.rag_lock then
				F.unlock(t) -- kicked in the legs: they may fall
			end
		end
	end
	U.watch_hit = U.HIT.watch

	-------------------------------------------------------------------------------------------------
	-- Down in a fight: they stay there for a few seconds, longer while you keep hitting
	-------------------------------------------------------------------------------------------------
	local function let_go(t: { [string]: any }, why: string)
		local p = t.pin
		t.pin = nil
		if FIGHT[t.state] and not t.mount then
			W.let_up(t)
			t.fight_next = math.min(t.fight_next or math.huge, S.now + 0.3)
		end
		if cfg.log_hits then
			log(string.format("on the ground: %.1f s, %d hits, %s", S.now - p.t0, p.hits, why))
		end
	end

	local function floor(t: { [string]: any })
		local now, p = S.now, t.pin
		local down = T.on_ground(t)
		if down then
			t.flat_t, t.up_t = t.flat_t or now, nil
			if t.rag_lock then
				F.unlock(t)
			end
		else
			t.flat_t, t.up_t = nil, t.up_t or now
			if now - t.up_t > 0.5 then
				t.pinned = nil -- up again: the next time they go down counts anew
			end
		end
		if p == nil then
			if not down or t.pinned or now - t.flat_t < 0.1 or t.ko_pending or t.mount or not cfg.fight_on or not cfg.ground_fight
				or S.weapon_cls == "gun" or S.in_vehicle or N.dist(t.handle) > 2.8 or F.clinched(t) then
				return
			end
			p = { t0 = now, till = now + rand_range(3.6, 4.6), next = 0, hits = 0, again = 0, up = 0 }
			t.pin, t.pinned = p, true
		end
		if t.mount or F.clinched(t) then
			-- you're on top of them or have hold of them: the time stands still
			p.till, p.t0 = math.max(p.till, now + 2), math.max(p.t0, now - 6)
			return
		end
		local why = if t.ko_pending then "out on their feet" elseif S.in_vehicle or S.weapon_cls == "gun" then "you stopped fighting"
			elseif N.dist(t.handle) > 3.6 then "you walked away"
			elseif now >= p.till or now - p.t0 > 10 then "time's up"
			elseif not down and now - t.up_t > 0.4 then "they got up"
			else nil
		if why then
			let_go(t, why)
			return
		end
		if N.getting_up(t.handle) then
			if not F.lying(t.handle) then
				let_go(t, "on their way up") -- it shows by now: let them
			elseif p.again < 2 and now >= p.up then
				p.again += 1
				p.up = now + 1
				N.ragdoll(t.handle, K.RELAX, 900, 1300)
			end
		elseif now >= p.next then
			p.next = now + 0.25
			call("PED::_BLOCK_PED_GETUP_FOR_TIME", "h,i32->", t.handle, 800)
		end
	end

	-------------------------------------------------------------------------------------------------
	-- Hurt people look hurt when they leave
	-------------------------------------------------------------------------------------------------
	-- slowly, limping, a hand on what hurts (Shots > Stay hurt); level as in W.sore
	function W.walk_off(t: { [string]: any }, level: number, head: boolean?)
		if cfg.hurt_s > 0 then
			W.sore(t, level, head, 0.35)
			W.sore_go(t)
			return
		end
		if cfg.wounded_walk then
			N.injured_walk(t.handle, true, 0.8)
		end
		t.sent_t = S.now
		N.run_away(t.handle, 1.0)
	end

	-- the mod takes someone over: were they fighting you?
	local take_control = W.take_control
	function W.take_control(h: string)
		local t = S.tracked[h]
		if t and not t.took_control then
			t.was_on = t.fought_back or fighting(h)
		end
		take_control(h)
	end

	-- It let go of them again: someone who was fighting you goes on, the others leave, hurt.
	function W.go_on(t: { [string]: any }, level: number, head: boolean?)
		if t.was_on and not t.gave_up and S.player ~= nil then
			N.fight(t.handle, S.player)
		else
			W.walk_off(t, level, head)
		end
	end

	local hands_up = N.hands_up
	function N.hands_up(h: string, from: string, ms: number)
		hands_up(h, from, ms)
		local t = S.tracked[h]
		if t then
			t.beg_until = S.now + ms / 1000
		end
	end

	-- Lying on someone costs them a point again and again, also while you do nothing: no wound, they get it back.
	local read = H.read
	function H.read(t: { [string]: any }, raw: number): { [string]: any }
		local hit = read(t, raw)
		if hit.void and hit.cls == "other" and raw <= 2 and hit.how ~= "fire" and (t.pin or t.mount) then
			hit.melee = true
		end
		return hit
	end

	local scale = H.scale
	function H.scale(t: { [string]: any }, hit: { [string]: any }, hp: number): number
		hp = scale(t, hit, hp)
		if hit.by_player and (hit.cls == "gun" or hit.cls == "blade" or hit.cls == "blunt" or (hit.cls == "fist" and t.punches >= 2)) then
			if S.now - (t.hurt_t or -99) > 25 then
				t.calm_n = 0
			end
			t.hurt_t = S.now
		end
		return hp
	end

	-- You hurt them, and now they stroll on or just stand there: the game thinks it's over. Either they fight, or
	-- they go, and look it.
	local function calm(t: { [string]: any })
		local now, h = S.now, t.handle
		if now < (t.calm_next or 0) then
			return
		end
		t.calm_next = now + 0.5
		local since = t.calm_t
		t.calm_t = nil
		if now - t.hurt_t > 25 or now - t.hurt_t < 1.5 or t.calm_n >= 4 or now - (t.sent_t or -99) < 12 or t.beg_until or t.pin or t.mount
			or S.player == nil or (Scan.on_h == h and now - Scan.on_t < 1) then
			return
		end
		local d, v = N.dist(h), N.speed(h)
		if d > 45 or v > 1.9 or not T.upright(t) or T.on_ground(t) or F.clinched(t) or fighting(h)
			or N.flag("PED::IS_PED_FLEEING", h) or in_car(h) then
			return
		end
		if (t.sore or 0) > 0 and v > 0.4 and (t.sent_t or -99) >= t.hurt_t then
			return -- on their way since then, and looking it
		end
		if v < 0.3 then
			local _, hips, rise = F.lying(h)
			if hips + rise < 1.3 then
				return -- crouching or cowering: they do look scared
			end
		end
		t.calm_t = since or now
		if now - t.calm_t < 2 then
			return
		end
		t.calm_t = nil
		t.calm_n += 1
		local why = "hurt"
		if d < 15 and not t.gave_up and t.sent_t == nil and chance(cfg.fight_back * t.brave) then
			F.fight(t)
			why = "fights back"
		else
			N.voice(t, if rand() < 0.5 then "scream" else "moan", 0.3)
			W.walk_off(t, if t.wounds >= 2 then 3 else 2, t.sore_head == true or t.ko_frac > 0.6)
		end
		if cfg.log_hits then
			log(string.format("walked on as if nothing happened (%.1f m/s, %.0f m away): now %s", v, d, why))
		end
	end

	-------------------------------------------------------------------------------------------------
	-- Asked to go down, and still up
	-------------------------------------------------------------------------------------------------
	-- limp, or lying there in an animation of the game: down either way
	function W.is_down(t: { [string]: any }): boolean
		local h = t.handle
		return N.is_ragdoll(h) or (not N.getting_up(h) and (on_ground(t) or (F.lying(h))))
	end

	-- What's in the way? True when it ended another way.
	local told = 0
	function W.wont_fall(t: { [string]: any }, miss: number): boolean
		local h = t.handle
		if (miss == 1 or miss == 5) and in_car(h) then
			-- nobody falls down in a car
			if t.fatal or t.ko_dies then
				W.collapse(t, 0, "died in the car", nil, nil, true)
				return true
			end
			F.come_round(t)
			W.set_real(t, 0.35)
			T.release(t)
			t.state, t.kind, t.phase, t.live, t.seen_t = "watch", "", "", true, S.now
			S.last_event = "hurt in the car"
			if cfg.log_hits then
				log(S.last_event)
			end
			return true
		elseif miss == 2 then
			-- something may have switched falling off
			call("PED::SET_PED_CAN_RAGDOLL", "h,b->", h, true)
			call("PED::CLEAR_RAGDOLL_BLOCKING_FLAGS", "h,u32->", h, 0x7FFFF)
		elseif miss == 4 then
			if told < 5 then
				told += 1
				local _, hips, rise = F.lying(h)
				log(string.format("%s: won't go down (hips %.2f m up, head %.2f m over them%s%s)", if t.kind ~= "" then t.kind else t.state,
					hips, rise, if N.getting_up(h) then ", getting up" else "",
					if N.flag("ENTITY::IS_ENTITY_ATTACHED", h) then ", attached" else ""))
			end
			call("TASK::CLEAR_PED_TASKS_IMMEDIATELY", "h,b,b->", h, false, false)
		end
		return false
	end

	-------------------------------------------------------------------------------------------------
	-- Every update of a person
	-------------------------------------------------------------------------------------------------
	local rush_at, rush = 0, false
	local function rushing(): boolean -- are you running?
		if S.now ~= rush_at then
			rush_at, rush = S.now, S.player ~= nil and not S.in_vehicle and N.speed(S.player) > 3
		end
		return rush
	end

	local function after(t: { [string]: any })
		local now, st = S.now, t.state
		if not FIGHT[st] then
			if t.pin then
				let_go(t, "it went on (" .. st .. ")")
			end
			t.beg_until, t.tackle_t = nil, nil
			return
		end
		if t.rag_lock and rushing() and N.dist(t.handle) < 6 then
			F.unlock(t) -- you run at them: that can be a tackle
		end
		if t.pin or t.pinned or now - t.last_punch < 3.5 or now - (t.held_t or -99) < 1.5 then
			floor(t)
		end
		if t.pin and st ~= "watch" and not doomed(t) then
			t.end_t = math.max(t.end_t, now + 0.6)
		end
		if t.fx == "cover" and st ~= "watch" then
			F.floor_tick(t)
		end
		if t.tackle_t and now - t.tackle_t > 1.5 and t.pin == nil then
			t.tackle_t = nil
			if T.upright(t) and st == "watch" and not F.clinched(t) then
				F.respond(t)
			end
		end
		if t.beg_until and now >= t.beg_until then
			t.beg_until = nil
			if st == "watch" and T.upright(t) and not F.clinched(t) and not fighting(t.handle) then
				W.walk_off(t, 2, t.sore_head == true or t.ko_frac > 0.6)
			end
		end
		if t.hurt_t and st == "watch" then
			calm(t)
		end
	end

	local ped = U.ped
	function U.ped(t: { [string]: any })
		ped(t)
		if S.tracked[t.handle] == t then
			after(t)
		end
	end

	local due = T.due
	function T.due(h: string, t: { [string]: any }, slot: number): boolean
		return due(h, t, slot) or t.pin ~= nil or t.tackle_t ~= nil or S.now - t.last_punch < 3.5
	end
end

-------------------------------------------------------------------------------------------------
-- Getting up (v7.6.4). In a fight people passed out, wobbled or were knocked over again while they were still getting
-- up, or the moment they stood: the game's animation broke off in the middle. Now they finish getting up first,
-- whatever happens to them, and find their feet before anything on a timer takes them down again.
-------------------------------------------------------------------------------------------------
local function feet(ctx)
	local cfg, S, N, T = ctx.cfg, ctx.S, ctx.N, ctx.T
	local W, F, U = ctx.W, ctx.F, ctx.U
	local call, log, chance, rand_range = ctx.call, ctx.log, ctx.chance, ctx.rand_range
	local FIGHT = { watch = true, rocked = true, daze = true }

	-- Is an animation of the game going on with the two of you: a hold, theirs or yours, or a takedown from behind?
	function F.paired(t: { [string]: any }): boolean
		if t.pair_t == S.now then
			return t.pair
		end
		t.pair_t, t.pair = S.now, false
		local p, h = S.player, t.handle
		if p == nil or S.in_vehicle or not (F.grabbing() or S.weapon_cls == "blade" or S.now - S.melee_t < 3) or N.dist(h) > 2.6 then
			return false
		end
		t.pair = (N.flag("PED::GET_PED_IS_BEING_GRAPPLED", h) and N.flag("PED::GET_PED_IS_GRAPPLING", p))
			or (N.flag("PED::GET_PED_IS_GRAPPLING", h) and N.flag("PED::GET_PED_IS_BEING_GRAPPLED", p))
			or N.flag("PED::IS_PED_BEING_STEALTH_KILLED", h)
		return t.pair
	end

	-- getting up, and not lying flat any more: from here on it shows
	local function rising(h: string): boolean
		return N.getting_up(h) and not (F.lying(h))
	end

	-- t.feet: since when they've been standing; 0 while they're down or getting up; nil when they never were
	local function look(t: { [string]: any })
		local now = S.now
		if now < (t.feet_next or 0) then
			return
		end
		t.feet_next = now + 0.1
		if T.upright(t) and not T.on_ground(t) then
			if t.feet == 0 then
				t.feet = now
				t.next_lurch = math.max(t.next_lurch or 0, now + rand_range(2.0, 3.5))
				t.sore_lurch = math.max(t.sore_lurch or 0, now + rand_range(3.0, 6.0))
				t.next_fall = math.max(t.next_fall or 0, now + rand_range(6.0, 11.0))
			end
		elseif t.feet ~= 0 and (N.getting_up(t.handle) or T.on_ground(t)) then
			t.feet = 0 -- (a wobble isn't a fall)
		end
	end

	-- on their feet for that many seconds, without a fall in between?
	function F.settled(t: { [string]: any }, s: number): boolean
		return t.feet == nil or (t.feet > 0 and S.now - t.feet >= s)
	end

	-- in the middle of a punch, a stab or a grab of their own?
	function N.striking(h: string): boolean
		local ok, r = call("PED::IS_PED_PERFORMING_MELEE_ACTION", "h,i32,u32->b", h, 0, 0)
		return ok and r == true
	end

	-- Stumbles on a timer: not in their first seconds back on their feet, and not in the middle of their own punch.
	local footing = W.footing
	function W.footing(t: { [string]: any }): (boolean, boolean)
		look(t)
		local up, steady = footing(t)
		if steady then
			local late = S.now - math.min(t.next_lurch or math.huge, t.next_fall or math.huge)
			if not F.settled(t, 1.2) or (late >= 0 and late < 1.5 and S.now - t.last_punch < 20 and N.striking(t.handle)) then
				steady = false
			end
		end
		return up, steady
	end

	-- What runs out and ends with a fall waits until they've stood for a moment (8 s at most).
	for st, s in { rocked = 1.2, daze = 3.0, buckle = 1.0, stun = 1.0, head = 1.5, dying = 0 } do
		local tick, key = U.TICK[st], if st == "dying" then "dying_end" else "end_t"
		U.TICK[st] = function(t: { [string]: any })
			look(t)
			local now = S.now
			local up = t.feet == 0 and N.getting_up(t.handle)
			if up then
				t.ground_since = -1
			end
			if st == "daze" and not t.fatal and now - t.last_punch < 6 then
				-- in the middle of the fight: nobody passes out by themselves
				t.end_t = math.max(t.end_t, t.last_punch + 6)
				t.next_fall = math.max(t.next_fall, t.last_punch + 5)
			end
			if not up and (st == "dying" or F.settled(t, s)) then
				t.wait_t = nil
			elseif now >= t[key] - 0.1 then
				t.wait_t = t.wait_t or now
				if now - t.wait_t < 8 then
					t[key] = now + 0.2
				end
			end
			tick(t)
		end
	end

	-- Knocked out on the way up: they come to their feet, sway, and then they go down. One more punch does it at once.
	-- Knocked out in your arms: when the blow is over; and when the game choked them out, once it has laid them down.
	local start_ko, ko_fx = W.start_ko, F.ko_fx
	local put_off = -1
	function W.start_ko(t: { [string]: any }, cause: string, why: string, dies: boolean?)
		if (cause == "fist" or cause == "bat") and not t.mount and not t.mount_ko
			and (F.paired(t) or (FIGHT[t.state] and not t.game_ko and rising(t.handle))) then
			t.due = t.due or { t0 = S.now }
			t.due.cause, t.due.why, t.due.dies = cause, why, dies or t.due.dies
			t.due.pair = t.due.pair or F.paired(t)
			put_off = S.now
			return
		end
		t.due, t.feet = nil, 0
		start_ko(t, cause, why, dies)
	end

	function F.ko_fx()
		if put_off ~= S.now then
			ko_fx()
		end
	end

	local function late(t: { [string]: any })
		local d, now = t.due, S.now
		if (not FIGHT[t.state] and not d.pair) or t.mount or t.state == "ko" then
			t.due = nil
			return
		end
		if F.paired(t) then
			d.pair = true
			if now < d.t0 + (if t.game_ko then 5 else 0.6) then
				return
			end
		elseif not d.pair then
			if d.at == nil and T.upright(t) then
				d.at = now + rand_range(0.4, 0.9)
			end
			if now < (d.at or d.t0 + 4) then
				return
			end
		end
		t.due, t.feet, t.let_go = nil, 0, true
		t.hard_fall = cfg.hard_fall and not d.pair and chance(0.4)
		start_ko(t, d.cause, d.why, d.dies)
		ko_fx()
	end

	-- The last word: in a fight nothing but a bullet or a death makes someone fall who's on the way up. And what the
	-- game does with the two of you, a hold, a takedown, a stab, it finishes too.
	local ragdoll, told = N.ragdoll, 0
	function N.ragdoll(h: string, kind: number, min_ms: number, max_ms: number, preset: number?): boolean
		local t = S.tracked[h]
		if t ~= nil and (not t.let_go or t.game_ko) and not t.mount_ko and S.now - S.shot_t > 0.3
			and (t.stab ~= nil or F.paired(t)) and not N.is_ragdoll(h) then
			return false
		elseif t ~= nil and rising(h) then
			if FIGHT[t.state] and not t.let_go and S.now - S.shot_t > 0.7 then
				return false
			elseif cfg.log_hits and told < 20 then
				told += 1
				log(string.format("went limp while getting up (%s)", if t.kind ~= "" then t.state .. ", " .. t.kind else t.state))
			end
		end
		return ragdoll(h, kind, min_ms, max_ms, preset)
	end

	local ped = U.ped
	function U.ped(t: { [string]: any })
		if FIGHT[t.state] and (S.now - t.last_punch < 15 or t.feet == 0) then
			look(t)
		end
		ped(t)
		if t.due ~= nil and S.tracked[t.handle] == t then
			late(t)
		end
	end

	local due = T.due
	function T.due(h: string, t: { [string]: any }, slot: number): boolean
		return due(h, t, slot) or t.due ~= nil
	end
end

-------------------------------------------------------------------------------------------------
-- Knives and holds (v7.6.4). A stab, a grab or a takedown is one animation for the two of you. The mod threw people
-- off their feet with every stab, and had them drop dead or lie down in the middle of a hold: it pulled you apart.
-- Now the blood and the scream come at once, and what the stab does to them when your arm is back.
-------------------------------------------------------------------------------------------------
local function knives(ctx)
	local cfg, S, N, T, B = ctx.cfg, ctx.S, ctx.N, ctx.T, ctx.B
	local W, F, H, U = ctx.W, ctx.F, ctx.H, ctx.U
	local log = ctx.log
	local DOWN = { ko = true, downed = true, car = true }
	local told = 0

	local function lies(t: { [string]: any }): boolean
		return (DOWN[t.state] == true or (t.state == "fade" and t.phase == "lie")) and not (F.paired(t) and not N.is_ragdoll(t.handle))
	end

	-- Whoever dies in a hold dies when it's over, or a moment later. A bullet doesn't wait, nor does a car.
	local collapse = W.collapse
	function W.collapse(t: { [string]: any }, push: number, why: string, tx: number?, ty: number?, quiet: boolean?)
		if not t.end_now then
			if t.last ~= nil then
				return
			elseif F.paired(t) and S.now - S.shot_t > 0.3 and S.now >= t.free_until and not N.is_ragdoll(t.handle) then
				t.last = { t0 = S.now, push = push, why = why, x = tx, y = ty, quiet = quiet }
				return
			end
		end
		collapse(t, push, why, tx, ty, quiet)
	end

	local function finish(t: { [string]: any })
		local e = t.last
		if not F.paired(t) or S.now - e.t0 > (if S.weapon_cls == "blade" then 4 else 1.2) then
			t.end_now = true
			W.collapse(t, e.push, e.why, e.x, e.y, e.quiet)
		end
	end

	-- the worst of several stabs decides
	local function weight(hit: { [string]: any }): number
		return if hit.takedown then 5 elseif hit.heart or hit.artery then 4 elseif hit.zone == "head" or hit.zone == "neck" then 3
			elseif hit.zone == "arm" or hit.zone == "leg" then 1 else 2
	end

	local function keep(t: { [string]: any }, hit: { [string]: any })
		B.on_hit(t, hit)
		N.voice(t, "scream", 0.4)
		local s = t.stab
		if s == nil then
			s = { t0 = S.now, n = 0, hit = hit }
			t.stab = s
		elseif weight(hit) >= weight(s.hit) then
			s.hit = hit
		end
		s.n += 1
		s.t1 = S.now
		S.last_event = "stabbed (" .. hit.zone .. ")"
	end

	local on_hit = B.on_hit
	function B.on_hit(t: { [string]: any }, hit: { [string]: any })
		if hit.bled then
			return -- it bleeds already
		end
		hit.bled = hit.cls == "blade"
		on_hit(t, hit)
	end

	-- A takedown of yours can come without your name on it: the game cuts their health, and the last blow is long over.
	local read = H.read
	function H.read(t: { [string]: any }, raw: number): { [string]: any }
		local hit = read(t, raw)
		if hit.crit and hit.cls == "other" and not hit.by_player and S.weapon_cls ~= "gun" and not S.in_vehicle
			and S.now - S.shot_t > 3 and N.dist(t.handle) < 3 and (S.weapon_cls == "blade" or S.now - S.melee_t < 4 or F.paired(t)) then
			hit.cls, hit.by_player, hit.melee, hit.takedown = S.weapon_cls, true, true, true
			hit.raw = math.floor(T.real_max(t) * 0.2)
			hit.dmg = hit.raw
			hit.how ..= ", your takedown"
		end
		return hit
	end

	for st, was in U.HIT do
		U.HIT[st] = function(t: { [string]: any }, hit: { [string]: any }, hp: number)
			if hit.cls ~= "blade" then
				t.stab = nil -- whatever hit them now decides
				was(t, hit, hp)
			elseif hit.late or lies(t) or not hit.by_player then
				t.stab_now = true
				was(t, hit, hp)
				t.stab_now = nil
			else
				keep(t, hit)
			end
		end
	end
	U.watch_hit = U.HIT.watch

	-- in a hold: it hurts, and you stay together; a deadly one shows when the hold is over
	local hold_hit = F.hold_hit
	function F.hold_hit(t: { [string]: any }, hit: { [string]: any }, hp: number)
		if hit.cls ~= "blade" then
			t.end_now = hit.cls == "gun" or hit.cls == "other" -- a bullet doesn't wait, whoever fired it
			hold_hit(t, hit, hp)
			t.end_now = false
		elseif hit.takedown or hp - t.buffer <= 0 or hit.zone == "head" or hit.zone == "neck" then
			keep(t, hit)
			t.stab.dead = t.stab.dead or S.now
		else
			B.on_hit(t, hit)
			N.voice(t, "scream", 0.6)
			W.worsen(t, hit)
			S.last_event = "stabbed in a hold (" .. hit.zone .. ")"
		end
	end

	-- the arm is back, or the hold over: now it shows
	local function strike(t: { [string]: any })
		local s, now = t.stab, S.now
		local hp = N.health(t.handle)
		if hp == nil then
			return
		end
		local hit = s.hit
		if hit.takedown or hp - t.buffer <= 0 then
			s.dead = s.dead or now
		end
		local pair = F.paired(t)
		s.pair = s.pair or pair
		if pair then
			if s.dead == nil or now - s.dead < 4 then
				return
			end
		elseif hit.takedown and not s.pair then
			-- the game didn't say that it's one: as long as you're at it
			if now - s.t1 < 1.5 or (now - s.t1 < 4 and S.player ~= nil and N.striking(S.player)) then
				return
			end
		elseif now - s.t1 < 0.55 and now - (s.dead or now) < 1.0 then
			return -- (stabbed on and on: at the latest a second after the deadly one)
		end
		t.stab = nil
		hit.late, hit.down = true, T.on_ground(t)
		if cfg.log_hits and told < 30 then
			told += 1
			log(string.format("knife: %d stabs, %s after %.1f s%s%s", s.n, if s.dead then "deadly" else "wounded", now - s.t0,
				if s.pair then ", in a hold" else "", if hit.takedown then ", a takedown" else ""))
		end
		if hit.takedown and (hit.bone == nil or hit.bone == 0) and F.game_out(t) then
			F.game_ko(t) -- choked out, not stabbed
		elseif hit.takedown or (s.dead and (pair or hit.down)) then
			t.end_now = true
			W.collapse(t, 0, "stabbed to death")
		elseif s.dead and hp - t.buffer > 0 then
			W.start_dying(t, hit.bone, "stagger", now + ctx.rand_range(2, 5)) -- the throat
		else
			local f = U.HIT[t.state]
			if f ~= nil then
				f(t, hit, hp)
			end
		end
	end

	-- no jolt off their feet after a stab: the game's own flinch has played by then
	local flinch = W.flinch
	function W.flinch(t: { [string]: any }, damage: number, sure: boolean?)
		if not t.stab_now then
			flinch(t, damage, sure)
			return
		end
		N.voice(t, "hit")
		if cfg.wounded_walk and T.real(t) < T.real_max(t) * 0.5 then
			N.injured_walk(t.handle, true, 0.6)
		end
		S.last_event = "stabbed"
	end

	-- until then everything else waits
	for st, tick in U.TICK do
		if not DOWN[st] then
			U.TICK[st] = function(t: { [string]: any })
				if t.last == nil and (t.stab == nil or lies(t)) then
					tick(t)
				end
			end
		end
	end
	local worn = U.worn
	function U.worn(t: { [string]: any }): boolean
		return t.stab == nil and worn(t)
	end

	-- someone who's to lie down while the game holds them: it lays them down itself, or lets go of them
	local keep_down = W.keep_down
	function W.keep_down(t: { [string]: any }): boolean
		if not t.mount_ko and F.paired(t) and not N.is_ragdoll(t.handle) then
			t.end_t = math.max(t.end_t, S.now + 1)
			t.down_check, t.down_miss = S.now + 0.1, 0
			return true
		end
		return keep_down(t)
	end

	-- With a knife in your hand the game's own rules count for people near you: its takedowns kill.
	local rules = F.rules
	function F.rules(t: { [string]: any })
		if S.weapon_cls == "blade" and not S.in_vehicle and N.dist(t.handle) < (if t.near then 9 else 6) then
			t.rule_next, t.near = S.now + 0.3, true
			T.flag_off(t, "crit")
			T.flag_off(t, "knockout")
			T.flag_off(t, "finisher")
		else
			rules(t)
		end
	end

	local ped = U.ped
	function U.ped(t: { [string]: any })
		ped(t)
		if S.tracked[t.handle] ~= t then
			return
		elseif t.last ~= nil then
			finish(t)
		elseif t.stab ~= nil then
			strike(t)
		end
	end

	local due = T.due
	function T.due(h: string, t: { [string]: any }, slot: number): boolean
		return due(h, t, slot) or t.stab ~= nil or t.last ~= nil
	end
end

-------------------------------------------------------------------------------------------------
-- A shotgun's pellets land all over someone, and the game names one of the bones they hit: half of the time a leg.
-- From up close, where you aim counts (v7.6.3). At the head it's a shot to the head. At the body it does the damage of
-- a shot to the body, and someone on the ground can die of it (an arm or a leg would have spared them), the likelier
-- the closer you are.
-------------------------------------------------------------------------------------------------
local function shotgun(ctx)
	local S, K, N, H, W, Scan = ctx.S, ctx.K, ctx.N, ctx.H, ctx.W, ctx.Scan
	local ray, shot = { 0, 0, 0, 0, 0, 0 }, { 0, 0, 0, 0, 0, 0 }
	local seen, started = -9, -9

	-- where you aim, every update; the shot's own is the one just before it (the recoil lifts the view)
	function Scan.aimed(cx: number, cy: number, cz: number, fx: number, fy: number, fz: number)
		if S.gun ~= 4 or S.weapon_cls ~= "gun" then
			return
		end
		if S.shot_t == S.now and S.now - started > 0.25 and S.now - seen < 0.3 then
			table.move(ray, 1, 6, 1, shot)
			started = S.now
		end
		ray[1], ray[2], ray[3], ray[4], ray[5], ray[6] = cx, cy, cz, fx, fy, fz
		seen = S.now
	end

	-- how far from this bone the shot went by (squared)
	local function off(h: string, bone: number, up: number): number
		local ok, x, y, z = N.bone_pos(h, bone)
		if not ok then
			return 9
		end
		local dx, dy, dz = x - shot[1], y - shot[2], z + up - shot[3]
		local along = dx * shot[4] + dy * shot[5] + dz * shot[6]
		return if along > 0 then dx * dx + dy * dy + dz * dz - along * along else 9
	end

	local read = H.read
	function H.read(t: { [string]: any }, raw: number): { [string]: any }
		local hit = read(t, raw)
		local mine = hit.gun == 4 and hit.cls == "gun" and not hit.void and not hit.blast
		t.pellets = if mine then hit else nil
		if mine and hit.raw >= 40 and hit.zone ~= "head" and S.now - started < 0.5 and N.dist(t.handle) < 20 then
			local head = off(t.handle, K.HEAD_BONE, 0.08)
			local chest, hips = off(t.handle, K.CHEST, 0), off(t.handle, K.PELVIS, 0)
			local body = math.min(chest, hips)
			if head < 0.055 and head < body then
				hit.zone, hit.how = "head", "aimed at the head"
			elseif body < 0.08 and (hit.zone == "leg" or hit.zone == "arm") then
				hit.trunk = if chest < hips then "chest" else "belly"
				if hit.down or t.state == "downed" or t.state == "ko" then
					hit.how = "aimed at the body, not the " .. hit.zone
					hit.zone, hit.bone = hit.trunk, if chest < hips then K.CHEST else K.PELVIS
				end
			end
		end
		return hit
	end

	local scale = H.scale
	function H.scale(t: { [string]: any }, hit: { [string]: any }, hp: number): number
		local zone = hit.zone
		hit.zone = hit.trunk or zone
		local left = scale(t, hit, hp)
		hit.zone = zone -- someone standing still goes down with their leg
		return left
	end

	local ends = W.body_ends
	function W.body_ends(t: { [string]: any }, p: number): boolean
		local hit = t.pellets
		return ends(t, if hit then p * hit.wm.body * math.clamp(hit.raw / 100, 0.6, 2.0) else p)
	end
end

-------------------------------------------------------------------------------------------------
-- Now and then the game doesn't let someone die (a mission needs them, or they're in a scene). The mod took them for
-- a body then: nobody looked at them any more, and they kept our hidden health, so nothing could kill them (v7.6.4).
-- They get it once more, and whoever still lives after that is an ordinary person again.
-------------------------------------------------------------------------------------------------
local function undead(ctx)
	local S, N, T, B = ctx.S, ctx.N, ctx.T, ctx.B
	local tick = B.corpse_tick
	function B.corpse_tick(c: { [string]: any })
		local h, age = c.handle, S.now - c.died_t
		if age < 0.5 or N.is_dead(h) then
			c.lives = nil
			return tick(c)
		end
		c.lives = c.lives or S.now
		if c.killed and age < 4 and not c.again then
			c.again = true
			N.set_health(h, 0)
		elseif S.now - c.lives > 1.5 then
			local hp, mx = N.health(h), N.max_health(h)
			if hp ~= nil and mx ~= nil and hp > 0 then
				hp, mx = T.unhide(h, hp, mx)
			end
			if ctx.cfg.log_hits then
				ctx.log(string.format("the game kept someone alive: health %s of %s, the mod looks after them again", tostring(hp),
					tostring(mx)))
			end
			c.until_t = 0
		end
	end
end

function Compat.install(ctx)
	finder(ctx)
	fading(ctx)
	brawl(ctx)
	feet(ctx)
	knives(ctx)
	shotgun(ctx)
	undead(ctx)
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
