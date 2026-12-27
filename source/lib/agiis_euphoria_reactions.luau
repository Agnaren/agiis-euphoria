-- Agii's Euphoria by Agnar. Loaded by scripts/agiis_euphoria.luau, never as a standalone script.
local Reactions = { version = "7.8.0" }

-- No per-game state at module scope. A reload binds fresh state and helpers.
function Reactions.install(ctx)
	local storage = ctx.storage
	local vector_ok = ctx.vector_ok
	local K, S, C, cfg = ctx.K, ctx.S, ctx.C, ctx.cfg
	local N, P, T, H, W, Fx, B, F, Car = ctx.N, ctx.P, ctx.T, ctx.H, ctx.W, ctx.Fx, ctx.B, ctx.F, ctx.Car
	local U, Scan, Pn, M, Rx, Wp, Fl, Rl, Nl = ctx.U, ctx.Scan, ctx.Pn, ctx.M, ctx.Rx, ctx.Wp, ctx.Fl, ctx.Rl, ctx.Nl
	local BONE_ZONE, PACKS, WEAPON_CLASS, ZERO_HANDLE = ctx.BONE_ZONE, ctx.PACKS, ctx.WEAPON_CLASS, ctx.ZERO_HANDLE
	local log, log_once, call, valid, to_i32 = ctx.log, ctx.log_once, ctx.call, ctx.valid, ctx.to_i32
	local normalize, norm3, rotate, lerp = ctx.normalize, ctx.norm3, ctx.rotate, ctx.lerp
	local pick, chance, rand, rand_int, rand_range = ctx.pick, ctx.chance, ctx.rand, ctx.rand_int, ctx.rand_range

	-- Use game time so a gesture follows slow motion and holds its pose on pause.
	local function ease(p: number): number
		p = math.clamp(p, 0, 1)
		return p * p * (3 - 2 * p)
	end

	-------------------------------------------------------------------------------------------------
	-- The game's one-hit rules (v7.5.6). To the game some hits are "critical": whatever health is left,
	-- it's cut to a third, and its headshots kill on the spot, so the mod never got to show anything.
	-- Punches have their own: one of them knocks anyone out. Each person has switches against that. They
	-- are on while the mod watches someone, and back the way they were when it lets go.
	-------------------------------------------------------------------------------------------------
	T.FLAG = { crit = 209, knockout = 242, finisher = 272 }
	T.flag_ok = {} :: { [string]: boolean } -- does the game keep the switch? (looked at once)
	T.crits = 0 -- critical hits that came through all the same

	function T.flag_on(t: { [string]: any }, name: string)
		local list = t.flags
		if list == nil then
			list = {}
			t.flags = list
		end
		if list[name] ~= nil or T.flag_ok[name] == false then
			return
		end
		local h, id = t.handle, T.FLAG[name]
		local ok, was = call("PED::GET_PED_CONFIG_FLAG", "h,i32->b", h, id)
		if not ok or type(was) ~= "boolean" then
			return
		end
		list[name] = was
		if was then
			return
		end
		call("PED::SET_PED_CONFIG_FLAG", "h,i32,b->", h, id, true)
		if T.flag_ok[name] == nil then
			local okr, now = call("PED::GET_PED_CONFIG_FLAG", "h,i32->b", h, id)
			T.flag_ok[name] = okr and now == true
			log(string.format("the game's %s: %s", if name == "crit" then "critical hits" else "one-punch " .. name .. "s",
				if T.flag_ok[name] then "switched off for people the mod watches" else "the switch doesn't stay on here"))
		end
	end

	function T.flag_off(t: { [string]: any }, name: string)
		local list = t.flags
		if list == nil or list[name] == nil then
			return
		end
		if list[name] == false then
			call("PED::SET_PED_CONFIG_FLAG", "h,i32,b->", t.handle, T.FLAG[name], false)
		end
		list[name] = nil
	end

	-- everything back the way the game had it (they're let go alive)
	function T.flags_off(t: { [string]: any })
		for name in T.FLAG do
			T.flag_off(t, name)
		end
		F.calm(t)
	end

	-------------------------------------------------------------------------------------------------
	-- The game's own knockout (v7.5.7). To the game someone is out cold when a punch takes them to a third of
	-- their maximum health: that's its yellow marker. With the hidden health on top no punch ever got there.
	-- So for the last punch the hidden part shrinks to where that line is. What they really have left, the
	-- number the mod goes by, stays the same.
	-------------------------------------------------------------------------------------------------
	T.line_ok = nil :: boolean? -- has the game made a knockout of a last punch?
	T.line_miss = 0

	function T.lower(t: { [string]: any }, rubber: boolean?): boolean
		local h = t.handle
		if t.low or (T.line_ok == false and not rubber) or t.buffer < 1000 then
			return t.low == true
		end
		local hp = N.health(h)
		if hp ~= t.last_hp or not T.check_health(t, hp) then
			return false
		end
		local to = math.floor(t.owned_max / 3) + 2
		if to >= hp or t.buffer - (hp - to) < 20 then
			return false
		end
		N.set_health(h, to)
		t.last_hp = N.health(h) or hp
		t.buffer -= hp - t.last_hp
		t.low = N.near(t.last_hp, to) or nil
		return t.low == true
	end

	-- the game took them there itself, with one blow, and it stands
	function T.sunk(t: { [string]: any }, lost: number)
		t.buffer = math.max(1, t.buffer - lost)
		t.low = true
	end

	-- "Better fist fights: Off" is the game's own fight: whoever you punch or grab has no hidden health for as
	-- long as it goes on, so punches, holds and knockouts do what they do without the mod.
	function T.strip(t: { [string]: any })
		local h = t.handle
		local hp = N.health(h)
		if t.bare or not T.check_health(t, hp) then
			return
		end
		local real = math.min(hp - t.buffer, t.base_max)
		if real <= 0 then
			return
		end
		if F.game_out(t) then
			real = math.min(real, math.floor(t.base_max / 3)) -- where the game leaves them after a knockout
		end
		if t.owned_max ~= t.base_max then
			local undone = T.reset_max(t)
			local now = N.health(h)
			if undone and t.max_pending then
				t.max_pending = false -- their maximum can't be taken down: all stays as it was
				return
			elseif not undone or not (N.near(now, hp) or N.near(now, math.min(hp, t.base_max))) then
				T.again(t)
				return
			end
		end
		N.set_health(h, real)
		t.buffer, t.extra = 0, 0
		t.last_hp = N.health(h) or real
		t.bare, t.low, t.buf_retry_t = true, nil, -1
	end

	-- the fight is over, or you draw a weapon: the hidden health goes back on
	function T.clothe(t: { [string]: any })
		t.bare, t.buf_tries = nil, 0
		if t.buf_want > 0 then
			T.apply_buffer(t)
		end
	end

	-- back up: the fight stopped, you drew a gun, or they came round
	function T.raise(t: { [string]: any })
		local h = t.handle
		local hp = N.health(h)
		if not t.low or not T.check_health(t, hp) or hp <= 0 then
			return
		end
		local to = hp + math.max(0, t.owned_max - t.base_max - t.extra - t.buffer)
		N.set_health(h, to)
		t.last_hp = N.health(h) or hp
		t.buffer += t.last_hp - hp
		t.low = nil
	end

	-------------------------------------------------------------------------------------------------
	-- What ends it. The mod decides how people live through a shot, so it also has to say when they
	-- don't any more: each one makes the end likelier, and none of it goes on forever.
	-------------------------------------------------------------------------------------------------
	-- counts a shot to the head; false when it wasn't one, or only the second half of the last
	function W.head_shot(t: { [string]: any }, hit: { [string]: any }): boolean
		if hit.cls ~= "gun" or (hit.zone ~= "head" and hit.zone ~= "neck") or S.now - t.hs_t < 0.05 then
			return false
		end
		t.hs += 1
		t.hs_t = S.now
		return true
	end

	-- Does headshot number n kill? The first: Instant death and the gun's Headshot decide; lying there or
	-- out cold most die of it. From then on it gets much likelier, up to Headshots to kill.
	function W.head_ends(n: number, wm: { [string]: number }?, lying: boolean): boolean
		local most = math.max(1, math.floor(cfg.head_max + 0.5))
		if not cfg.head_survive or n >= most then
			return true
		end
		local p = Wp.head_kills(wm or Wp.ONE)
		if lying then
			p = math.max(p, 0.75, cfg.downed_finish * 5)
		end
		return chance(math.max(p, (math.max(0, n - 1) / (most - 1)) ^ 0.3))
	end

	-- a shot to the body of someone who is down: p for the first, more for every next one, the 6th at the latest
	function W.body_ends(t: { [string]: any }, p: number): boolean
		t.gs += 1
		return t.gs >= 6 or chance(p * (0.5 + 0.5 * t.gs))
	end

	-------------------------------------------------------------------------------------------------
	-- Wounds, deaths and how people move
	-------------------------------------------------------------------------------------------------
	function W.slowmo()
		if not cfg.slowmo_kills or M.paused then
			return
		end
		call("MISC::SET_TIME_SCALE", "f32->", math.clamp(cfg.slowmo_scale, 0.1, 1.0))
		S.slowmo_until = S.real + cfg.slowmo_s
	end

	-- The ped dies: limp, heavy, kept down. push_mult scales Death push; tx/ty pick another push
	-- direction (the car), else the hit direction is used. quiet: no death sound.
	function W.collapse(t: { [string]: any }, push_mult: number, why: string, tx: number?, ty: number?, quiet: boolean?)
		local h = t.handle
		local down = T.on_ground(t)
		t.let_go = true
		Fx.stop(t)
		N.ragdoll(h, K.RELAX, 4000, 8000)
		call("PED::_BLOCK_PED_GETUP_FOR_TIME", "h,i32->", h, 15000)
		N.injured_walk(h, false, 0.0)
		N.move_rate(h, 1.0)
		if t.drunk then
			t.drunk = false
			N.drunk(h, false, 0)
		end
		N.set_max_health(h, t.base_max)
		N.set_health(h, 0)
		call("PED::SET_CORPSE_RAGDOLL_FRICTION", "h,f32->", h, cfg.corpse_grip)
		B.laid(h, down, t.free_until)

		local max_h, max_up = P.caps(down)
		local f = if down then 0 else cfg.death_force * push_mult * t.mult
		local dx, dy = t.dir_x, t.dir_y
		if tx ~= nil and ty ~= nil then
			dx, dy = tx, ty
		end
		P.queue(h, dx * f, dy * f, 0.0, max_h, max_up, K.DEATH_CLAMP_S)

		-- one pool under a body with real wounds (beatings leave none)
		if t.heavy or t.bleed_fast + t.bleed_slow > 0.003 then
			B.pool_for(t, true)
		end
		if cfg.blood_on and t.heavy then
			B.pack(h, cfg.pack_big, cfg.blood_amount)
		end
		if not quiet then
			N.sound(h, "death")
		end
		W.slowmo()
		U.count_kill(h, t.by_player, t.head_kill)
		if down then
			S.stats.ground += 1
		end
		S.last_event = why .. (if down then " (on the ground)" else "")
		if cfg.log_hits then
			log("collapse: " .. S.last_event)
		end
		t.buffer = 0
		B.add_corpse(t)
		T.forget(t, false)
	end

	-- Hands and head (IK). They have to be set every tick, and do nothing while a ped is a ragdoll or
	-- getting up (callers check T.upright first: an arm reaching for a wound while they get up looks broken).
	function W.ik(h: string, part: number, x: number, y: number, z: number)
		if not vector_ok(x, y, z) then
			return
		end
		local ok = call("PED::SET_IK_TARGET", "h,i32,h,i32,v3,i32,i32,i32->", h, part, ZERO_HANDLE, -1, x, y, z, 0, 250,
			250)
		if not ok then
			log_once("ik", "IK call failed; hands and heads stay where the animation puts them")
		end
	end

	function W.wound_point(t: { [string]: any }): (boolean, number, number, number)
		if t.wound_tag ~= nil then
			-- A standing person can't reach their shin or foot without
			-- bending over. Hold the upper thigh on that side instead.
			if t.state ~= "downed" and BONE_ZONE[t.wound_tag] == "leg" then
				return N.offset(t.handle, if t.wound_arm == K.IK_RIGHT then 0.14 else -0.14, 0.12, -0.16)
			end
			local ok, x, y, z = N.bone_pos(t.handle, t.wound_tag)
			if ok then
				local okp, px, py, pz = N.coords(t.handle)
				-- reject a bone position that is clearly off the body
				if okp and math.abs(x - px) < 1.0 and math.abs(y - py) < 1.0 and math.abs(z - pz) < 1.2 then
					return true, x, y, z
				end
			end
		end
		-- unknown bone: the belly, a little to the side of the holding arm
		local side = if t.wound_arm == K.IK_RIGHT then 0.06 else -0.06
		return N.offset(t.handle, side, 0.16, 0.05)
	end

	function W.head_point(t: { [string]: any }): (boolean, number, number, number)
		local tag = if t.wound_tag ~= nil and BONE_ZONE[t.wound_tag] == "head" then t.wound_tag else K.HEAD_BONE
		local ok, x, y, z = N.bone_pos(t.handle, tag)
		local okp, px, py, pz = N.coords(t.handle)
		if ok and okp and math.abs(x - px) < 0.8 and math.abs(y - py) < 0.8 and z > pz then
			return true, x, y, z
		end
		return N.offset(t.handle, 0.0, 0.05, 0.62)
	end

	function W.choose_arm(t: { [string]: any })
		t.wound_arm = if rand() < 0.5 then K.IK_RIGHT else K.IK_LEFT
		local bone = t.wound_tag
		-- A hand can't reach for itself. An injured arm can already be
		-- across the chest when we first see it, so use its actual side.
		if bone == K.L_HAND or bone == K.L_FOREARM or bone == K.L_UPPERARM then
			t.wound_arm = K.IK_RIGHT
			return
		elseif bone == K.R_HAND or bone == K.R_FOREARM or bone == K.R_UPPERARM then
			t.wound_arm = K.IK_LEFT
			return
		elseif bone == nil then
			return
		end
		local ok, wx, wy = N.bone_pos(t.handle, t.wound_tag)
		local okp, px, py = N.coords(t.handle)
		if not ok or not okp then
			return
		end
		local fx, fy = N.forward(t.handle)
		local rx, ry = fy, -fx -- right-hand side of the ped
		local lat = (wx - px) * rx + (wy - py) * ry
		if math.abs(lat) > 0.3 and BONE_ZONE[bone] ~= "leg" then
			-- far to one side (an arm or the flank): the other hand reaches across
			t.wound_arm = if lat > 0 then K.IK_LEFT else K.IK_RIGHT
		else
			t.wound_arm = if lat >= 0 then K.IK_RIGHT else K.IK_LEFT
		end
	end

	-- Follow the moving body at both ends. Ease the hand out from the
	-- wound before lifting it, hold at eye level, then trace the arc back.
	function W.face_point(t: { [string]: any }): (boolean, number, number, number)
		local side = if t.wound_arm == K.IK_RIGHT then 0.12 else -0.12
		local ok, x, y, z = N.offset(t.handle, side, 0.38, 0.5)
		if not ok then return W.wound_point(t) end
		local finish = math.min(t.phase_end, if t.state == "dying" then t.dying_end else t.end_t)
		local p = ease(math.min((S.now - t.phase_t) / 0.45, (finish - S.now) / 0.38))
		if p < 1 then
			local found, wx, wy, wz = W.wound_point(t)
			if found then
				return true, lerp(wx, x, p), lerp(wy, y, p), lerp(wz, z, p * p)
			end
		end
		return true, x, y, z
	end

	-- A hand on a head wound is the game's own animation: its hurt walkers have a set for it, "hold
	-- injury, head". The hand goes up (intro), stays there (loop) and comes down again (outro). It moves
	-- the upper body only and runs beside their task, so they keep walking, turning and swaying under it.
	-- VISE plays it. Without that, or until a set is in memory, W.hands steers the hand itself.
	local CLASP = "gameplay@locomotion@male_generic@injured@standing@generic@hold_injury@head@var0"
	W.CLASPS = { -- seconds the hand needs up and down again
		{ dict = CLASP .. "1", up = 1.5, down = 3.2, hand = "" },
		{ dict = CLASP .. "2", up = 1.333, down = 3.567, hand = "" },
		{ dict = CLASP .. "3", up = 1.5, down = 3.2, hand = "" },
		{ dict = CLASP .. "4", up = 1.333, down = 3.567, hand = "" },
	}
	W.clasp_fails = 0

	function W.can_clasp(t: { [string]: any }): boolean
		return ctx.anim ~= nil and W.clasp_fails < 3 and not t.clasp_no
	end

	-- any set, but not the gun hand of someone armed once we have seen which hand a set uses
	local function clasp_set(t: { [string]: any })
		local okw, w = call("WEAPON::GET_SELECTED_PED_WEAPON", "h->u32", t.handle)
		local armed = okw and type(w) == "number" and w ~= 0 and WEAPON_CLASS[w] ~= "fist"
		local list = {}
		for _, set in W.CLASPS do
			if not armed or set.hand ~= "right" then
				table.insert(list, set)
			end
		end
		return list[rand_int(1, #list)] or W.CLASPS[1]
	end

	-- ask for the animation early: it has to be read from disk before the hand can go up
	function W.clasp_ready(t: { [string]: any })
		t.clasp_set = t.clasp_set or clasp_set(t)
		pcall(ctx.anim.request_dict, t.clasp_set.dict)
	end

	function W.clasp_play(t: { [string]: any }, clip: string, seconds: number): boolean
		local c = t.clasp
		local ok, r = pcall(ctx.anim.play, t.handle, c.set.dict, clip, {
			loop = clip == "loop", hold_last_frame = clip ~= "loop", upper_body = true, secondary = true,
			blend_in = 0.3, blend_out = 0.3, auto_request = false,
		})
		if not ok or type(r) ~= "table" or r.status ~= "playing" then
			return false
		end
		c.clip, c.next = clip, S.now + seconds
		return true
	end

	-- Asked for on every update they should hold their head. True while the animation has the hands.
	function W.clasp(t: { [string]: any }): boolean
		if not W.can_clasp(t) then
			return false
		end
		local anim = ctx.anim
		local c = t.clasp
		if not c then
			local set = t.clasp_set or clasp_set(t)
			t.clasp_set = set -- the same hand every time
			c = { set = set, clip = "", next = S.now + 3 }
			t.clasp = c
			pcall(anim.request_dict, set.dict)
		end
		c.want = S.now
		local fine = true
		if c.clip == "" then
			local ok, loaded = pcall(anim.has_dict_loaded, c.set.dict)
			if ok and loaded == true then
				fine = W.clasp_play(t, "intro", c.set.up - 0.25)
			else
				fine = ok and S.now < c.next
			end
		elseif c.clip == "outro" then
			fine = W.clasp_play(t, "intro", c.set.up - 0.25) -- up again before it was all the way down
		elseif S.now >= c.next then
			if c.clip == "intro" then
				fine = W.clasp_play(t, "loop", 0.6)
			else
				-- something ended it (a new task can): start it again, if the game really can tell
				local ok, on = pcall(anim.is_playing, t.handle, c.set.dict, "loop")
				c.seen = c.seen or (ok and on == true)
				c.next = S.now + 0.6
				if c.seen and ok and on == false then
					fine = W.clasp_play(t, "loop", 0.6)
				else
					fine = W.clasp_look(t)
				end
			end
		end
		if not fine then
			W.clasp_fails += 1
			local okx, there = pcall(anim.dict_exists, c.set.dict)
			log_once("clasp_no", string.format("hand on the head: the game's animation %s %s, so the hand is steered instead",
				string.sub(c.set.dict, -5), if okx and there == false then "isn't there" elseif c.clip == "loop"
				then "doesn't help" elseif c.clip == "" and S.now >= c.next then "didn't load" else "can't be played"))
			W.unclasp(t)
			t.clasp_no = true
			return false
		end
		return true
	end

	-- Once for each set: is a hand really on the head, and which one?
	function W.clasp_look(t: { [string]: any }): boolean
		local set = t.clasp.set
		if set.hand ~= "" then
			return true
		end
		local ok, x, y, z = N.bone_pos(t.handle, K.HEAD_BONE)
		local okl, lx, ly, lz = N.bone_pos(t.handle, K.L_HAND)
		local okr, rx, ry, rz = N.bone_pos(t.handle, K.R_HAND)
		if not (ok and okl and okr) then
			return true
		end
		local l = math.sqrt((lx - x) ^ 2 + (ly - y) ^ 2 + (lz - z) ^ 2)
		local r = math.sqrt((rx - x) ^ 2 + (ry - y) ^ 2 + (rz - z) ^ 2)
		local near = math.min(l, r) < 0.45
		if near then
			set.hand = if l < r then "left" else "right"
		end
		log(string.format("hand on the head: the game's animation %s %s (left hand %.2f m from the head, right %.2f m)",
			string.sub(set.dict, -5), if near then "holds it with the " .. set.hand .. " hand" else "doesn't reach it", l, r))
		return near
	end

	-- After every update: not asked for any more, so the hand comes down. Off their feet it just lets go.
	function W.clasp_check(t: { [string]: any })
		local c = t.clasp
		if c.want == S.now then
			return
		end
		local calm = t.state == "watch" or t.state == "daze" or t.state == "head" or t.state == "fade"
		if not calm or not T.upright(t) or N.speed(t.handle) > 2.5 or F.clinched(t) then
			W.unclasp(t)
		elseif S.now - c.want > 0.15 and (c.clip == "" or (c.clip == "outro" and S.now >= c.next)
			or (c.clip ~= "outro" and not W.clasp_play(t, "outro", c.set.down - 0.3))) then
			W.unclasp(t)
		end
	end

	function W.unclasp(t: { [string]: any })
		local c = t.clasp
		t.clasp = nil
		if c and c.clip ~= "" and N.exists(t.handle) then
			pcall(ctx.anim.stop, t.handle, c.set.dict, c.clip, 4.0) -- let go within a quarter second
		end
	end

	-- the hand on the wound (or on the head, or held up to look at): call only when upright
	function W.hands(t: { [string]: any })
		if not cfg.hand_on_wound then
			return
		end
		local h = t.handle
		if t.phase == "look" then
			local ok, x, y, z = W.face_point(t)
			if ok then
				W.ik(h, t.wound_arm, x, y, z)
				W.ik(h, K.IK_HEAD, x, y, z)
			end
			return
		end
		if t.state == "head" or t.state == "daze" or t.state == "fade" or (t.state == "watch" and t.sore_head) then
			if W.clasp(t) then
				return
			end
			-- Steered: this moves the wrist, and the hand reaches on from there. So the wrist goes to the
			-- cheek and the palm lies on the side of the head (up at the ear, the arm hung in the air).
			local ok, x, y, z = W.head_point(t)
			if ok then
				local fx, fy = N.forward(h)
				local side = if t.wound_arm == K.IK_RIGHT then 0.1 else -0.1
				W.ik(h, t.wound_arm, x + fy * side + fx * 0.08, y - fx * side + fy * 0.08, z - 0.06)
			end
			return
		end
		local leaning = (t.style == "car" and t.phase == "lean") or (t.style == "wall" and t.phase == "hold")
		if leaning then
			W.ik(h, t.car_arm, t.car_x, t.car_y, t.car_z)
		end
		if not leaning or t.wound_arm ~= t.car_arm then
			local ok, x, y, z = W.wound_point(t)
			if ok then
				W.ik(h, t.wound_arm, x, y, z)
			end
		end
	end

	-- the head bows to stare at the wound
	function W.look_wound(t: { [string]: any })
		local ok, x, y, z = W.wound_point(t)
		if ok then
			W.ik(t.handle, K.IK_HEAD, x, y, z - 0.05)
		end
	end

	-- Frozen in shock: staring at the wound, now and then up at you, screaming in pain or for help.
	function W.frozen(t: { [string]: any }, up: boolean)
		if up then
			if t.phase == "touch" then
				W.look_wound(t)
			elseif t.phase == "stare" then
				if S.now >= t.gaze_t then
					t.gaze_t = S.now + rand_range(1.2, 2.8)
					t.gaze = if t.gaze == "wound" and rand() < 0.45 then "you" else "wound"
				end
				if t.gaze == "you" then
					W.look(t)
				else
					W.look_wound(t)
				end
			end
		end
		if S.now >= t.next_sound then
			t.next_sound = S.now + N.cry_gap(1.2, 2.6)
			N.sound(t.handle, if rand() < 0.55 then "scream" else "plead")
		end
	end

	-- the head turns to the player (eye level)
	function W.look(t: { [string]: any })
		if not cfg.look_at_player or S.player == nil then
			return
		end
		W.ik(t.handle, K.IK_HEAD, S.px, S.py, S.pz + 0.6)
	end

	function W.stagger_away(t: { [string]: any })
		local h = t.handle
		local ok, x, y, z = N.coords(h)
		if not ok then
			return
		end
		local dx, dy = rotate(t.dir_x, t.dir_y, rand_range(-0.6, 0.6))
		local okt = call("TASK::TASK_GO_TO_COORD_ANY_MEANS", "h,v3,f32,h,b,u32,f32->", h, x + dx * 7, y + dy * 7, z, 1.0,
			ZERO_HANDLE, false, 0, 0.0)
		if not okt then
			call("TASK::TASK_WANDER_STANDARD", "h,f32,i32->", h, 10.0, 10)
		end
		N.move_limit(h, 1.0)
		N.move_rate(h, math.clamp(cfg.stagger_speed * t.mult, 0.2, 1.2))
	end

	function W.stand(t: { [string]: any }, seconds: number)
		call("TASK::TASK_STAND_STILL", "h,i32->", t.handle, math.floor(math.max(0.5, seconds) * 1000))
	end

	-- stands and keeps facing the player (1.0.2.1 never reads the 4th and 6th slots)
	function W.face_player(t: { [string]: any }, seconds: number)
		local p = S.player
		if p == nil then
			W.stand(t, seconds)
			return
		end
		local ok = call("TASK::TASK_TURN_PED_TO_FACE_ENTITY", "h,h,i32,f32,f32,f32->", t.handle, p,
			math.floor(math.max(0.5, seconds) * 1000), 0.0, 1.0, 0.0)
		if not ok then
			W.stand(t, seconds)
		end
	end

	-- They can resume their task as soon as they're up. Wait a little
	-- longer before a timed stumble can knock them off balance again.
	-- Direct hits still have their own reactions.
	function W.footing(t: { [string]: any }): (boolean, boolean)
		if t.fall_air or t.mount or not T.upright(t) or F.clinched(t) then
			t.balance_at = -1
			return false, false
		end
		if t.balance_at == -1 then t.balance_at = S.now + 0.55 end
		return true, S.now >= t.balance_at
	end

	-- Called only on steady feet. An unsuccessful request mustn't leave
	-- a push queued for an unrelated fall.
	function W.lurch(t: { [string]: any }, force: number, pulse_ms: number)
		local h = t.handle
		if not N.ragdoll(h, K.SCRIPT, pulse_ms, pulse_ms, K.NM_DEFAULT) then return end
		t.balance_at = -1
		local dx, dy = rotate(t.dir_x, t.dir_y, rand_range(-0.9, 0.9))
		local f = force * t.mult * rand_range(0.7, 1.3)
		P.queue(h, dx * f, dy * f, 0.0, cfg.max_fling, 1.0, K.LIVE_CLAMP_S)
		if rand() < 0.35 then
			N.voice(t, "hit")
		end
		t.need_task = true -- the ragdoll drops the task; give it back once they're up
	end

	-- holds a ped that was hit fatally on the hidden buffer: alive, whatever the game does next. The
	-- whole hidden health stays under them, so one more big hit (a second headshot) can't kill them in
	-- the game's eyes before the mod decides.
	function W.hold(t: { [string]: any })
		if t.buffer > 0 then
			local hold = t.buffer + math.max(2, math.floor(T.real_max(t) * 0.05))
			N.set_health(t.handle, hold)
			t.last_hp = N.health(t.handle) or hold
		end
	end

	-- alive on a little real health (people who will live)
	function W.set_real(t: { [string]: any }, part: number)
		local real = math.max(10, math.floor(T.real_max(t) * part))
		if t.low then
			t.last_hp = N.health(t.handle) or t.last_hp
			t.buffer = math.max(1, t.last_hp - real)
			return
		end
		N.set_health(t.handle, t.buffer + real)
		t.last_hp = N.health(t.handle) or (t.buffer + real)
	end

	function W.take_control(h: string)
		local t = S.tracked[h]
		if t then t.took_control = true end
		call("PED::SET_BLOCKING_OF_NON_TEMPORARY_EVENTS", "h,b->", h, true)
		call("PED::SET_PED_KEEP_TASK", "h,b->", h, true)
		call("TASK::CLEAR_PED_TASKS", "h,b,b->", h, false, false)
	end

	-- a hand pressed on a bleeding wound gets bloody
	function W.bloody_hands(t: { [string]: any })
		if cfg.blood_on and cfg.hand_on_wound and not t.hands_bloody and (t.bleed_fast + t.bleed_slow > 0 or t.heavy) then
			t.hands_bloody = true
			B.pack(t.handle, cfg.pack_hands, 0.7 * cfg.blood_amount)
		end
	end

	function W.silence(t: { [string]: any })
		local h = t.handle
		t.silenced = true
		if not N.exists(h) then
			return
		end
		call("AUDIO::DISABLE_PED_PAIN_AUDIO", "h,b->", h, true)
		call("AUDIO::STOP_CURRENT_PLAYING_SPEECH", "h,i32->", h, 0)
		call("AUDIO::_SET_SPEECH_DISABLED_FOR_PED", "h,b->", h, true)
	end

	function W.unsilence(t: { [string]: any })
		local h = t.handle
		t.silenced = false
		if not N.exists(h) then
			return
		end
		call("AUDIO::DISABLE_PED_PAIN_AUDIO", "h,b->", h, false)
		call("AUDIO::_SET_SPEECH_DISABLED_FOR_PED", "h,b->", h, false)
	end

	-- Keeps a ped on the ground with one long limp ragdoll, renewed before it runs out, so they never
	-- start to get up (v4 let them get up and knocked them down again: the get-up-and-fall loop).
	-- The game only queues the request, and sometimes drops it (right after bringing someone back, or in the
	-- middle of another move): they stood up and ran off while the mod thought they were down. So keep_down
	-- looks a moment later, and asks again until they really are.
	function W.hold_down(t: { [string]: any }, ms: number, kind: number?)
		local h = t.handle
		N.ragdoll(h, kind or K.RELAX, ms, ms)
		call("PED::_BLOCK_PED_GETUP_FOR_TIME", "h,i32->", h, math.floor(ms + 2500))
		t.down_check = S.now + 0.08
	end

	-- True when they can't be held down at all, and moved on to something else.
	function W.keep_down(t: { [string]: any }): boolean
		if t.mount_ko then
			-- The synchronized attack can ignore or outlast a successful
			-- ragdoll request. Recheck the opponent after the player steps off.
			if S.now < t.mount_check then return false end
			t.mount_check = S.now + 0.35
			if not N.is_ragdoll(t.handle) or N.getting_up(t.handle) or S.now >= t.rag_until - 1 then
				W.hold_down(t, K.HOLD_MS)
			end
			return false
		end
		-- someone drags or carries them: the mod stays out of it, and their time stands still
		local due = N.getting_up(t.handle) or S.now >= t.rag_until - 0.3
		if due or S.now >= math.min(t.carry_next or 0, t.down_check or 0) then
			t.carry_next = S.now + 0.3
			t.carried = not N.is_ragdoll(t.handle) and N.flag("ENTITY::IS_ENTITY_ATTACHED", t.handle)
		end
		if t.carried then
			t.end_t = math.max(t.end_t, S.now + 2)
			t.down_check, t.down_miss = S.now + 0.5, 0
			return true
		end
		if due then
			W.hold_down(t, K.HOLD_MS)
		elseif S.now >= (t.down_check or 0) then
			if W.is_down(t) then
				t.down_check, t.down_miss = S.now + 0.35, 0
				return false
			end
			t.down_miss = (t.down_miss or 0) + 1
			W.stats_miss = (W.stats_miss or 0) + 1
			if W.wont_fall(t, t.down_miss) then
				t.down_miss = 0
				return true
			elseif t.down_miss >= 8 then
				-- seconds of asking and still on their feet: hurt, but up (someone who was to die, dies)
				log_once("cant_fall", "someone can't be knocked down here (the game keeps them standing)")
				t.down_miss = 0
				if t.fatal or t.ko_dies then
					W.collapse(t, 0, "died on their feet", nil, nil, true)
				else
					W.unsilence(t)
					W.recover(t, "couldn't be held down: staggers off")
				end
				return true
			end
			W.hold_down(t, K.HOLD_MS, if t.down_miss >= 3 and t.down_miss % 2 == 1 then K.PLAIN else nil)
			if W.stats_miss <= 3 then
				log(string.format("%s: still standing, asked to go down again", K.DOWNED_NAMES[t.kind] or t.state))
			end
			t.down_check = S.now + 0.08 + 0.05 * t.down_miss
		end
		return false
	end

	-- Ends a long hold now (a short limp moment instead), so they get up within a second rather than when
	-- the hold would have run out. Only for someone lying in a hold: a standing person is left alone.
	function W.let_up(t: { [string]: any })
		local h = t.handle
		if t.rag_until > S.now + 1.0 and N.is_ragdoll(h) then
			N.ragdoll(h, K.RELAX, 300, 800)
		end
		call("PED::_UNBLOCK_PED_GETUP", "h->", h)
	end

	-- Shot or stabbed and alive (Shots > Stay hurt): on their feet again they don't sprint off as if nothing
	-- happened. For a minute or more they go as fast as that wound lets them, limping, a hand on it; hit in
	-- the head they sway and hold their head. level: 1 light, 2 a body wound, 3 bad (leg, head, several).
	W.SORE = { { 2.1, 0.95 }, { 1.4, 0.88 }, { 1.0, 0.8 } } -- the most: 1 walk, 2 jog, 3 sprint; and the pace of it

	function W.sore(t: { [string]: any }, level: number, head: boolean?, part: number?)
		if cfg.hurt_s <= 0 then
			return
		end
		local first = (t.sore or 0) <= 0
		t.sore = math.max(t.sore or 0, level)
		t.sore_head = t.sore_head or head == true
		t.sore_until = math.max(t.sore_until or 0, S.now + cfg.hurt_s * (part or 1) * rand_range(0.8, 1.2))
		t.sore_next = 0
		if first or head then
			t.sore_lurch = S.now + rand_range(3, 6)
			W.choose_arm(t)
			call("PED::SET_PED_CAN_ARM_IK", "h,b->", t.handle, true)
			S.stats.sore = (S.stats.sore or 0) + 1
		end
		if t.sore_head and W.can_clasp(t) and t.clasp_set == nil then
			W.clasp_ready(t)
		end
	end

	-- how fast they can go (the game forgets it with every new task, so it's set on every update)
	function W.sore_pace(t: { [string]: any }, more: number)
		local s = W.SORE[if t.broken == "leg" then 3 else math.clamp(t.sore, 1, 3)]
		N.move_limit(t.handle, math.min(3.0, s[1] + more))
		N.move_rate(t.handle, math.min(1.0, s[2] * (if t.gassed then 0.85 else 1.0) + more * 0.1))
	end

	-- off they go, as far as they can manage: away from you if you're near
	function W.sore_go(t: { [string]: any })
		t.need_task = false
		t.sent_t = S.now
		if S.player ~= nil and N.dist(t.handle) < 40 then
			N.run_away(t.handle, 1.0)
		else
			call("TASK::TASK_WANDER_STANDARD", "h,f32,i32->", t.handle, 10.0, 10)
		end
	end

	function W.sore_tick(t: { [string]: any })
		local h = t.handle
		if S.now >= t.sore_until then
			t.sore, t.sore_head = 0, false
			T.release(t)
			return
		end
		local up, steady = W.footing(t)
		if not up then
			return
		end
		W.sore_pace(t, if t.sore_fight then 0.9 else 0)
		if S.now >= t.sore_next then
			t.sore_next = S.now + rand_range(0.8, 1.4)
			local ok, fights = false, false
			if S.player ~= nil then
				ok, fights = call("PED::IS_PED_IN_COMBAT", "h,h->b", h, S.player)
			end
			t.sore_fight = ok and fights == true -- the hands are busy
			if cfg.wounded_walk then
				N.injured_walk(h, true, if t.sore_head then 0.9 else 0.4 + 0.2 * t.sore)
			end
			if t.sore_head and not t.drunk then
				t.drunk = true
				N.drunk(h, true, 0.7) -- unsteady on their feet
			end
			if t.need_task and not t.sore_fight then
				W.sore_go(t) -- the stumble dropped what they were doing
			end
		end
		if t.sore_fight or N.dist(h) > 60 then
			return
		end
		if t.sore_head or N.speed(h) < 2.4 then
			W.hands(t) -- a running arm can't hold a leg, but a hand stays on the head
		end
		if (t.sore_head or t.sore >= 2) and steady and S.now >= t.sore_lurch then
			t.sore_lurch = S.now + (if t.sore_head then rand_range(4, 9) else rand_range(6, 12))
			W.lurch(t, cfg.stagger_lurch_force * (if t.sore_head then 0.35 else 0.25), cfg.lurch_pulse_ms * 0.5)
		end
	end

	-- A wounded ped gets back on its feet and walks off hurt. It stays watched, its hidden health kept:
	-- hit again, it reacts again (and it can still bleed out).
	function W.recover(t: { [string]: any }, why: string)
		local h = t.handle
		local shot = t.wounds > 0 or t.head_kill == true or t.heavy == true
		local head = t.head_kill == true or ((shot or t.nl_head) and t.wound_tag ~= nil and BONE_ZONE[t.wound_tag] == "head")
		F.come_round(t)
		Fx.stop(t)
		W.set_real(t, t.nl_real or 0.35)
		t.nl_real = nil
		T.release(t)
		t.state = "watch"
		t.kind = ""
		t.phase = ""
		t.seen_t = S.now
		t.grace_until = S.now + 1.0
		t.live = true
		t.fall_stay = false
		if cfg.wounded_walk then
			t.limp = 1.0
			N.injured_walk(h, true, 1.0) -- limps from now on
		end
		-- worn out for a while: longest after a shot or a stab, a hand on the wound or the head
		W.sore(t, if shot then 3 else 2, head, if shot then 1 else 0.35)
		local busy = false
		if S.player ~= nil and N.dist(h) < 12 then
			if not head and chance(cfg.beg_chance * (1.3 - t.brave)) then
				N.hands_up(h, S.player, 6000)
				N.voice(t, "plead", 0.5)
				why ..= ", begging"
				busy = true
			elseif chance(cfg.fight_back * t.brave * (if head then 0.3 else 1)) and not t.fought_back then
				t.fought_back = true
				N.fight(h, S.player)
				why ..= ", fights back"
				busy = true
			end
		end
		if not busy and (t.sore or 0) > 0 then
			W.sore_go(t)
			if head then
				why ..= ", holding their head"
			end
		end
		S.stats.recovered += 1
		S.last_event = why
		if cfg.log_hits then
			log(why)
		end
	end

	-- Down on the ground and alive. kind: "spine" (paralysed), "crit" (a deadly wound, alive for a long
	-- time), "leg_fatal" and "bleed" (die in the end), "leg", "drop", "gut" (lighter: may get back up),
	-- "car". lethal: the hit used up their health. fatal_in / dur_in override.
	function W.start_downed(t: { [string]: any }, kind: string, bone: number?, lethal: boolean, fatal_in: boolean?,
		dur_in: number?)
		local h = t.handle
		local fatal = true
		local dur = 10.0
		if kind == "spine" then
			fatal = chance(cfg.spine_fatal)
			dur = rand_range(cfg.spine_min_s, cfg.spine_max_s)
		elseif kind == "crit" then
			fatal = chance(cfg.crit_fatal)
			dur = rand_range(cfg.crit_min_s, cfg.crit_max_s)
		elseif kind == "leg_fatal" or kind == "bleed" then
			dur = rand_range(cfg.leg_live_min_s, cfg.leg_live_max_s)
		else
			fatal = lethal or rand() >= cfg.recover_chance
			dur = rand_range(cfg.leg_down_min_s, cfg.leg_down_max_s)
		end
		if fatal_in ~= nil then
			fatal = fatal_in
		end
		if dur_in ~= nil then
			dur = dur_in
		end
		Fx.stop(t)
		t.state = "downed"
		t.after = ""
		t.kind = kind
		t.fatal = fatal
		t.live = not fatal
		t.phase = ""
		t.mult = rand_range(0.8, 1.2)
		t.wound_tag = bone or t.wound_tag
		t.end_t = S.now + math.max(1.0, dur * t.mult)
		t.next_sound = S.now + rand_range(0.4, 1.2)
		t.next_writhe = S.now + rand_range(2.5, 4.0)
		t.next_reach = S.now + rand_range(2.0, 5.0)
		-- some drag themselves away from you (experimental)
		t.crawl = cfg.crawl_on and kind ~= "gut" and kind ~= "beaten" and chance(cfg.crawl_chance)
		t.crawl_next = S.now + rand_range(1.5, 3.0)
		t.crawl_n = 0
		t.crawl_moved = 0
		t.crawl_yaw = 99
		t.crawl_spun = false
		W.hold(t)
		if not fatal then
			W.set_real(t, 0.2)
		end
		W.take_control(h)
		if t.drunk then
			t.drunk = false
			N.drunk(h, false, 0)
		end
		if cfg.downed_drop_gun then
			call("WEAPON::MAKE_PED_DROP_WEAPON", "h,b,i32,b,b->h", h, false, 0, false, false)
		end
		-- the legs go: straight down, heavy, no push
		W.hold_down(t, K.HOLD_MS)
		local max_h, max_up = P.caps(false)
		P.queue(h, 0, 0, 0, max_h, max_up, K.DEATH_CLAMP_S)
		t.grace_until = S.now + 0.6
		if cfg.wounded_walk then
			N.injured_walk(h, true, 1.0)
		end
		W.bloody_hands(t)
		N.voice(t, if kind == "spine" or kind == "crit" or kind == "fall" then "scream" else "hit", 0.4)

		if kind == "spine" then
			S.stats.spine += 1
		elseif kind == "leg" or kind == "leg_fatal" then
			S.stats.legs += 1
		elseif kind == "drop" or kind == "gut" then
			S.stats.drops += 1
		elseif kind == "crit" then
			S.stats.crits += 1
		else
			S.stats.down += 1
		end
		S.last_event = (K.DOWNED_NAMES[kind] or kind) .. (if fatal then "" else " (will live)")
		if cfg.log_hits then
			log(string.format("downed: %s for %.1f s", S.last_event, t.end_t - S.now))
		end
	end

	-- Standing, a hand on the head. kind "shot": a headshot they live through for a while, staring at
	-- the player, swaying; "fatal": a bat to the head, screaming, then they drop dead.
	function W.start_head(t: { [string]: any }, bone: number?, kind: string)
		local h = t.handle
		Fx.stop(t)
		t.state = "head"
		t.kind = kind
		t.phase = ""
		t.mult = rand_range(0.8, 1.2)
		t.wound_tag = bone or K.HEAD_BONE
		local dur = 3.0
		if kind == "fatal" then
			t.fatal = true
			dur = rand_range(1.5, 4.5)
		else
			t.fatal = W.head_fatal(t)
			dur = rand_range(cfg.head_min_s, cfg.head_max_s)
		end
		t.live = not t.fatal
		t.end_t = S.now + math.max(0.5, dur * t.mult)
		t.next_lurch = S.now + rand_range(1.2, 2.5)
		t.next_sound = S.now + rand_range(0.8, 1.6)
		t.ground_since = -1
		t.need_task = false
		W.hold(t)
		W.take_control(h)
		if cfg.wounded_walk then
			N.injured_walk(h, true, 1.0)
		end
		N.move_limit(h, 0.0)
		if kind == "shot" then
			W.face_player(t, t.end_t - S.now)
		else
			W.stand(t, t.end_t - S.now)
		end
		if cfg.hand_on_wound then
			call("PED::SET_PED_CAN_ARM_IK", "h,b->", h, true)
			t.wound_arm = if rand() < 0.65 then K.IK_RIGHT else K.IK_LEFT
			W.bloody_hands(t)
		end
		if cfg.look_at_player and kind == "shot" then
			call("PED::SET_PED_CAN_HEAD_IK", "h,b->", h, true)
		end
		N.voice(t, "scream", 0.5)
		S.stats.head += 1
		S.last_event = if kind == "fatal" then "fatal head blow" else "head wound" .. (if t.fatal then "" else " (will live)")
		if cfg.log_hits then
			log(string.format("%s for %.1f s", S.last_event, t.end_t - S.now))
		end
	end

	-- does the head wound kill them in the end? The gun counts: a weak one leaves more of them alive
	function W.head_fatal(t: { [string]: any }): boolean
		if t.hs_dies == nil then
			t.hs_dies = chance(cfg.head_fatal_chance * math.clamp(t.head_k or 1, 0.2, 1.6))
		end
		return t.hs_dies
	end

	-- A headshot they live through (for now). Dying of it, most keep getting up until they can't (W.start_fade).
	-- The others stand dazed, drop and seize, stumble off brain-damaged, or lie there crying. A weak gun (its
	-- Headshot value under 100%) leaves more of them on their feet.
	function W.head_survivor(t: { [string]: any }, bone: number?, revived: boolean?, lying: boolean?)
		t.head_k = math.clamp(Wp.mult(S.gun).head, 0.2, 3)
		t.hs_dies = nil
		local k = t.head_k ^ 0.7
		local up = if lying then 0 else 1
		local kind = pick({
			{ "stand", cfg.w_hs_stand / k * up }, { "seize", cfg.w_hs_seize * k },
			{ "stumble", cfg.w_hs_stumble / k * up }, { "down", cfg.w_hs_down * k },
		}, if lying then "down" else "stand")
		if W.can_clasp(t) then
			W.clasp_ready(t) -- the hand goes to the head once they're up
		end
		t.wound_tag = bone or K.HEAD_BONE
		t.head_kill = true -- if this kills them later, it was the headshot
		if cfg.bleed_on and t.bleed_slow < K.BLEED_RATE.head then
			t.bleed_slow = K.BLEED_RATE.head -- the wound itself added it already (not twice)
		end
		t.heavy = true
		S.stats.survivors += 1
		if not lying and W.head_fatal(t) and chance(cfg.hs_again) then
			W.start_fade(t)
		elseif kind == "seize" then
			W.start_ko(t, "head", "shot in the head: seizing", W.head_fatal(t))
		elseif revived and (kind == "stand" or kind == "stumble") then
			W.start_rise(t, kind, t.wound_tag)
		elseif kind == "stumble" then
			W.start_daze(t, "head")
			t.fatal = W.head_fatal(t)
			t.live = not t.fatal
			S.last_event = "shot in the head: stumbling" .. (if t.fatal then "" else " (will live)")
		elseif kind == "down" then
			W.start_downed(t, "crit", t.wound_tag, true, W.head_fatal(t),
				rand_range(cfg.head_min_s, cfg.head_max_s) * 2.5)
			S.last_event = "shot in the head: down, alive"
		else
			W.start_head(t, t.wound_tag, "shot")
		end
	end

	-- Concussed ("brain damage"): up on their feet, drunk-walking, holding the head, screaming and
	-- moaning; some keep fighting, some run, some wander off; they fall now and then.
	function W.start_daze(t: { [string]: any }, cause: string)
		local h = t.handle
		Fx.stop(t)
		if t.silenced then
			W.unsilence(t)
		end
		t.state = "daze"
		t.kind = cause
		t.phase = ""
		t.fatal = false
		t.live = true
		local dur = rand_range(cfg.daze_min_s, cfg.daze_max_s)
		if cause == "wake" then
			dur *= 0.7
		end
		t.end_t = S.now + dur
		local fight = (cause == "fist" or cause == "bat")
			and chance(cfg.daze_fight * (0.4 + t.brave) * (if t.fought_back and not t.gave_up then 2 else 1))
		if fight then
			t.after = "fight"
		else
			t.after = pick({ { "flee", 1.3 - t.brave }, { "wander", 1.0 }, { "stand", 0.6 } }, "wander")
		end
		t.next_fall = S.now + rand_range(2.5, 6.0)
		t.next_sound = S.now + rand_range(0.4, 1.4)
		t.next_lurch = S.now + rand_range(1.5, 3.0)
		t.need_task = true
		t.wound_arm = if rand() < 0.6 then K.IK_RIGHT else K.IK_LEFT
		t.wound_tag = K.HEAD_BONE
		t.phase_end = S.now -- start the first head hold once they are upright
		t.balance_at = -1
		W.let_up(t)
		if t.after ~= "fight" then
			call("PED::SET_BLOCKING_OF_NON_TEMPORARY_EVENTS", "h,b->", h, true)
		end
		t.drunk = true
		N.drunk(h, true, 0.85)
		if cfg.wounded_walk then
			N.injured_walk(h, true, 0.8)
		end
		call("PED::SET_PED_CAN_ARM_IK", "h,b->", h, true)
		W.set_real(t, 0.3)
		S.stats.dazes += 1
		S.last_event = "concussed: " .. t.after
		if cfg.log_hits then
			log(string.format("concussed (%s): %s for %.0f s", cause, t.after, dur))
		end
	end

	-- a dazed person's task, given again after every fall
	function W.daze_task(t: { [string]: any })
		local h = t.handle
		local a = t.after
		if a == "fight" and S.player ~= nil then
			N.fight(h, S.player)
		elseif a == "flee" and S.player ~= nil then
			N.run_away(h, if t.head_kill then 1.0 else 1.6)
		elseif a == "stand" then
			W.face_player(t, rand_range(3.0, 6.0))
		else
			call("TASK::TASK_WANDER_STANDARD", "h,f32,i32->", h, 10.0, 10)
		end
		N.move_rate(h, rand_range(0.7, 0.9))
	end

	-- Revived (or saved by the hidden health) while lying there: a moment limp, then back on their
	-- feet, then the standing reaction. after: "stand" (dazed, a hand on the head), "stumble"
	-- (brain-damaged stumbling) or "dying" (a dying style on their feet).
	function W.start_rise(t: { [string]: any }, after: string, bone: number?)
		local h = t.handle
		Fx.stop(t)
		t.state = "rise"
		t.kind = after
		t.phase = "lie"
		t.wound_tag = bone or t.wound_tag
		t.phase_end = S.now + rand_range(0.8, 1.8)
		t.end_t = S.now + 10
		t.live = after ~= "dying"
		W.hold(t)
		W.take_control(h)
		W.hold_down(t, (t.phase_end - S.now) * 1000)
		N.voice(t, "moan", 0.4)
		S.stats.risen += 1
		S.last_event = "lying there... getting back up"
		if cfg.log_hits then
			log("revived: lies there a moment, then gets back up (" .. after .. ")")
		end
	end

	-- Fighting to stay up: shot again and again, the knees buckle, they catch themselves and stagger
	-- sideways, then go down or keep going.
	function W.start_buckle(t: { [string]: any }, hit: { [string]: any })
		local h = t.handle
		Fx.stop(t)
		if t.rag_lock then
			F.unlock(t)
		end
		t.state = "buckle"
		t.kind = "buckle"
		t.phase = "dip"
		t.balance_at = -1
		t.buckles += 1
		t.wound_tag = hit.bone or t.wound_tag
		t.phase_end = S.now + rand_range(0.45, 0.7)
		t.end_t = S.now + rand_range(3.5, 6.0)
		t.need_task = true
		t.next_lurch = S.now + rand_range(0.9, 1.4)
		W.take_control(h)
		if cfg.hand_on_wound then
			W.choose_arm(t)
			call("PED::SET_PED_CAN_ARM_IK", "h,b->", h, true)
		end
		-- the knees go: a short stumble, down and a little to one side
		N.ragdoll(h, K.SCRIPT, 400, 650, K.NM_DEFAULT)
		local sx, sy = rotate(t.dir_x, t.dir_y, if rand() < 0.5 then 1.4 else -1.4)
		t.side_x, t.side_y = sx, sy
		local f = cfg.lurch_force * 0.4
		P.queue(h, sx * f, sy * f, -f * 0.5, cfg.max_fling * 0.6, 0.4, K.LIVE_CLAMP_S)
		t.drunk = true
		N.drunk(h, true, 0.6)
		if cfg.wounded_walk then
			N.injured_walk(h, true, 1.0)
		end
		N.voice(t, "hit", 0.3)
		S.stats.buckles += 1
		S.last_event = "knees buckle, fighting to stay up"
	end

	-- the stagger sideways after the knees buckled
	function W.buckle_walk(t: { [string]: any })
		local h = t.handle
		t.phase_t = S.now
		local ok, x, y, z = N.coords(h)
		if ok then
			call("TASK::TASK_GO_TO_COORD_ANY_MEANS", "h,v3,f32,h,b,u32,f32->", h, x + t.side_x * 3, y + t.side_y * 3, z, 1.0,
				ZERO_HANDLE, false, 0, 0.0)
		end
		N.move_rate(h, rand_range(0.55, 0.75))
	end

	-- The free arm swings out for balance as they catch themselves.
	-- Targets are relative to the moving torso and fade with the step.
	function W.balance(t)
		if not cfg.hand_on_wound then return end
		W.hands(t)
		local elapsed = S.now - t.phase_t
		if elapsed >= 0.9 or t.broken == "arm" or BONE_ZONE[t.wound_tag] == "arm" then return end
		local p = ease(math.min(elapsed / 0.25, (0.9 - elapsed) / 0.55))
		local side = if t.wound_arm == K.IK_LEFT then 1 else -1
		local ok, x, y, z = N.offset(t.handle, side * (0.28 + 0.34 * p), 0.12 + 0.12 * p, -0.05 + 0.34 * p)
		if ok then W.ik(t.handle, if side > 0 then K.IK_RIGHT else K.IK_LEFT, x, y, z) end
	end

	-- Out cold. cause: "fist", "bat", "head" (a headshot) or "car". Limp, then (maybe) arms up stiff,
	-- then (maybe) a seizure, then still; most wake up later. dies: never wakes.
	function W.start_ko(t: { [string]: any }, cause: string, why: string, dies: boolean?)
		local h = t.handle
		Fx.stop(t)
		t.state = "ko"
		t.kind = cause
		t.ko_cause = cause
		local strong = cause ~= "fist" and cause ~= "wounds" and cause ~= "rubber"
		-- a hard fall (knocked out from the front: backwards, the head hits the ground) is worse
		local hard = t.hard_fall
		t.hard_fall = false
		t.wake_daze = hard
		t.unko_until = nil -- if the game has them out cold too, good
		t.ko_dies = dies == true or (cause == "bat" and chance(cfg.bat_ko_fatal))
		t.live = not t.ko_dies
		-- passing out from blood loss, or from rubber bullets to the body: no arms up, no seizure
		local quiet = cause == "wounds" or cause == "rubber"
		t.ko_posture = not quiet and chance(cfg.posture_chance * (if strong then 1.2 else 0.8) * (if hard then 1.5 else 1.0))
		t.ko_seize = not quiet and chance(cfg.seizure_chance * (if strong then 1.15 else 0.7) * (if hard then 1.4 else 1.0))
		t.ko_frac, t.ko_slow = 0, nil
		local dur = rand_range(cfg.ko_min_s, cfg.ko_max_s) * (if cause == "bat" then 1.5 else 1.0)
		if not t.ko_dies and not chance(cfg.wake_chance) then
			dur *= 2 -- out a long time
		end
		t.end_t = S.now + math.max(4.0, dur)
		t.phase = "fall"
		t.phase_end = S.now + rand_range(0.8, 1.6)
		t.next_check = S.now + 1.5
		t.grace_until = S.now + 0.8
		if t.drunk then
			t.drunk = false
			N.drunk(h, false, 0)
		end
		if t.ko_dies then
			W.hold(t)
		elseif not t.mount_ko then
			W.set_real(t, 0.25)
		end
		W.take_control(h)
		if cfg.downed_drop_gun then
			call("WEAPON::MAKE_PED_DROP_WEAPON", "h,b,i32,b,b->h", h, false, 0, false, false)
		end
		W.silence(t)
		W.hold_down(t, K.HOLD_MS)
		local max_h, max_up = P.caps(false)
		local f = if hard then cfg.lurch_force * 0.5 else 0
		P.queue(h, t.dir_x * f, t.dir_y * f, 0, max_h, max_up, K.DEATH_CLAMP_S)
		S.stats.kos += 1
		S.last_event = why
		if cfg.log_hits then
			log(string.format("%s: out for %.0f s%s%s%s%s", why, t.end_t - S.now, if t.ko_posture then ", arms up" else "",
				if t.ko_seize then ", seizure" else "", if t.ko_dies then ", won't wake" else "",
				if t.game_ko then ", the game's knockout too" elseif hard then ", hard fall" else ""))
		end
	end

	function W.wake(t: { [string]: any })
		local h = t.handle
		F.come_round(t)
		Fx.stop(t)
		W.unsilence(t)
		call("PED::_UNBLOCK_PED_GETUP", "h->", h)
		N.voice(t, "moan", 0.5)
		local beaten = t.ko_cause == "fist" or t.ko_cause == "bat"
		if t.ko_cause == "fall" then
			Fl.woke(t)
		elseif t.ko_cause == "wounds" then
			W.recover(t, "came round, badly hurt")
		elseif t.ko_cause == "rubber" then
			W.recover(t, "came round, bruised all over")
		elseif cfg.daze_on and (t.wake_daze or (cfg.wake_daze and not (beaten and chance(cfg.aftermath)))) then
			W.start_daze(t, "wake")
			S.last_event = if t.wake_daze then "woke up after a hard fall, concussed" else "woke up, concussed"
		elseif beaten then
			F.aftermath(t, if t.ko_cause == "bat" then "came round after the beating" else "woke up")
		else
			W.recover(t, "woke up")
		end
	end

	-- Every wound they live through makes it worse: a limp, a worse aim, slower, groaning (the watch
	-- update keeps the slower pace and the groans going). They fight or flee on, losing blood.
	function W.worsen(t: { [string]: any }, hit: { [string]: any })
		if not cfg.wound_on or (hit.cls ~= "gun" and hit.cls ~= "blade") then
			return
		end
		local h = t.handle
		t.live = false
		t.wound_tag = hit.bone or t.wound_tag
		local lvl = math.min(4, math.max(1, t.wounds))
		if t.acc0 == nil then
			local ok, a = call("PED::GET_PED_ACCURACY", "h->i32", h)
			t.acc0 = if ok and type(a) == "number" and a > 0 then a else 40
		end
		call("PED::SET_PED_ACCURACY", "h,i32->", h, math.floor(t.acc0 * math.max(0.15, 1 - 0.2 * lvl)))
		call("PED::SET_PED_SHOOT_RATE", "h,i32->", h, math.floor(math.max(30, 100 - 17 * lvl)))
		t.slow_w = math.max(0.72, 1 - 0.07 * lvl)
		if cfg.wounded_walk and (hit.zone == "leg" or lvl >= 2) then
			t.limp = math.max(t.limp, math.min(1, 0.35 + 0.2 * lvl))
			N.injured_walk(h, true, t.limp)
		end
		W.sore(t, if hit.zone == "leg" or lvl >= 3 then 3 elseif hit.zone == "arm" then 1 else 2)
		t.next_groan = S.now + rand_range(1.5, 3.5)
	end

	-- Too weak to go on (wounds, blood loss): down on the ground or passed out. Wound deaths decides
	-- who dies of it later; the others stop bleeding and live.
	function W.give_out(t: { [string]: any }, why: string)
		if t.wounds == 0 and t.nl_t ~= nil and t.bleed_fast + t.bleed_slow <= 0 then
			Nl.down(t, "gut", t.wound_tag, rand_range(5, 12)) -- bruised, not wounded
			return
		end
		local fatal = chance(cfg.wound_fatal)
		if not fatal then
			t.bleed_fast = 0
			t.bleed_slow = 0
		end
		S.stats.wounded += 1
		if chance(cfg.wound_pass_out) then
			W.start_ko(t, "wounds", why .. ": passed out", fatal)
		else
			W.start_downed(t, "wounds", t.wound_tag, false, fatal,
				if fatal then rand_range(cfg.crit_min_s, cfg.crit_max_s) else rand_range(12, 35))
		end
	end

	-- Shock after a wound they live through: the hand goes to the wound, comes up in front of the face,
	-- bloody, they stare at you... then they run, fight, beg or sink down.
	function W.start_stun(t: { [string]: any }, hit: { [string]: any })
		local h = t.handle
		t.state = "stun"
		t.kind = hit.zone
		t.wound_tag = hit.bone
		t.phase = "touch"
		t.phase_end = S.now + rand_range(0.6, 1.3)
		t.end_t = S.now + rand_range(4.0, 8.0) -- frozen
		t.look_hand = cfg.hand_on_wound and chance(cfg.look_hand_chance)
		W.take_control(h)
		W.stand(t, t.end_t - S.now + 0.5)
		call("PED::SET_PED_CAN_ARM_IK", "h,b->", h, true)
		call("PED::SET_PED_CAN_HEAD_IK", "h,b->", h, true)
		W.choose_arm(t)
		W.bloody_hands(t)
		t.gaze = "wound"
		t.gaze_t = S.now + 1.0
		t.next_sound = S.now + rand_range(0.8, 1.5)
		N.voice(t, if rand() < 0.5 and cfg.snd_gasp > 0 then "gasp" else "hit", 0.6)
		S.stats.stuns += 1
		S.stats.frozen += 1
		S.last_event = "frozen in shock (" .. hit.zone .. ")"
	end

	function W.pick_style(): string
		return pick({
			{ "shock", cfg.w_shock }, { "stagger", cfg.w_stagger }, { "reel", cfg.w_reel }, { "drop", cfg.w_drop },
			{ "down", cfg.w_down },
		}, "drop")
	end

	function W.begin_style(t: { [string]: any }, style: string, end_in: number?)
		local h = t.handle
		t.style = style
		t.phase = "main"
		t.phase_t = S.now
		t.need_task = false
		if style == "shock" then
			local dur = rand_range(cfg.shock_min_s, cfg.shock_max_s) * t.mult
			t.dying_end = if end_in ~= nil then math.max(S.now + 0.5, end_in) else S.now + dur
			t.switch_at = -1
			t.phase = "touch"
			t.phase_end = S.now + (t.dying_end - S.now) * rand_range(0.25, 0.4)
			t.look_hand = cfg.hand_on_wound and chance(cfg.look_hand_chance)
			if end_in == nil and rand() < cfg.shock_steps_chance then
				-- frozen for a while, then a few steps before they go
				t.switch_at = S.now + dur * rand_range(0.55, 0.75)
				t.dying_end = S.now + dur + rand_range(1.0, 2.5)
			end
			W.stand(t, t.dying_end - S.now)
			N.move_limit(h, 0.0)
			call("PED::SET_PED_CAN_HEAD_IK", "h,b->", h, true)
			t.gaze = "wound"
			t.gaze_t = S.now + 1.0
			t.next_sound = S.now + rand_range(0.6, 1.4)
			S.stats.frozen += 1
		elseif style == "stagger" then
			t.dying_end = if end_in ~= nil then math.max(S.now + 0.5, end_in)
				else S.now + rand_range(cfg.stagger_min_s, cfg.stagger_max_s) * t.mult
			t.next_lurch = S.now + cfg.lurch_gap_s * rand_range(1.5, 2.5)
			W.stagger_away(t)
		elseif style == "reel" then
			t.dying_end = if end_in ~= nil then math.max(S.now + 0.5, end_in)
				else S.now + rand_range(cfg.reel_min_s, cfg.reel_max_s) * t.mult
			t.next_lurch = S.now -- first lurch right away
			call("TASK::TASK_WANDER_STANDARD", "h,f32,i32->", h, 10.0, 10)
			N.move_rate(h, 0.8)
		elseif style == "car" then
			t.phase = "approach"
			t.dying_end = S.now + 4.0 + cfg.lean_max_s + 1.0 -- safety net
			F.brace_go(t)
			N.move_rate(h, math.clamp(cfg.stagger_speed * t.mult * 1.15, 0.2, 1.2))
		elseif style == "wall" then
			W.slump_back(t)
		end
		if end_in ~= nil and style ~= "car" then
			t.dying_end = math.max(S.now + 0.5, end_in)
			t.switch_at = -1
		end
		S.stats[style] += 1
		S.last_event = style
		if cfg.log_hits then
			log(string.format("death style: %s for %.1f s", style, t.dying_end - S.now))
		end
	end

	-- A fatal wound plays out standing. style_in forces a style, end_in when it ends (neck, heart).
	function W.start_dying(t: { [string]: any }, bone: number?, style_in: string?, end_in: number?)
		local h = t.handle
		t.mult = rand_range(0.8, 1.2)
		t.wound_tag = bone
		t.ground_since = -1
		local style = style_in or W.pick_style()
		local car = false
		if style_in == nil and style ~= "down" and chance(cfg.car_grab_chance) then
			car, t.car_x, t.car_y = F.near(t, 2, cfg.car_range)
		end
		if style == "down" and not car then
			W.start_downed(t, "bleed", bone, true)
			return
		end
		if style == "drop" and not car then
			S.stats.drop += 1
			W.collapse(t, 0.6, "drop")
			return
		end

		Fx.stop(t)
		t.state = "dying"
		W.hold(t)
		W.take_control(h)
		if cfg.wounded_walk then
			N.injured_walk(h, true, 1.0)
		end
		if cfg.hand_on_wound then
			call("PED::SET_PED_CAN_ARM_IK", "h,b->", h, true)
			W.choose_arm(t)
			W.bloody_hands(t)
		end
		N.voice(t, "hit", 0.5)
		if car then
			W.begin_style(t, "car")
			return
		end
		W.begin_style(t, style, end_in)
	end

	-- The original search only gives a destination. Check the surface at
	-- hand height once they arrive. A car may have driven off since then.
	local function brace_contact(t, car: boolean, px: number, py: number, pz: number, holding: boolean): boolean
		if F.wall_ok ~= true then return false end
		local dx, dy = t.car_x - px, t.car_y - py
		local d2 = dx * dx + dy * dy
		if d2 < 0.01 or d2 > 0.85 ^ 2 then return false end
		local ux, uy = normalize(dx, dy)
		local z = pz + (if car then 0.08 else 0.25)
		local hit, x, y, hz, nx, ny, nz = F.ray(t.handle, px, py, z, px + ux * 0.85, py + uy * 0.85, z, if car then 2 else 1)
		if not hit or math.abs(nz) >= 0.6 or ux * nx + uy * ny >= 0 then return false end
		local fx, fy = N.forward(t.handle)
		if ux * fx + uy * fy < -0.25 then return false end
		local arm = if holding then t.car_arm elseif ux * fy - uy * fx >= 0 then K.IK_RIGHT else K.IK_LEFT
		local ok, sx, sy, sz = N.bone_pos(t.handle, if arm == K.IK_RIGHT then K.R_UPPERARM else K.L_UPPERARM)
		if ok and (sx - x)^2 + (sy - y)^2 + (sz - hz)^2 > 0.78^2 then return false end
		t.car_arm = arm
		t.car_x, t.car_y, t.car_z = x, y, hz
		t.contact_next = S.now + 0.5
		return true
	end

	local function still_braced(t, car: boolean): boolean
		if S.now < t.contact_next then return true end
		local ok, px, py, pz = N.coords(t.handle)
		return ok and brace_contact(t, car, px, py, pz, true)
	end

	function W.start_lean(t: { [string]: any }, px: number, py: number, pz: number)
		local h = t.handle
		if not brace_contact(t, true, px, py, pz, false) then
			W.begin_style(t, "stagger")
			return
		end
		if t.wound_arm == t.car_arm and BONE_ZONE[t.wound_tag] ~= "arm" then
			t.wound_arm = if t.car_arm == K.IK_RIGHT then K.IK_LEFT else K.IK_RIGHT
		end
		t.phase = "lean"
		t.phase_t = S.now
		local lean_s = rand_range(cfg.lean_min_s, cfg.lean_max_s) * t.mult
		t.dying_end = S.now + lean_s
		N.move_limit(h, 0.0)
		W.stand(t, lean_s)
	end

	function W.finish_style(t: { [string]: any })
		if t.style == "wall" then
			W.slump_sit(t) -- down the wall
			return
		end
		if t.style == "car" then
			-- slump against the car
			local okp, px, py = N.coords(t.handle)
			if okp then
				local tx, ty = normalize(t.car_x - px, t.car_y - py)
				W.collapse(t, 0.4, "slid down the car", tx, ty)
				return
			end
		end
		if t.style == "shock" then
			W.collapse(t, 0.25, "knees gave out") -- nearly straight down
		else
			W.collapse(t, 0.7, t.style .. " ended")
		end
	end

	function W.flinch(t: { [string]: any }, damage: number, sure: boolean?)
		local h = t.handle
		if T.on_ground(t) then
			-- lying down: no push at all, and hold the body down
			P.queue(h, 0, 0, 0, 1.0, 0.15, K.LIVE_CLAMP_S)
			return
		end
		P.queue(h, 0, 0, 0, cfg.max_fling, 1.0, K.LIVE_CLAMP_S)
		if not cfg.hit_flinch or (not sure and rand() > cfg.hit_flinch_chance) then
			return
		end
		local ms = math.clamp(200 + damage * 6, 250, 900)
		N.ragdoll(h, K.SCRIPT, ms, ms, K.NM_DEFAULT)
		local f = cfg.lurch_force * 0.6
		P.queue(h, t.dir_x * f, t.dir_y * f, 0.0, cfg.max_fling, 1.0, K.LIVE_CLAMP_S)
		N.voice(t, "hit")
		if cfg.wounded_walk and T.real(t) < T.real_max(t) * 0.5 then
			N.injured_walk(h, true, 0.6)
		end
		S.last_event = "flinch"
	end

	-- a running person hit in the leg trips forward
	function W.stumble(t: { [string]: any })
		local h = t.handle
		local vx, vy = N.velocity(h)
		local dx, dy = normalize(vx, vy)
		N.ragdoll(h, K.SCRIPT, 700, 1300, K.NM_DEFAULT)
		local f = cfg.lurch_force * 0.8
		P.queue(h, dx * f, dy * f, 0.0, cfg.max_fling, 1.0, K.LIVE_CLAMP_S)
		N.voice(t, "hit")
		S.last_event = "stumbled (leg)"
	end

	-- a short fall that they get up from (concussed people, knockdowns)
	function W.fall(t: { [string]: any }, ms: number, force: number)
		local h = t.handle
		if not N.ragdoll(h, K.RELAX, ms, ms + 400) then
			return
		end
		local dx, dy = rotate(t.dir_x, t.dir_y, rand_range(-2.5, 2.5))
		local f = force * rand_range(0.6, 1.2)
		P.queue(h, dx * f, dy * f, 0.0, cfg.max_fling * 0.6, 0.6, K.LIVE_CLAMP_S)
		t.need_task = true
	end

	-------------------------------------------------------------------------------------------------
	-- Posturing, seizures, reaching and crawling: pushes on the bones of a limp body (experimental).
	-- The strength calibrates itself: it grows while a hand doesn't move and shrinks when it flies.
	-- Someone whose hands never move trembles instead (that person only: v6 switched everyone to
	-- once-a-second jolts after one stuck person).
	-------------------------------------------------------------------------------------------------
	Fx.GAIN = { posture = 0.35, seize = 0.6, reach = 0.3, cover = 0.3 } -- learned, shared by everyone
	Fx.MAX = { posture = 3.0, seize = 3.0, reach = 2.0, cover = 2.5 }
	-- the most one person's learning passes on to everyone after them: a body that lies on its arms
	-- can't make everyone's pushes run away (v7.2 let it climb to 6, and bodies spun round)
	Fx.SHARE = { posture = 1.0, seize = 1.5, reach = 0.9, cover = 0.9 }
	Fx.CRAWL = 2.5 -- the pull of one crawl, learned from how far people move
	Fx.crawl_logs = 0

	function Fx.start(t: { [string]: any }, kind: string, dur: number)
		t.fx = kind
		t.fx_start = S.now
		t.fx_end = S.now + dur
		t.fx_next = 0
		t.fx_gain = Fx.GAIN[kind] or 0.5
		t.fx_check = S.now + 0.35
		t.fx_last_z = 0
		t.fx_moved = 0
		t.fx_bad = 0
		t.fx_mode = ""
		t.fx_ok = false
		t.fx_yaw = 99
		t.fx_turn = 0
		t.fx_hold = 0
		t.fx_eased = 0
		t.fx_arm = if rand() < 0.5 then K.L_HAND else K.R_HAND
		table.clear(t.fx_arms)
		t.fx_rise = math.min(rand_range(2.5, 4.0), dur * 0.45)
		t.fx_face_t = 0
		if kind == "seize" then
			S.stats.seizures += 1
			t.fx_sound = S.now + rand_range(0.3, 0.9)
			if t.silenced then
				-- out cold, but a seizure grunts and gasps
				W.unsilence(t)
				t.fx_unsilenced = true
			end
		end
	end

	function Fx.stop(t: { [string]: any })
		if t.fx ~= "" and t.fx_mode == "" and t.fx_ok then
			Fx.GAIN[t.fx] = math.clamp(t.fx_gain, 0.05, Fx.SHARE[t.fx] or 1)
		end
		if t.fx_unsilenced then
			t.fx_unsilenced = false
			if t.state == "ko" then
				W.silence(t) -- out cold again: quiet
			end
		end
		t.fx = ""
	end

	-- learns the strength from how far a hand moved in the last check window (this person only)
	function Fx.calibrate(t: { [string]: any }, z: number, want_up: boolean)
		if S.now < t.fx_check then
			return
		end
		t.fx_check = S.now + 0.35
		local moved = math.abs(z - t.fx_last_z)
		if t.fx_last_z ~= 0 then
			local mx = Fx.MAX[t.fx] or 5
			if want_up and moved < 0.02 then
				t.fx_gain = math.min(mx, t.fx_gain * 1.5)
				if t.fx_gain >= mx then
					t.fx_bad += 1
					if t.fx_bad >= 6 and t.fx_mode == "" then
						t.fx_mode = "shake"
						S.force_note = "some: shake"
						log_once("fx_shake", "posturing/seizures: one person's hands didn't move; that person trembles instead")
					end
				end
			elseif moved > 0.3 then
				t.fx_gain = math.max(0.05, t.fx_gain * 0.7)
			else
				t.fx_bad = 0
				t.fx_ok = true
				if S.force_note ~= "working" and moved > 0.04 then
					S.force_note = "working"
					log(string.format("posturing/seizures: pushes on bones work (strength %.2f)", t.fx_gain))
				end
			end
		end
		t.fx_last_z = z
	end

	-- one hand up towards a point over the chest (posturing: both hands; reaching: one, towards you)
	function Fx.lift(t: { [string]: any }, hand: number, tx: number, ty: number, tz: number, power: number): number
		local h = t.handle
		local ok, hx, hy, hz = N.bone_pos(h, hand)
		if not ok then
			return 0
		end
		local err = tz - hz
		local idx = N.bone_index(t, hand)
		if idx < 0 then
			return hz
		end
		local g = t.fx_gain * power
		local up = if err > 0.04 then g * math.min(err, 0.5) * 2 else -g * 0.3 * math.min(-err, 0.3)
		local sx = math.clamp(tx - hx, -0.4, 0.4) * g * 0.8 + rand_range(-0.04, 0.04) * g
		local sy = math.clamp(ty - hy, -0.4, 0.4) * g * 0.8 + rand_range(-0.04, 0.04) * g
		N.push_bone(h, idx, sx, sy, up)
		return hz
	end

	-- One on the back, minus one face down. Reuse this tick's shoulder line.
	function Fx.face_up(t: { [string]: any }, ax: number, ay: number, az: number): number
		if S.now < t.fx_face_t then
			return t.fx_face
		end
		t.fx_face_t = S.now + 1.0
		local h = t.handle
		local okp, px, py, pz = N.bone_pos(h, K.PELVIS)
		local okn, nx, ny, nz = N.bone_pos(h, K.NECK_BONE)
		if okp and okn then
			-- the front of the chest: up the spine, crossed with left shoulder to right shoulder
			local sx, sy, sz = nx - px, ny - py, nz - pz
			local _, _, fz = norm3(sy * az - sz * ay, sz * ax - sx * az, sx * ay - sy * ax)
			t.fx_face = fz
		end
		return t.fx_face
	end

	-- one push for one joint of an arm: towards where it should be, slowed by how fast it moves
	local function arm_push(err: number, now: number, before: number, dt: number, k: number): number
		return math.clamp(err, -0.4, 0.4) * 2.0 * k - math.clamp((now - before) / dt, -4, 4) * 0.15 * k
	end

	Fx.ARMS = { { K.L_UPPERARM, K.L_FOREARM, K.L_HAND }, { K.R_UPPERARM, K.R_FOREARM, K.R_HAND } }

	-- The whole arm, not only the hand: the elbow and the wrist are both pulled to points on a line
	-- from the shoulder. The line swings from where the arm lay (p = 0) to its end direction (p = 1):
	-- posturing, straight up to the sky and a little inwards; a seizure, up and out. A posturing arm
	-- that is fully out is held stiff from then on, trembling a little. Lying face down the arms go
	-- out along the ground instead (never up the back). `tr` is the seizure's trembling.
	-- Returns how high the wrists are (their middle) and how far the lower one is under its point.
	function Fx.arms(t: { [string]: any }, mode: string, p: number, g: number, tr: number): (number, number)
		local h = t.handle
		local ok1, s1x, s1y, s1z = N.bone_pos(h, K.L_UPPERARM)
		local ok2, s2x, s2y, s2z = N.bone_pos(h, K.R_UPPERARM)
		if not (ok1 and ok2) then
			return 0, 0
		end
		local face = Fx.face_up(t, s2x - s1x, s2y - s1y, s2z - s1z)
		local down = face < -0.35
		local mx, my = (s1x + s2x) * 0.5, (s1y + s2y) * 0.5
		local zs, n, short = 0, 0, 0
		for side, bones in Fx.ARMS do
			local sx, sy, sz = s1x, s1y, s1z
			if side == 2 then
				sx, sy, sz = s2x, s2y, s2z
			end
			local oke, ex, ey, ez = N.bone_pos(h, bones[2])
			local okw, wx, wy, wz = N.bone_pos(h, bones[3])
			local ie, iw = N.bone_index(t, bones[2]), N.bone_index(t, bones[3])
			if oke and okw and ie >= 0 and iw >= 0 then
				local st = t.fx_arms[side]
				if st == nil then
					-- the first look: how long the arm is and which way each part points now
					local l1 = math.sqrt((ex - sx) ^ 2 + (ey - sy) ^ 2 + (ez - sz) ^ 2)
					local l2 = math.sqrt((wx - ex) ^ 2 + (wy - ey) ^ 2 + (wz - ez) ^ 2)
					local ux, uy, uz = norm3(ex - sx, ey - sy, ez - sz)
					local fx, fy, fz = norm3(wx - ex, wy - ey, wz - ez)
					st = { l1 = math.clamp(l1, 0.18, 0.42), l2 = math.clamp(l2, 0.18, 0.42), ux = ux, uy = uy, uz = uz,
						fx = fx, fy = fy, fz = fz, ex = ex, ey = ey, ez = ez, wx = wx, wy = wy, wz = wz, t = S.now,
						locked = false }
					t.fx_arms[side] = st
				end
				-- the end direction, from the middle of the shoulders outwards
				local ox, oy = normalize(sx - mx, sy - my)
				local dx, dy, dz = -ox * 0.2, -oy * 0.2, 1.0
				if down then
					dx, dy, dz = ox, oy, -0.1
				elseif mode == "seize" then
					dx, dy, dz = ox * 0.65, oy * 0.65, 0.75
				end
				dx, dy, dz = norm3(dx, dy, dz)
				-- One shoulder leads. Let the wrist follow the elbow, with
				-- both arms arriving at full extension on the original cue.
				local lag = if mode == "posture" and bones[3] ~= t.fx_arm then 0.07 else 0
				local arm = ease((p - lag) / (1 - lag))
				local wrist = ease((p - lag - 0.05) / (0.95 - lag))
				local ux, uy, uz = norm3(lerp(st.ux, dx, arm), lerp(st.uy, dy, arm), lerp(st.uz, dz, arm))
				local fx, fy, fz = norm3(lerp(st.fx, dx, wrist), lerp(st.fy, dy, wrist), lerp(st.fz, dz, wrist))
				local tex, tey, tez = sx + ux * st.l1, sy + uy * st.l1, sz + uz * st.l1
				local wob = if st.locked then math.sin(S.now * 23 + side * 2) * 0.012 else 0
				local twx, twy, twz = tex + fx * st.l2, tey + fy * st.l2, tez + fz * st.l2 + wob
				local dt = math.max(0.005, S.now - st.t)
				local k = if st.locked then 1.6 else 1.0
				local lift = if down then 0 else 0.1 * arm
				local flip = tr * t.fx_flip
				N.push_bone(h, ie, g * arm_push(tex - ex, ex, st.ex, dt, k) + rand_range(-1, 1) * tr,
					g * arm_push(tey - ey, ey, st.ey, dt, k) + rand_range(-1, 1) * tr,
					g * (arm_push(tez - ez, ez, st.ez, dt, k) + lift) + flip)
				N.push_bone(h, iw, g * arm_push(twx - wx, wx, st.wx, dt, k) + rand_range(-1, 1) * tr,
					g * arm_push(twy - wy, wy, st.wy, dt, k) + rand_range(-1, 1) * tr,
					g * (arm_push(twz - wz, wz, st.wz, dt, k) + lift) + flip)
				st.ex, st.ey, st.ez, st.wx, st.wy, st.wz, st.t = ex, ey, ez, wx, wy, wz, S.now
				if mode == "posture" and p >= 1 and not st.locked then
					local miss = math.sqrt((twx - wx) ^ 2 + (twy - wy) ^ 2 + (twz - wz) ^ 2)
					if miss < 0.15 or S.now > t.fx_start + t.fx_rise + 2.0 then
						st.locked = true -- fully out: stiff from now on
					end
				end
				zs += wz
				n += 1
				short = math.max(short, twz - wz)
			end
		end
		if n == 0 then
			return 0, 0
		end
		return zs / n, if down then 0 else short
	end

	-- grunts and gasps during a seizure (rarer as it fades)
	function Fx.grunt(t: { [string]: any }, fade: number)
		if S.now < t.fx_sound or not cfg.pain_sounds then
			return
		end
		t.fx_sound = S.now + rand_range(1.0, 2.2) / math.max(0.3, fade)
		local id = if cfg.snd_gasp > 0 and rand() < 0.45 then cfg.snd_gasp elseif rand() < 0.6 then cfg.snd_moan else cfg.snd_hit
		if id > 0 then
			N.pain(t.handle, id)
		end
	end

	-- Ease the pull in and out. Easing out reduces force so gravity can
	-- lower the arms naturally instead of pulling them back to a saved pose.
	local function effort(t, rise: number, release: number): number
		return ease(math.min((S.now - t.fx_start) / rise, (t.fx_end - S.now) / release))
	end

	-- Use the same rhythm at different frame rates, including the fallback.
	local function tremor(t): number
		local seconds = S.now - t.fx_start
		t.fx_flip = math.sin(seconds * 42 + 0.35 * math.sin(seconds * 5))
		return effort(t, 0.18, math.max(0.5, t.fx_end - t.fx_start) * 0.35)
	end

	function Fx.seize(t: { [string]: any })
		local h = t.handle
		local dur = math.max(0.5, t.fx_end - t.fx_start)
		local fade = tremor(t)
		local rise = math.clamp((S.now - t.fx_start) / (dur * 0.5), 0, 1)
		local g = t.fx_gain * cfg.seizure_force * fade
		local tr = g * 0.35
		-- the whole arms rise slowly, reaching up and out, trembling fast
		local z, short = Fx.arms(t, "seize", rise, g, tr)
		local okp, px, py = N.bone_pos(h, K.PELVIS)
		if okp then
			for _, foot in { K.L_FOOT, K.R_FOOT } do
				local ok, fx, fy = N.bone_pos(h, foot)
				local idx = N.bone_index(t, foot)
				if ok and idx >= 0 then
					local lx, ly = normalize(fx - px, fy - py)
					N.push_bone(h, idx, lx * g * 0.5, ly * g * 0.5, tr * t.fx_flip * 0.6)
				end
			end
		end
		if z ~= 0 and fade >= 1 then
			Fx.calibrate(t, z, rise > 0.3 and short > 0.15)
		end
		Fx.grunt(t, fade)
	end

	-- the fallback for someone whose hands never move: the whole body trembles (seizures only)
	function Fx.shake(t: { [string]: any })
		if t.fx ~= "seize" then
			return
		end
		local fade = tremor(t)
		local f = 0.35 * cfg.seizure_force * fade * t.fx_flip
		N.push(t.handle, rand_range(-0.5, 0.5) * f, rand_range(-0.5, 0.5) * f, f)
		Fx.grunt(t, fade)
	end

	-- Which way a body lies on the ground: the line from the hips to the neck (99: can't tell, as when
	-- sitting up). Rolling over doesn't change it; turning round on the spot does.
	function Fx.spine_yaw(h: string): number
		local ok1, ax, ay = N.bone_pos(h, K.PELVIS)
		local ok2, bx, by = N.bone_pos(h, K.NECK_BONE)
		if not (ok1 and ok2) or (bx - ax) ^ 2 + (by - ay) ^ 2 < 0.04 then
			return 99
		end
		return math.atan2(by - ay, bx - ax)
	end

	-- the smaller turn from one way to another (radians, -pi..pi)
	function Fx.turn_between(a: number, b: number): number
		local d = b - a
		if d > math.pi then
			d -= 2 * math.pi
		elseif d < -math.pi then
			d += 2 * math.pi
		end
		return d
	end

	-- A body that turns round on the spot while its limbs are pushed: the pushes are too strong for how
	-- it lies (on an arm, against a wall). Ease off and pause; the third time, no more pushes for them.
	function Fx.turning(t: { [string]: any }): boolean
		if S.now < t.fx_hold then
			return true
		end
		local gap = S.now - t.fx_yaw_t
		if gap < 0.2 then
			return false
		end
		local yaw, last = Fx.spine_yaw(t.handle), t.fx_yaw
		t.fx_yaw, t.fx_yaw_t = yaw, S.now
		if yaw == 99 or last == 99 or gap > 0.6 then
			return false
		end
		local d = Fx.turn_between(last, yaw)
		if math.abs(d) > 2.0 then
			return false -- a jolt, not a turn
		end
		-- how far it turned lately: the trembling of a seizure goes both ways and cancels out, a body
		-- that keeps turning one way (a sixth of a turn a second or faster) adds up
		t.fx_turn = t.fx_turn * 0.8 + d
		if math.abs(t.fx_turn) < 1.0 then
			return false
		end
		t.fx_turn = 0
		t.fx_eased += 1
		t.fx_gain = math.max(0.05, t.fx_gain * 0.5)
		t.fx_hold = S.now + 1.0
		if t.fx_eased >= 3 then
			t.fx_mode = if t.fx == "seize" then "shake" else "calm"
		end
		log_once("fx_spin", "posturing/seizures: a body began to turn round on the spot; its pushes were eased")
		return true
	end

	-- Guard each side of the face. Use the actual shoulder line, even if
	-- the person rolls onto one side. Never drive a hand through the floor.
	function Fx.cover(t)
		local h = t.handle
		local ok, x, y, z = N.bone_pos(h, K.HEAD_BONE)
		local left, lx, ly, lz = N.bone_pos(h, K.L_UPPERARM)
		local right, rx, ry, rz = N.bone_pos(h, K.R_UPPERARM)
		if not (ok and left and right) then return end
		local ax, ay, az = rx - lx, ry - ly, rz - lz
		local width2 = ax * ax + ay * ay + az * az
		if width2 < 0.01 or width2 > 0.81 then return end
		local side = 0.11 / math.sqrt(width2)
		local power = effort(t, 0.16, 0.32)
		local z1 = Fx.lift(t, K.L_HAND, x - ax * side, y - ay * side, z + math.max(0, 0.08 - az * side), power)
		local z2 = Fx.lift(t, K.R_HAND, x + ax * side, y + ay * side, z + math.max(0, 0.08 + az * side), power)
		if power < 1 then return end
		if z1 ~= 0 and z2 ~= 0 then
			Fx.calibrate(t, (z1 + z2) / 2, math.min(z1, z2) < z - 0.05)
		elseif z1 ~= 0 or z2 ~= 0 then
			local hand = if z1 ~= 0 then z1 else z2
			Fx.calibrate(t, hand, hand < z - 0.05)
		end
	end

	function Fx.tick(t: { [string]: any })
		if t.fx == "" then
			return
		end
		local h = t.handle
		if S.now >= t.fx_end then
			Fx.stop(t)
			return
		end
		if t.mount or t.fall_air or not N.is_ragdoll(h) then
			return
		end
		if t.fx_mode == "shake" then
			Fx.shake(t)
			return
		end
		local kind = t.fx
		-- the body itself stays where it lies
		if S.now >= t.fx_next - 0.5 then
			t.fx_next = S.now + 1.0
			P.queue(h, 0, 0, 0, 0.7, 0.2, 1.0)
		end
		if t.fx_mode == "calm" or Fx.turning(t) then
			return
		end
		if kind == "posture" then
			-- the whole arms come up slowly to the sky, then lock stiff, trembling a little
			local r = math.clamp((S.now - t.fx_start) / math.max(0.5, t.fx_rise), 0, 1)
			local power = effort(t, 0.22, 0.6)
			local z, short = Fx.arms(t, "posture", r, t.fx_gain * cfg.posture_force * power, 0)
			if z ~= 0 and power >= 1 then
				Fx.calibrate(t, z, r > 0.3 and short > 0.15)
			end
		elseif kind == "cover" then
			Fx.cover(t)
		elseif kind == "seize" then
			Fx.seize(t)
		else
			local okc, cx, cy, cz = N.bone_pos(h, K.CHEST)
			if not okc then return end
			if kind == "reach" then
				local dx, dy = normalize(S.px - cx, S.py - cy)
				local power = effort(t, 0.4, 0.55)
				local z = Fx.lift(t, t.fx_arm, cx + dx * 0.3, cy + dy * 0.3, cz + 0.38, power)
				if z ~= 0 and power >= 1 then
					Fx.calibrate(t, z, z < cz + 0.2)
				end
			elseif kind == "sit" then
				Fx.sit(t, cx, cy, cz)
			end
		end
	end

	-- Crawling away (experimental): one hand reaches forward along the ground, the chest is dragged
	-- after it, away from you; a bleeding person leaves drops behind. The pull learns its strength
	-- from how far people really move.
	function Fx.crawl(t: { [string]: any })
		local h = t.handle
		local ok, px, py = N.coords(h)
		if not ok then
			return
		end
		if t.crawl_n > 0 then
			t.crawl_moved += math.sqrt((px - t.crawl_x) ^ 2 + (py - t.crawl_y) ^ 2)
		end
		t.crawl_x, t.crawl_y = px, py
		t.crawl_n += 1
		-- turned round since the last pull instead of moving: the pull is too strong for how they
		-- lie; it eases, and this time they only moan
		local yaw, last = Fx.spine_yaw(h), t.crawl_yaw
		t.crawl_yaw = yaw
		if yaw ~= 99 and last ~= 99 and math.abs(Fx.turn_between(last, yaw)) > 0.7 then
			t.crawl_spun = true
			Fx.CRAWL = math.max(0.5, Fx.CRAWL * 0.75)
			N.voice(t, "moan", 2.0)
			return
		end
		local dx, dy = normalize(px - S.px, py - S.py)
		dx, dy = rotate(dx, dy, rand_range(-0.35, 0.35))
		local g = Fx.CRAWL * cfg.crawl_force
		t.crawl_hand = if t.crawl_hand == K.L_HAND then K.R_HAND else K.L_HAND
		local hi = N.bone_index(t, t.crawl_hand)
		if hi >= 0 then
			N.push_bone(h, hi, dx * g * 1.2, dy * g * 1.2, g * 0.35)
		end
		local ci = N.bone_index(t, K.CHEST)
		if ci >= 0 then
			N.push_bone(h, ci, dx * g, dy * g, g * 0.15)
		end
		P.queue(h, 0, 0, 0, 0.9, 0.3, 1.2) -- slow: no sliding off
		if cfg.bleed_trails and (t.bleed_fast + t.bleed_slow > 0 or t.heavy) then
			local okf, fx, fy, fz = N.feet(h)
			if okf then
				B.trail_drop(t, fx, fy, fz)
			end
		end
		N.voice(t, if rand() < 0.6 then "moan" else "plead", 2.0)
		if t.crawl_n == 6 then
			-- five pulls done: learn from how far they got
			local m = t.crawl_moved
			if m < 0.3 and not t.crawl_spun then
				Fx.CRAWL = math.min(8, Fx.CRAWL * 1.6)
			elseif m > 4.0 then
				Fx.CRAWL = math.max(0.5, Fx.CRAWL * 0.6)
			end
			if Fx.crawl_logs < 3 then
				Fx.crawl_logs += 1
				log(string.format("crawling: moved %.1f m in 5 pulls (pull now %.2f)", m, Fx.CRAWL))
			end
			S.stats.crawls += 1
		end
	end

	-------------------------------------------------------------------------------------------------
	-- Head reflex: a hit to the head makes the hands snap up to it and the knees jerk, once and
	-- quick, then limp. Also on the dying and on people killed a moment ago. (Pushes on the bones.)
	-------------------------------------------------------------------------------------------------
	Rx.GAIN = 0.9 -- learned from how far the hands move
	Rx.logs = 0

	-- t: a watched person or a body entry (both have handle and bix)
	function Rx.maybe(t: { [string]: any }, dead: boolean, force: boolean?)
		if not force and (cfg.head_reflex <= 0 or #S.reflexes >= 6 or S.now - (t.reflex_t or -99) < 0.5
			or not chance(cfg.head_reflex)) then
			return
		end
		t.reflex_t = S.now
		local h = t.handle
		local r = { t = t, h = h, t0 = S.now, until_t = S.now + rand_range(0.28, 0.42), dead = dead, k = rand_range(0.85, 1.15),
			d0 = Rx.hands_off(h) }
		table.insert(S.reflexes, r)
		S.stats.reflexes += 1
		P.queue(h, 0, 0, 0, 1.2, 0.5, 0.8) -- the body itself stays where it is
	end

	-- how far the hands are from the head (average), or -1
	function Rx.hands_off(h: string): number
		local okh, hx, hy, hz = N.bone_pos(h, K.HEAD_BONE)
		if not okh then
			return -1
		end
		local sum, n = 0, 0
		for _, hand in { K.L_HAND, K.R_HAND } do
			local ok, x, y, z = N.bone_pos(h, hand)
			if ok then
				sum += math.sqrt((hx - x) ^ 2 + (hy - y) ^ 2 + (hz - z) ^ 2)
				n += 1
			end
		end
		return if n > 0 then sum / n else -1
	end

	function Rx.update()
		local list = S.reflexes
		local i = 1
		while i <= #list do
			local r = list[i]
			if S.now >= r.until_t or not N.exists(r.h) then
				table.remove(list, i)
				Rx.learn(r)
			else
				Rx.tick(r)
				i += 1
			end
		end
	end

	-- after a reflex: did the hands get to the head? (stronger next time if not, softer if they flew)
	function Rx.learn(r: { [string]: any })
		local d1 = Rx.hands_off(r.h)
		if r.d0 < 0 or d1 < 0 then
			return
		end
		local moved = r.d0 - d1
		if r.dead then
			return -- nothing to learn from a limp body
		end
		if moved < 0.08 then
			Rx.GAIN = math.min(1.6, Rx.GAIN * 1.4)
		elseif d1 > r.d0 + 0.4 then
			Rx.GAIN = math.max(0.2, Rx.GAIN * 0.7)
		end
		if Rx.logs < 3 then
			Rx.logs += 1
			log(string.format("head reflex: hands %.2f m closer to the head (strength now %.2f)", moved, Rx.GAIN))
		end
	end

	function Rx.tick(r: { [string]: any })
		local h = r.h
		if not r.dead and not N.is_ragdoll(h) then
			return
		end
		local okh, hx, hy, hz = N.bone_pos(h, K.HEAD_BONE)
		local okp, px, py = N.bone_pos(h, K.PELVIS)
		if not okh or not okp then
			return
		end
		local el = (S.now - r.t0) / math.max(0.05, r.until_t - r.t0)
		local g = Rx.GAIN * cfg.reflex_force * r.k * (1 - el * 0.6)
		if r.dead then
			g = math.min(g * 0.5, 0.5)
		end
		-- the hands snap to the head
		for _, hand in { K.L_HAND, K.R_HAND } do
			local ok, x, y, z = N.bone_pos(h, hand)
			local idx = N.bone_index(r.t, hand)
			if ok and idx >= 0 then
				local dx, dy, dz = hx - x, hy - y, hz - z
				local d = math.sqrt(dx * dx + dy * dy + dz * dz)
				if d > 0.12 then
					N.push_bone(h, idx, dx / d * g, dy / d * g, dz / d * g + g * 0.2)
				end
			end
		end
		-- the knees jerk up toward the belly
		for _, calf in { K.L_CALF, K.R_CALF } do
			local ok, x, y = N.bone_pos(h, calf)
			local idx = N.bone_index(r.t, calf)
			if ok and idx >= 0 then
				local dx, dy = normalize(px - x, py - y)
				N.push_bone(h, idx, dx * g * 0.6, dy * g * 0.6, g * 0.5)
			end
		end
	end
	-------------------------------------------------------------------------------------------------
	-- Blood: wounds, packs, pools (rationed), bleeding out, hit spots, bodies
	-------------------------------------------------------------------------------------------------
	function B.pack(h: string, idx: number, amount: number)
		local p = PACKS[math.clamp(math.floor(tonumber(idx) or 1), 1, #PACKS)]
		if p == nil or p[2] == 0 or amount <= 0.01 then
			return
		end
		call("PED::APPLY_PED_DAMAGE_PACK", "h,u32,f32,f32->", h, p[2], math.clamp(amount, 0.05, 1.0), 1.0)
	end

	function B.zone_pack(zone: string): number
		if zone == "head" then
			return cfg.pack_face
		elseif zone == "neck" then
			return cfg.pack_big
		end
		return cfg.pack_body
	end

	-- Blood pools and drips are rationed: at most `pool_limit` a minute for everyone together.
	function B.pool_ok(): boolean
		if not cfg.blood_on or not cfg.blood_pools then
			return false
		end
		local list = S.pools
		while #list > 0 and S.now - list[1] > 60 do
			table.remove(list, 1)
		end
		return #list < math.max(0, math.floor(cfg.pool_limit))
	end

	function B.took_pool()
		table.insert(S.pools, S.now)
	end

	-- a pool under a person (the death pool, or one for a heavy wound while they lie there)
	function B.pool_for(t: { [string]: any }, death: boolean)
		if t.pools >= (if death then 2 else 1) or not B.pool_ok() then
			return
		end
		t.pools += 1
		B.took_pool()
		B.add_pools(t.handle)
	end

	-- pools for this one person only (the game's own pools stay off for everyone else)
	function B.add_pools(h: string)
		call("PED::_SET_BLOOD_POOLS_ENABLED_FOR_PED", "h,b->", h, true)
		call("GRAPHICS::_ADD_BLOOD_POOLS_FOR_PED", "h->", h)
	end


	-- One small drop of blood on the ground. Drop type "Small" uses the game's pool with a size
	-- (experimental: what the other values do isn't known); "Pool" is the game's plain pool.
	function B.drop(x: number, y: number, z: number, size: number)
		if cfg.drip_kind == 2 then
			call("GRAPHICS::_ADD_BLOOD_POOL_AT_COORDS", "v3,b->", x, y, z, true)
		else
			local s = math.clamp(size, 0.01, 1.0)
			call("GRAPHICS::_ADD_BLOOD_POOL_AT_COORDS_WITH_PARAMS", "v3,f32,f32,f32,b,f32,b->", x, y, z, s, s, 0.0, true,
				1.0, false)
		end
	end

	-- May a drop go here? Never on top of another one (someone bleeding in place, a crawler who
	-- doesn't get anywhere), not too many around one place, not too many a minute. Yes: it's counted.
	function B.drop_ok(x: number, y: number, z: number, gap: number?): boolean
		if not cfg.blood_on then
			return false
		end
		local list = S.drops
		while #list > 0 and S.now - list[1][4] > K.DROP_KEEP_S do
			table.remove(list, 1)
		end
		local gap2 = (gap or K.DROP_GAP) ^ 2
		local near2 = K.DROPS_NEAR_R * K.DROPS_NEAR_R
		local minute, near = 0, 0
		for _, d in list do
			local dx, dy = d[1] - x, d[2] - y
			local dd = dx * dx + dy * dy
			if dd < gap2 and math.abs(d[3] - z) < 1.5 then
				return false -- one lies there already
			end
			if dd < near2 then
				near += 1
			end
			if S.now - d[4] < 60 then
				minute += 1
			end
		end
		if minute >= K.DROPS_A_MINUTE or near >= K.DROPS_NEAR then
			return false
		end
		table.insert(list, { x, y, z, S.now })
		return true
	end

	-- A beaten face drips (Drips from): a small drop under the head every Drip every seconds. Every
	-- punch to the head starts the time over (Drips for); then it goes on by itself, whatever they do:
	-- fight on, walk off, run, lie there. On the move that leaves a trail.
	function B.face_open(t: { [string]: any })
		if not cfg.face_drips or not cfg.blood_on or t.face_hits < cfg.drip_hits then
			return
		end
		if (t.drip_until or 0) <= S.now then
			t.next_fdrip = S.now + 0.4
			log_once("drips", string.format("blood: a beaten face drips now, about every %.1f s for %.0f s after the last punch",
				cfg.drip_every, cfg.drip_for))
		end
		t.drip_until = S.now + cfg.drip_for
	end

	function B.drip_tick(t: { [string]: any })
		if S.now >= t.next_fdrip and S.now < t.drip_until then
			t.next_fdrip = S.now + math.max(0.3, cfg.drip_every * rand_range(0.85, 1.15))
			B.face_drip(t)
		end
	end

	function B.face_drip(t: { [string]: any })
		if not cfg.face_drips or t.drip_n >= cfg.drip_max then
			return
		end
		local h = t.handle
		local okh, x, y = N.bone_pos(h, K.HEAD_BONE)
		local okf, fx, fy, z = N.feet(h)
		if not okf then
			return
		end
		if not okh or math.abs(x - fx) > 1.4 or math.abs(y - fy) > 1.4 then
			x, y = fx, fy
		end
		x += rand_range(-0.12, 0.12)
		y += rand_range(-0.12, 0.12)
		if not B.drop_ok(x, y, z, K.FACE_GAP) then
			return
		end
		t.drip_n += 1
		B.drop(x, y, z, cfg.drip_size * rand_range(0.7, 1.3))
	end

	-- A small drop under someone bleeding (walking, staggering, crawling): bigger for worse wounds,
	-- a few dozen per person at most (Drops each), rationed for everyone together.
	function B.trail_drop(t: { [string]: any }, x: number?, y: number?, z: number?)
		if t.trail_n >= cfg.trail_max then
			return
		end
		if x == nil or y == nil or z == nil then
			local ok, fx, fy, fz = N.feet(t.handle)
			if not ok then
				return
			end
			x, y, z = fx, fy, fz
		end
		local dx, dy = x + rand_range(-0.12, 0.12), y + rand_range(-0.12, 0.12)
		if not B.drop_ok(dx, dy, z) then
			return
		end
		t.trail_n += 1
		local worse = math.clamp((t.bleed_fast + t.bleed_slow) / 0.02, 0.6, 1.6)
		B.drop(dx, dy, z, cfg.drip_size * worse * rand_range(0.6, 1.1))
	end

	-- a little blood coughed up in front of them (a hard punch in the gut)
	function B.spit(t: { [string]: any })
		if not cfg.face_drips then
			return
		end
		local ok, x, y = N.offset(t.handle, 0.0, 0.45, 0.0)
		local okf, _, _, z = N.feet(t.handle)
		if ok and okf and B.drop_ok(x, y, z) then
			B.drop(x, y, z, cfg.drip_size * 1.4)
		end
	end

	-- the face of someone being punched or hit with a bat: a little more each time, up to Face max
	function B.face(t: { [string]: any }, step: number, cap: number)
		if not cfg.blood_on or not cfg.face_blood then
			return
		end
		if t.face < cap then
			t.face = math.min(cap, t.face + step)
		end
		if t.face - t.face_shown >= 0.12 then
			t.face_shown = t.face
			B.pack(t.handle, cfg.pack_face, t.face * cfg.blood_amount)
		end
	end

	-- Blood for a hit on a living person. Fists: a bit on the face, nothing else. Bats: faces, and the
	-- same spot hit again opens. Knives and guns: wounds that bleed, arteries, the heart.
	function B.on_hit(t: { [string]: any }, hit: { [string]: any })
		local h = t.handle
		local zone = hit.zone
		local cls = hit.cls
		local amt = cfg.blood_amount
		local head = zone == "head" or zone == "neck"
		if cls == "fist" then
			if head then
				-- the face shows it after a few punches, more with each
				t.face_hits += 1
				if t.face_hits >= cfg.face_from then
					B.face(t, 0.08, cfg.face_max)
				end
				B.face_open(t)
			end
			return
		end
		if cls == "car" then
			return -- the car code bloodies them once they land
		end
		if cls == "blunt" and head then
			t.face_hits += 3 -- a bat opens a face sooner
			B.face(t, 0.15, math.max(cfg.face_max, 0.9))
			B.face_open(t)
		end
		-- hit spots (bats, knives, guns): the same spot again and again opens up
		local add = if cls == "blade" then 2 else 1
		t.spots[zone] = (t.spots[zone] or 0) + add
		local n = t.spots[zone]
		local need = math.max(1, math.floor(cfg.spot_hits))
		if cfg.spot_bleed and hit.by_player and n >= need then
			local opened = n - add < need
			if cfg.bleed_on and opened then
				t.bleed_slow += if head then 0.006 else 0.004
			end
			if cfg.blood_on and (opened or cls ~= "blunt") then
				B.pack(h, B.zone_pack(zone), math.min(1, 0.35 + 0.1 * (n - need)) * amt)
			end
			if opened then
				S.stats.cuts += 1
				if cfg.log_hits then
					log(string.format("hit spot opened: %s (%d hits)", zone, n))
				end
			end
		end
		if cls == "blunt" then
			return
		end
		-- bullet and knife wounds
		t.wounds += 1
		t.heavy = t.heavy or zone == "neck"
		if cfg.blood_on then
			B.pack(h, B.zone_pack(zone), (if zone == "neck" then 1.0 else 0.55) * amt)
		end
		if cfg.bleed_on then
			local bone = hit.bone or 0
			local more = math.max(0, (hit.wm or Wp.ONE).bleed) -- the gun's bleeding (Guns tab)
			if zone == "neck" and rand() < cfg.neck_artery then
				t.bleed_fast += 0.10 * more
				hit.artery = true
			elseif zone == "leg" and rand() < cfg.artery_chance * (if K.THIGH[bone] then 1.0 else 0.4) then
				t.bleed_fast += 0.045 * more
				hit.artery = true
			elseif zone == "arm" and rand() < cfg.artery_chance * (if K.UPPER_ARM[bone] then 0.7 else 0.3) then
				t.bleed_fast += 0.03 * more
				hit.artery = true
			else
				-- more wounds add up, each a little less, never past the cap
				local fade = math.max(0.3, 0.7 ^ (t.wounds - 1))
				t.bleed_slow = math.min(K.BLEED_CAP, t.bleed_slow
					+ (K.BLEED_RATE[zone] or 0.008) * (if cls == "blade" then 0.8 else 1.0) * fade * more)
			end
			if zone == "chest" and rand() < cfg.heart_chance then
				hit.heart = true
				if t.heart_t < 0 then
					t.heart_t = S.now + rand_range(cfg.heart_min_s, cfg.heart_max_s)
				end
			end
			if hit.artery or hit.heart then
				t.heavy = true
			end
		end
	end

	-- Bleeding, every world update: drips and the health it costs. People on their feet (or out cold)
	-- lose real health; running and fighting makes it faster. Low enough, they give out: down on the
	-- ground or passed out (Badly wounded). Who lives and who dies was rolled already: bleeding never
	-- kills someone who will live, and never makes someone on the ground die sooner (only an artery
	-- can bring a fatal end closer).
	function B.bleed(t: { [string]: any }, dtw: number)
		if not cfg.bleed_on then
			return
		end
		local rate = t.bleed_fast + t.bleed_slow
		if rate <= 0 or dtw <= 0 then
			return
		end
		if cfg.bleed_clot and t.bleed_slow > 0 then
			t.bleed_slow *= math.exp(-dtw / 45)
			if t.bleed_slow < 0.0008 then
				t.bleed_slow = 0
			end
		end
		rate *= math.max(0, cfg.bleed_speed)
		if rate <= 0 then
			return
		end
		local h = t.handle
		local st = t.state
		-- one pool under someone lying with a bad wound; small drops under someone on the move (more
		-- often for worse wounds: arteries about every half second, light wounds every few seconds)
		if st == "downed" or st == "ko" or (st == "fade" and t.phase == "lie") then
			if t.heavy and (rate >= 0.012 or st == "fade") and S.now >= t.next_drip then
				t.next_drip = S.now + rand_range(3.0, 6.0)
				B.pool_for(t, false)
			end
		elseif cfg.bleed_trails and S.now >= t.next_trail then
			t.next_trail = S.now + math.clamp(0.012 / math.max(rate, 0.0005), 0.35, 5.0) * rand_range(0.7, 1.3)
			if N.speed(h) > 0.4 or st == "dying" or st == "buckle" or st == "daze" or st == "rocked" or st == "fade" then
				B.trail_drop(t)
			end
		end
		if st == "dying" or st == "downed" or st == "head" or st == "car" or st == "fade" or (st == "ko" and t.ko_dies) then
			if st == "downed" and t.fatal and t.bleed_fast > 0 then
				t.end_t = math.min(t.end_t, S.now + math.clamp(1.2 / rate, 8, 90))
			end
			return
		end
		local watching = st == "watch"
		local upright = watching or st == "panic" or st == "shock" or st == "rocked"
		if upright and (S.now - t.last_punch < 3 or N.speed(h) > 2.5) then
			rate *= math.max(1, cfg.exert)
		end
		local realmax = T.real_max(t)
		t.bleed_acc += rate * realmax * dtw
		if t.bleed_acc < 1 then
			return
		end
		local n = math.floor(t.bleed_acc)
		t.bleed_acc -= n
		local hp = N.health(h)
		if hp == nil then
			return
		end
		-- people who will live keep a little
		local floor = if t.live then t.buffer + math.max(2, math.floor(realmax * 0.05)) else t.buffer
		n = math.min(n, hp - floor)
		if n <= 0 then
			return
		end
		hp -= n
		N.set_health(h, hp)
		t.last_hp = hp
		local real = hp - t.buffer
		if real <= 0 then
			S.stats.bled += 1
			if st == "ko" then
				W.collapse(t, 0, "bled out while out cold", nil, nil, true)
			else
				W.collapse(t, 0.2, "bled out")
			end
			return
		end
		-- too weak to go on
		if cfg.wound_on and not t.live and (upright or st == "daze" or st == "stun") and real < realmax * cfg.wound_down_at
			and not T.on_ground(t) and not F.clinched(t) then
			if not watching then
				T.release(t)
				t.state = "watch"
			end
			W.give_out(t, "lost too much blood")
		end
	end

	-- Bodies: heavy wounds spread one more pool; shots into a body can bleed it more (capped).
	function B.add_corpse(t: { [string]: any })
		local h = t.handle
		if S.corpse_set[h] or (not cfg.corpse_bleed and not cfg.spot_bleed) then
			return
		end
		if #S.corpses >= K.MAX_CORPSES then
			local old = table.remove(S.corpses, 1)
			if old ~= nil then
				S.corpse_set[old.handle] = nil
			end
		end
		S.corpse_set[h] = true
		table.insert(S.corpses, {
			handle = h,
			until_t = S.now + K.CORPSE_S,
			spots = t.spots or {},
			heavy = t.heavy or t.bleed_fast > 0,
			pools = t.pools or 0,
			hits = 0,
			next_pool = S.now + 6.0,
			next_hit = 0,
			died_t = t.died_t or S.now, -- the head reflex only works on someone killed a moment ago
			bix = t.bix or {},
			reflex_t = t.reflex_t or -99,
			killed = t.let_go == true, -- (by the mod)
		})
		call("ENTITY::CLEAR_ENTITY_LAST_DAMAGE_ENTITY", "h->", h)
	end

	-- a body found by the scans (killed before we watched it): only shots into it count
	function B.add_body(h: string)
		U.count_kill(h, nil, nil)
		if S.corpse_set[h] or not cfg.spot_bleed or N.dist(h) > 40 then
			return
		end
		-- killed a moment ago? (the game's clock)
		local died = S.now - 30
		local okt, tod = call("PED::GET_PED_TIME_OF_DEATH", "h->i32", h)
		if okt and type(tod) == "number" and tod > 0 and S.gt_last ~= nil and S.gt_last - tod >= 0 then
			died = S.now - (S.gt_last - tod) / 1000
		end
		B.add_corpse({ handle = h, spots = {}, heavy = false, bleed_fast = 0, pools = 2, died_t = died })
		if S.now - died < 4 then
			B.laid(h, false, 0)
		end
	end

	function B.corpse_tick(c: { [string]: any })
		local h = c.handle
		if c.heavy and cfg.corpse_bleed and c.pools < 2 and S.now >= c.next_pool then
			c.next_pool = S.now + 999
			if B.pool_ok() then
				c.pools += 1
				B.took_pool()
				B.add_pools(h)
			end
		end
		local ok, hit = call("ENTITY::HAS_ENTITY_BEEN_DAMAGED_BY_ENTITY", "h,h,b,b->b", h, S.player or ZERO_HANDLE, true,
			true)
		if not ok or hit ~= true then
			return
		end
		call("ENTITY::CLEAR_ENTITY_LAST_DAMAGE_ENTITY", "h->", h)
		-- the record can stay set on a body: count a hit only while you are really firing or swinging
		local cls = S.weapon_cls
		local firing = S.now - S.shot_t < 0.5
		local swinging = cls ~= "gun" and S.now - S.melee_t < 1.0 and N.dist(h) < 3.0
		if S.now < c.next_hit or not (firing or swinging) then
			return
		end
		c.next_hit = S.now + 0.35
		c.hits += 1
		c.until_t = math.max(c.until_t, S.now + 20)
		local bone = N.last_bone(h)
		local zone = (if bone ~= nil then BONE_ZONE[bone] else nil) or "body"
		if cfg.anti_launch and (firing or swinging) then
			B.laid(h, true, 0) -- a bullet jolts a body, it doesn't throw it
		end
		if zone == "head" and firing and S.now - c.died_t < 1.5 then
			Rx.maybe(c, true) -- the nerves still answer: the hands snap to the head
		end
		if c.hits > 10 or not cfg.blood_on or cls == "fist" or (cls == "gun" and S.shot_nl ~= nil) then
			return
		end
		local add = if cls == "blade" then 2 else 1
		c.spots[zone] = (c.spots[zone] or 0) + add
		local n = c.spots[zone]
		local amt = cfg.blood_amount
		if firing or cls == "blade" then
			B.pack(h, B.zone_pack(zone), 0.5 * amt)
		end
		if cfg.spot_bleed and n >= math.max(1, math.floor(cfg.spot_hits)) then
			B.pack(h, B.zone_pack(zone), math.min(1, 0.4 + 0.1 * n) * amt)
			if c.pools < 2 and B.pool_ok() then
				c.pools += 1
				B.took_pool()
				B.add_pools(h)
			end
		end
		if cfg.log_hits then
			log(string.format("body hit: %s (%d there)", zone, n))
		end
	end

	-------------------------------------------------------------------------------------------------
	-- Bodies lie still. Everything that was pushing someone ends with them, and for a while the mod looks
	-- at each fresh body: one that suddenly slides off or spins (a late push, the game's own jolt, a
	-- bullet) is held where it is. People still falling over, falling from somewhere, thrown by a car or
	-- an explosion, and bodies you carry are left alone. Only with Anti-launch on (World tab).
	-------------------------------------------------------------------------------------------------
	B.fresh = {} :: { { [string]: any } }
	B.FRESH_S = 12.0

	-- someone died, or their body was hit. lying: down already, so nothing should move them
	function B.laid(h: string, lying: boolean, free_until: number)
		P.cut(h)
		for i = #S.reflexes, 1, -1 do
			if S.reflexes[i].h == h then
				table.remove(S.reflexes, i)
			end
		end
		if not cfg.anti_launch or C.blocked(h) then
			return
		end
		local f
		for _, b in B.fresh do
			if b.h == h then
				f = b
			end
		end
		if f == nil then
			if #B.fresh >= 8 then
				table.remove(B.fresh, 1)
			end
			f = { h = h, t0 = S.now, next = 0, held = 0, logged = false }
			table.insert(B.fresh, f)
		end
		f.lying = lying
		f.until_t = S.now + B.FRESH_S
		f.next = math.max(S.now + 0.1, free_until)
		if lying and S.now >= free_until then
			B.still(h, 0.8)
		end
	end

	-- hold a body where it is for s seconds: no sliding, no turning
	function B.still(h: string, s: number)
		P.queue(h, 0, 0, 0, 0.45, 0.1, s)
		for _, p in S.pushes do
			if p.handle == h then
				p.spin_until = math.max(p.spin_until or 0, S.now + s)
			end
		end
	end

	-- true: carry on looking at this body
	function B.fresh_check(f: { [string]: any }): boolean
		local h = f.h
		if not N.exists(h) then
			return false
		end
		local vx, vy, vz = N.velocity(h)
		local hs = math.sqrt(vx * vx + vy * vy)
		local okw, wx, wy, wz = call("ENTITY::GET_ENTITY_ROTATION_VELOCITY", "h->v3", h)
		local w = if okw and vector_ok(wx, wy, wz) then math.sqrt(wx * wx + wy * wy + wz * wz) else 0
		local over = not f.lying and S.now - f.t0 < 2.0 -- still falling over: that's faster
		if hs < (if over then 2.8 else 1.3) and w < (if over then 9 else 3.0) and vz < 1.5 then
			return true
		end
		-- falling from somewhere, blown away, or on the move because of you
		if vz < -1.5 or hs > 10 or vz > 7 then
			f.next = S.now + 0.8
			return true
		end
		if N.flag("ENTITY::IS_ENTITY_ATTACHED", h) then
			return false -- picked up
		end
		local near = N.dist(h)
		if near < 12 and S.in_vehicle then
			f.next = S.now + 0.5
			return true
		elseif near < 1.6 and S.player ~= nil and N.speed(S.player) > 0.7 and S.now - S.shot_t > 1 and S.now - S.melee_t > 1 then
			return true -- you drag it, or walk into it
		end
		f.held += 1
		B.still(h, 0.5)
		if f.held == 1 then
			S.stats.stilled += 1
		end
		if cfg.log_hits and not f.logged then
			f.logged = true
			log(string.format("body held still: it slid at %.1f m/s and turned at %.1f, %.1f s after it died", hs, w,
				S.now - f.t0))
		else
			log_once("fresh", string.format("bodies: one that slid off or spun after it died was held still (%.1f m/s, turn %.1f)",
				hs, w))
		end
		return f.held < 40
	end

	function B.fresh_tick()
		local list = B.fresh
		for i = #list, 1, -1 do
			local f = list[i]
			if S.now >= f.until_t then
				table.remove(list, i)
			elseif S.now >= f.next then
				f.next = S.now + 0.1
				if not B.fresh_check(f) then
					table.remove(list, i)
				end
			end
		end
	end

	function B.update_corpses()
		B.fresh_tick()
		local list = S.corpses
		local budget = math.min(2, #list)
		while budget > 0 and #list > 0 do
			budget -= 1
			S.corpse_i = S.corpse_i % #list + 1
			local c = list[S.corpse_i]
			if S.now >= c.until_t or not N.exists(c.handle) or N.dist(c.handle) > 80 then
				S.corpse_set[c.handle] = nil
				table.remove(list, S.corpse_i)
			else
				B.corpse_tick(c)
			end
		end
	end

	-------------------------------------------------------------------------------------------------
	-- Fights: fists and bats
	-------------------------------------------------------------------------------------------------
	-- In a fist fight people keep their feet: no ragdoll from punches for a moment (our own falls
	-- still happen: N.ragdoll lifts this first).
	function F.lock(t: { [string]: any })
		t.lock_until = S.now + 4.0
		if not cfg.fight_on or not cfg.fight_stand or t.rag_lock or t.low then
			return
		end
		t.rag_lock = true
		call("PED::SET_PED_CAN_RAGDOLL", "h,b->", t.handle, false)
	end

	function F.unlock(t: { [string]: any })
		t.rag_lock = false
		call("PED::SET_PED_CAN_RAGDOLL", "h,b->", t.handle, true)
	end

	-- The most health one punch takes: little enough that a fight ends with the counted knockout, and not with a
	-- lucky number of the game's (4 to 90 a punch, the most on the ground).
	function F.punch_cap(t: { [string]: any }): number
		local part = math.clamp(0.65 / math.max(1, t.need_fist or 25), 0.015, 0.04)
		return math.max(1, math.floor(T.real_max(t) * part * math.max(1, cfg.fist_damage / 0.3) + 0.001))
	end

	-- The game's knockout in one blow. In a fight that's already going it counts as one hard punch: down
	-- for a moment, then up again. On someone who never saw it coming, it stays what it is. True when it
	-- became a hard punch.
	F.NEAR = 0.8 -- nearly out: this much of a knockout is in
	function F.hard_blow(t: { [string]: any }, hit: { [string]: any }): boolean
		if (hit.cls ~= "fist" and hit.cls ~= "blunt") or not cfg.fight_on or not cfg.ko_on or not cfg.fist_ko then
			return false
		end
		if t.state == "watch" and t.punches < 1 and F.unaware(t) then
			return false
		end
		-- nearly out already, choked out or thrown in a hold: that's a knockout
		if F.held(t) or (hit.cls == "fist" and (t.ko_frac >= F.NEAR
			or N.flag("PED::IS_PED_BEING_STEALTH_KILLED", t.handle))) then
			return false
		end
		hit.takedown, hit.soft = false, true
		t.unko_until = S.now + 4.0
		return true
	end

	-- The game may have put them in its own knocked-out state with that blow: out of it again.
	function F.unko_tick(t: { [string]: any })
		if S.now >= (t.unko_next or 0) then
			t.unko_next = S.now + 0.25
			if not t.unko_own and F.held(t) then
				t.unko_until = nil -- you have hold of them now: what the game makes of that stands
				return
			end
			if F.game_out(t) then
				call("PED::_REMOVE_KNOCKED_OUT_STATE", "h->", t.handle)
				if not t.unko_own then
					log_once("unko", "fight: the game had knocked someone out with one punch; the fight goes on")
				end
			end
		end
		if S.now >= t.unko_until then
			t.out_stuck = t.unko_own and F.game_out(t) -- the game's word for it stays: no use asking again
			t.unko_until, t.unko_own = nil, nil
		end
	end

	-- does the game itself have them knocked out?
	function F.game_out(t: { [string]: any }): boolean
		return not t.out_stuck and N.flag("PED::WAS_PED_KNOCKED_OUT", t.handle)
	end

	-- The game's critical hits are off for people the mod watches. Next to them with bare hands they're allowed:
	-- a knockout from behind or in a hold may be one of those.
	function F.rules(t: { [string]: any })
		t.rule_next = S.now + (if (t.off or 0) > 20 and not t.near then 1 else 0.3)
		local near = not S.in_vehicle and ((S.weapon_cls == "fist" and N.dist(t.handle) < (if t.near then 9 else 6))
			or F.clinched(t))
		if near == (t.near == true) then
			return
		end
		t.near = near
		if near then
			T.flag_off(t, "crit")
		elseif cfg.guard_on then
			T.flag_on(t, "crit")
		end
	end

	-- The game's knockouts are allowed again: for the last punch, and for everything while you hold them.
	function F.free(t: { [string]: any }, hold: boolean?)
		t.freed = true
		T.flag_off(t, "knockout")
		if hold then
			T.flag_off(t, "finisher")
		end
		if t.rag_lock then
			F.unlock(t)
		end
	end

	-- can this punch be the game's own knockout? At its line, or with no hidden health
	function F.at_line(t: { [string]: any }): boolean
		return cfg.fight_on and (t.low == true or t.buffer < 1000)
	end

	-- can the last punch be the game's own knockout?
	function F.own_line(): boolean
		return T.line_ok ~= false and cfg.fight_on and cfg.ko_on and cfg.fist_ko
	end

	-- One punch short of a knockout: the next one can be the game's. What the mod leaves to luck (a one-punch
	-- knockout, the last bit while they're rocked, a delayed one) is rolled here, that one punch ahead.
	function F.ripen(t: { [string]: any }, head: boolean)
		local st = t.state
		if t.low or not F.own_line() or (st ~= "watch" and st ~= "rocked" and st ~= "daze") then
			return
		end
		local left = 1 - t.ko_frac - 1.3 / math.max(1, t.need_fist)
		local floor = if t.buffer < 1000 then t.owned_max / 3 else 0 -- without hidden health that line comes first
		if T.real(t) > floor + F.punch_cap(t) * 1.5 and not (head and chance(cfg.ko_lucky)) then
			if left > 0 and not (st == "rocked" and head and left < 0.15 and chance(0.3)) then
				return
			elseif st == "watch" then
				if t.ko_slow == nil then
					t.ko_slow = chance(cfg.ko_delay)
				end
				if t.ko_slow then
					return -- out on their feet first (F.knockout)
				end
			end
		end
		F.ripe(t)
	end

	function F.ripe(t: { [string]: any })
		if F.own_line() and (t.buffer < 1000 or T.lower(t)) then
			F.free(t)
		end
	end

	-- You have hold of them: the game's rules, so choking them out or throwing them ends the way it does in the
	-- game. True when that knocked them out.
	function F.hold_tick(t: { [string]: any }): boolean
		if not t.freed then
			F.free(t, true)
		end
		if not cfg.fight_on then
			t.own_t = S.now
			T.strip(t)
			return S.tracked[t.handle] ~= t
		end
		if S.now >= (t.out_next or 0) then
			t.out_next = S.now + 0.2
			if F.game_out(t) then
				F.game_ko(t)
				return true
			end
		end
		return false
	end

	-- a punch in the game's own fight ("Better fist fights: Off"): the mod only adds the blood
	function F.leave(t: { [string]: any }, hit: { [string]: any }): boolean
		t.own_t = S.now
		if not t.bare then
			F.free(t, true)
			T.strip(t)
			if S.tracked[t.handle] == t and not t.bare then
				return false
			end
		end
		S.last_event = "punch (" .. hit.zone .. ")"
		return true
	end

	-- The game knocked them out: its yellow marker, and to the game they are out cold. The mod's knockout
	-- (arms up, a seizure, coming round) plays on top.
	function F.game_ko(t: { [string]: any }, hit: { [string]: any }?)
		F.own_seen(t)
		if hit ~= nil then
			t.punches += 1
			t.last_punch = S.now
			B.on_hit(t, hit)
		end
		t.let_go, t.ko_pending = true, false
		t.hard_fall = cfg.hard_fall and not F.held(t) and F.facing(t)
		W.start_ko(t, "fist", if F.held(t) then "knocked out in a hold" else "knocked out", t.state == "daze" and t.fatal)
		F.ko_fx()
	end

	function F.own_seen(t: { [string]: any })
		t.ko_look, t.game_ko = nil, true
		T.line_ok, T.line_miss = true, 0
		log_once("game_ko", "fight: a knockout is the game's own now too (its yellow marker)")
	end

	-- They died at the game's line, of a punch: here that line kills instead of knocking out. Never again, then.
	function F.line_kills(t: { [string]: any })
		if not t.low or T.line_ok ~= nil or t.state == "ko" or S.weapon_cls ~= "fist" or S.in_vehicle then
			return
		end
		local ok, src = call("PED::GET_PED_SOURCE_OF_DEATH", "h->h", t.handle)
		if ok and src ~= S.player then
			return -- someone else did it
		end
		T.line_ok = false
		log("fight: a last punch kills here instead of knocking out, so from now on the mod does the knockouts alone")
	end

	-- a last punch landed: the game may take a moment to say so
	function F.look(t: { [string]: any })
		if F.game_out(t) then
			if t.state == "watch" or t.state == "rocked" or t.state == "daze" then
				F.game_ko(t)
			else
				F.own_seen(t)
			end
		elseif S.now >= t.ko_look then
			t.ko_look = nil
			if t.ko_fair then -- (a punch to the head, standing, clearly past the line)
				T.line_miss += 1
			end
			if T.line_ok == nil and T.line_miss >= 4 then
				T.line_ok = false
				log("fight: the game makes no knockout of the last punch here, so the mod does it alone")
			end
		end
	end

	-- They wake up: out of the game's knockout as well, and the hidden health goes back up.
	function F.come_round(t: { [string]: any })
		if not t.low and not t.game_ko then
			return
		end
		if F.game_out(t) then
			call("PED::_REMOVE_KNOCKED_OUT_STATE", "h->", t.handle)
		end
		t.ko_look, t.game_ko, t.ko_slow, t.nl_look, t.nl_low = nil, nil, nil, nil, nil
		t.unko_until, t.unko_own = S.now + 3.0, true
		T.raise(t)
	end

	-- Punches stopped, a weapon in your hand, or the hold is over: the mod's rules again.
	function F.settle(t: { [string]: any })
		local armed = S.weapon_cls ~= "fist" or S.in_vehicle
		-- at the game's line its knockout can come with a punch that takes nothing more
		if t.low and not t.nl_low and not armed and S.now >= (t.out_next or 0)
			and (t.state == "watch" or t.state == "rocked" or t.state == "daze") then
			t.out_next = S.now + 0.15
			if F.game_out(t) then
				F.game_ko(t)
				return
			end
		end
		if t.low and not t.nl_low and t.state ~= "ko" and (armed or T.line_ok == false or S.now - t.last_punch > 8) then
			T.raise(t)
		elseif t.bare and S.now >= (t.bare_next or 0) and (armed or S.now - t.own_t > 8) and not F.held(t) then
			t.bare_next = S.now + 0.5
			if not (F.game_out(t) and T.on_ground(t)) then
				T.clothe(t)
			end
		end
		if S.tracked[t.handle] == t and t.freed and not t.low and not t.bare and t.state ~= "ko" and not F.held(t) then
			t.freed = nil
		end
	end

	-- a hard punch: off their feet for a moment, a good deal closer to a knockout, then back up
	function F.floored(t: { [string]: any }, hit: { [string]: any })
		t.ko_frac += 1.5 / math.max(1, if hit.cls == "fist" then t.need_fist else t.need_bat)
		F.almost(t)
		F.tire(t, 0.1)
		if t.ko_frac >= 1 then
			F.knockout(t, if hit.cls == "blunt" then "bat" else "fist", "knocked out")
			return
		end
		W.fall(t, rand_range(1100, 2000), cfg.lurch_force * 0.5)
		t.floor_until = S.now + 3.0
		N.voice(t, "hit", 0.4)
		S.last_event = "floored by a hard punch, gets back up"
	end

	-- Fights back, and keeps at it: the game's own "run from a losing fight" is off for them until they
	-- give up or the mod lets them go.
	function F.fight(t: { [string]: any })
		local h = t.handle
		if S.player == nil then
			return
		end
		if not t.brave_on then
			t.brave_on = true
			call("PED::SET_PED_COMBAT_ATTRIBUTES", "h,i32,b->", h, 7, true) -- always fights
			call("PED::SET_PED_COMBAT_ATTRIBUTES", "h,i32,b->", h, 43, true) -- doesn't run from it
		end
		t.fought_back = true
		t.fight_next = S.now + 1.5
		N.fight(h, S.player)
	end

	function F.calm(t: { [string]: any })
		if t.brave_on then
			t.brave_on = false
			call("PED::SET_PED_COMBAT_ATTRIBUTES", "h,i32,b->", t.handle, 7, false)
			call("PED::SET_PED_COMBAT_ATTRIBUTES", "h,i32,b->", t.handle, 43, false)
		end
	end

	-- in a fight with you: after a fall, a wobble or a lost task they come at you again
	function F.keep_fighting(t: { [string]: any })
		if S.now < (t.fight_next or 0) or S.player == nil then
			return
		end
		t.fight_next = S.now + 1.0
		if N.dist(t.handle) > 15 or not T.upright(t) then
			return
		end
		local ok, on = call("PED::IS_PED_IN_COMBAT", "h,h->b", t.handle, S.player)
		if ok and on ~= true then
			F.fight(t)
		end
	end

	-- You have hold of them, or they of you (the game's grapple, standing or on top, whatever is in your hand).
	-- Nothing of the mod may throw them off their feet then: it pulled you apart and ended it.
	function F.clinched(t: { [string]: any }): boolean
		if not F.grabbing() then
			return false
		end
		if S.now >= (t.clinch_next or 0) then
			t.clinch_next = S.now + 0.05
			t.clinch = N.dist(t.handle) < 2.2 and ((F.grab and N.flag("PED::GET_PED_IS_BEING_GRAPPLED", t.handle))
				or (F.caught and N.flag("PED::GET_PED_IS_GRAPPLING", t.handle)))
		end
		if t.clinch then
			t.held_t = S.now
		end
		return t.clinch == true
	end

	-- do you have hold of anyone, or anyone of you?
	F.grab_next, F.grab, F.caught = 0, false, false
	function F.grabbing(): boolean
		if S.player == nil or S.in_vehicle then
			return false
		end
		if S.now >= F.grab_next then
			F.grab_next = S.now + (if F.grab or F.caught or S.now - S.melee_t < 3 then 0.03 else 0.1)
			F.grab = N.flag("PED::GET_PED_IS_GRAPPLING", S.player)
			F.caught = N.flag("PED::GET_PED_IS_BEING_GRAPPLED", S.player)
		end
		return F.grab or F.caught
	end

	-- in your hold, or just thrown or let go
	function F.held(t: { [string]: any }): boolean
		return F.clinched(t) or S.now - (t.held_t or -9) < 1.5
	end

	-- While the hold lasts, what the mod had going with them waits. Someone who was to die still does.
	function F.wait(t: { [string]: any }): boolean
		local st = t.state
		if st == "ko" or st == "downed" or st == "car" or (st == "fade" and t.phase == "lie") or not F.clinched(t) then
			return false
		end
		if S.now >= (if st == "dying" then t.dying_end elseif (st == "head" or st == "daze") and t.fatal then t.end_t
			else math.huge) then
			W.collapse(t, 0, "died in a hold")
		end
		return true
	end

	-- Shot, stabbed or hit with a gun in a hold (a human shield, or someone who grabbed you): it hurts and it
	-- bleeds, and you stay together. A shot to the head, or the end of their health, ends it.
	function F.hold_hit(t: { [string]: any }, hit: { [string]: any }, hp: number)
		log_once("hold_hit", "a hit in a hold: they stay on their feet until it ends")
		B.on_hit(t, hit)
		local blow = hit.cls == "blunt" or hit.cls == "fist"
		if blow then
			t.punches += 1
			t.last_punch = S.now
			F.ko_points(t, hit)
			if cfg.ko_on and (t.ko_frac >= 1 or (hit.takedown and hit.crit)) then
				t.let_go = true
				W.start_ko(t, if hit.cls == "blunt" then "bat" else "fist", "knocked out in a hold")
				return
			end
		end
		if hit.takedown or hp - t.buffer <= 0 or (not blow and (hit.zone == "head" or hit.zone == "neck")) then
			W.collapse(t, 0, "killed in a hold")
			return
		end
		N.voice(t, "scream", 0.6)
		S.last_event = "hit in a hold (" .. hit.zone .. ")"
	end

	-- a punch while you hold them: it hurts, bleeds and counts, and only the knockout itself ends it
	function F.clinch_hit(t: { [string]: any }, hit: { [string]: any }, hp: number)
		log_once("clinch", "fight: punches in a hold are counted, nothing pulls you apart until the knockout")
		t.punches += 1
		t.last_punch = S.now
		B.on_hit(t, hit)
		F.ko_points(t, hit, if hit.soft then 2 else 1)
		F.tire(t, 0.04)
		if cfg.ko_on and cfg.fist_ko and (t.ko_frac >= 1 or hp - t.buffer <= 1 or hit.takedown) then
			t.let_go = true
			W.start_ko(t, "fist", "knocked out in a hold")
			F.ko_fx()
			return
		elseif hp - t.buffer <= 0 then
			t.let_go = true
			W.collapse(t, 0, "beaten to death in a hold")
			return
		end
		N.voice(t, "hit", 0.6)
		S.last_event = "punched in a hold (" .. hit.zone .. ")"
	end

	function F.ko_points(t: { [string]: any }, hit: { [string]: any }, mult: number?)
		if not cfg.ko_on or (hit.cls ~= "fist" and hit.cls ~= "blunt") then
			return
		end
		local need = math.max(1, if hit.cls == "fist" then t.need_fist else t.need_bat)
		local pts = 0.0
		if hit.zone == "head" or hit.zone == "neck" then
			pts = 1.0
		elseif hit.zone ~= "arm" and hit.zone ~= "leg" then
			pts = cfg.ko_body
		end
		t.ko_frac += pts * (mult or 1) / need
		F.almost(t)
	end

	-- Nearly out: from here on one of the game's own one-punch knockouts is the knockout, yellow marker and all.
	function F.almost(t: { [string]: any })
		if t.ko_frac >= F.NEAR then
			T.flag_off(t, "knockout")
			T.flag_off(t, "finisher")
		end
	end

	-- Enough punches to the body hurt them inside: doubled over, coughing, then down for a while.
	-- Returns true when that took over.
	function F.gut(t: { [string]: any }): boolean
		t.body_hits += 1
		if not F.settled(t, 3) then
			return false -- the next one, then
		elseif t.body_hits >= t.need_body and not t.gut_hurt then
			t.gut_hurt = true
			W.fall(t, rand_range(1200, 2000), cfg.lurch_force * 0.3)
			N.voice(t, "moan", 0.3)
			B.face(t, 0.12, cfg.face_max) -- coughs up a little blood
			B.spit(t)
			if cfg.wounded_walk then
				N.injured_walk(t.handle, true, 0.8)
			end
			S.last_event = string.format("hurt inside (%d body punches)", t.body_hits)
			return true
		elseif t.gut_hurt and t.body_hits >= t.need_body * 1.4 then
			W.start_downed(t, "gut", nil, false, false, rand_range(8, 20))
			return true
		end
		return false
	end

	-- a fair fight (they know, or it isn't the first punch): the game's one-punch knockouts are off (F.almost)
	function F.fair(t: { [string]: any })
		if cfg.guard_on and not t.low and not F.held(t) and t.ko_frac < F.NEAR then
			T.flag_on(t, "knockout")
			T.flag_on(t, "finisher")
		end
	end

	-- A punch or a bat on someone standing. Returns true (it handles every fist and bat hit).
	function F.on_hit(t: { [string]: any }, hit: { [string]: any }, lethal: boolean): boolean
		local cls = hit.cls
		local head = hit.zone == "head" or hit.zone == "neck"
		local bat = cls == "blunt"
		local ty = F.TYPES[t.ftype] or F.TYPES.normal
		if cls == "fist" then
			F.lock(t)
		elseif t.rag_lock then
			F.unlock(t)
		end
		t.punches += 1
		t.last_punch = S.now
		if not bat and (t.punches >= 2 or not F.unaware(t)) then
			F.fair(t)
		end
		if hit.takedown then
			-- the game's own knockout in one blow: a knockout, with the mod's own switched off too
			if hit.crit or (not bat and cfg.ko_on and cfg.fist_ko) then
				W.start_ko(t, if bat then "bat" else "fist", "taken down")
			else
				W.collapse(t, 0.5, "takedown")
			end
			return true
		elseif hit.soft and not lethal then
			F.floored(t, hit)
			return true
		end
		-- a sucker punch: the first punch to the head of someone who isn't fighting you can drop them
		if cls == "fist" and head and t.punches == 1 and cfg.ko_on and cfg.fist_ko and F.unaware(t) then
			if chance(cfg.sucker_chance * (if hit.behind then 1.5 else 1.0)) then
				t.hard_fall = cfg.hard_fall and F.facing(t)
				W.start_ko(t, "fist", "sucker punch: out cold")
				F.ko_fx()
				S.stats.suckers += 1
				return true
			end
		end
		F.ko_points(t, hit)
		F.tire(t, if head then 0.04 else 0.07)
		F.feel(t, head)
		F.disarm(t, hit, head)
		if not lethal and cls == "fist" and not head and hit.zone ~= "arm" and hit.zone ~= "leg" and F.gut(t) then
			return true
		end
		if lethal then
			if not bat and cfg.ko_on and cfg.fist_ko then
				F.knockout(t, "fist", "beaten unconscious")
			elseif bat and head and cfg.bat_trauma then
				W.start_head(t, hit.bone, "fatal")
			else
				W.start_dying(t, hit.bone)
			end
			return true
		end
		if cfg.ko_on then
			local lucky = head and not bat and not F.own_line() and chance(cfg.ko_lucky) -- (else F.ripen)
			if t.ko_frac >= 1 or lucky then
				F.knockout(t, if bat then "bat" else "fist", if lucky then "one-punch knockout" else "knocked out")
				return true
			end
		end
		-- concussed: past "Dazed from", once
		if cfg.daze_on and head and not t.daze_rolled and t.ko_frac >= cfg.daze_at then
			t.daze_rolled = true
			if chance(cfg.daze_chance) then
				W.start_daze(t, if bat then "bat" else "fist")
				return true
			end
		end
		if bat and head and cfg.bat_trauma then
			local r = rand()
			if r < cfg.bat_fatal_chance then
				W.start_head(t, hit.bone, "fatal")
				return true
			elseif r < cfg.bat_fatal_chance + cfg.bat_daze_chance and cfg.daze_on then
				W.start_daze(t, "bat")
				return true
			end
		end
		-- rocked: jelly legs
		if head and cfg.rocked_on and F.settled(t, 3) and chance(cfg.rocked_chance * ty.rock * (1 + t.ko_frac) * (if t.gassed then 1.4 else 1.0)) then
			F.start_rocked(t, false)
			return true
		end
		-- knocked over for a moment
		if cfg.fight_on and F.settled(t, 5) and chance(cfg.knockdown_chance * (if bat then 2.0 else 1.0) * (if head then 1.5 else 1.0) * ty.down
			* (if t.gassed then 1.6 else 1.0)) then
			W.fall(t, rand_range(900, 1600), cfg.lurch_force * 0.5)
			t.floor_until = S.now + 4.0
			N.voice(t, "hit", 0.5)
			S.last_event = "knocked down"
			F.escalate(t)
			return true
		end
		F.respond(t)
		if F.maybe_quit(t) or F.escalate(t) then
			return true
		end
		if rand() < 0.45 then
			N.voice(t, "hit", 0.8)
		end
		-- badly beaten: they limp
		if cfg.wounded_walk and T.real(t) < T.real_max(t) * 0.4 then
			N.injured_walk(t.handle, true, 0.6)
		end
		S.last_event = (if bat then "bat hit" else "punch") .. " (" .. hit.zone .. ")"
		return true
	end

	-------------------------------------------------------------------------------------------------
	-- Car hits: no speed caps while they fly; what happens after they land depends on the speed
	-------------------------------------------------------------------------------------------------
	function Car.start(t: { [string]: any }, lethal: boolean)
		local h = t.handle
		if t.rag_lock then
			F.unlock(t)
		end
		Fx.stop(t)
		P.release(h)
		t.free_until = S.now + 5.0
		t.state = "car"
		t.kind = "car"
		t.car_t0 = S.now
		local kmh = N.speed(h) * 3.6
		if S.in_vehicle and N.dist(h) < 12 then
			kmh = math.max(kmh, S.veh_speed * 3.6)
		end
		t.car_kmh = kmh
		t.car_lethal = lethal
		t.car_real = T.real(t)
		t.fall_h = 0
		S.stats.car_hits += 1
		S.last_event = string.format("hit by a car, %.0f km/h", kmh)
		if cfg.log_hits then
			log(S.last_event .. (if lethal then " (fatal damage)" else ""))
		end
	end

	function Car.tick(t: { [string]: any })
		local h = t.handle
		local el = S.now - t.car_t0
		local spd = N.speed(h)
		if el < 0.6 then
			t.car_kmh = math.max(t.car_kmh, spd * 3.6)
			return
		end
		if spd > 1.2 and el < 6 then
			return -- still flying or rolling
		end
		t.free_until = 0
		local k = t.car_kmh
		local hurt = cfg.car_hurt_kmh
		local deadly = math.max(hurt + 5, cfg.car_fatal_kmh)
		local f = math.clamp((k - hurt) / (deadly - hurt), 0, 1)
		if k >= hurt then
			t.wound_tag = nil
			if cfg.bleed_on then
				t.bleed_slow += 0.006 + 0.01 * f
				t.heavy = t.heavy or f > 0.6
			end
			if cfg.blood_on then
				B.pack(h, cfg.pack_body, math.clamp(k / deadly, 0.3, 1) * cfg.blood_amount)
				if f > 0.5 then
					B.pack(h, cfg.pack_face, f * cfg.blood_amount)
				end
			end
		end
		-- thrown off something high: the fall can be worse than the hit
		if cfg.fall_on and t.fall_h >= math.max(cfg.fall_severe_m, cfg.fall_hurt_m + 0.5) and k < deadly then
			S.stats.falls += 1
			log(string.format("fall: thrown %.1f m by a car (%.0f km/h): %s", t.fall_h, k, Fl.hit_ground(t, t.fall_h)))
			return
		end
		if t.car_lethal or k >= deadly then
			if k >= deadly * 1.4 or rand() < 0.45 then
				W.collapse(t, 0, string.format("killed by a car, %.0f km/h", k))
			elseif chance(cfg.car_seizure) then
				W.start_ko(t, "car", string.format("hit by a car, %.0f km/h: head trauma", k), chance(0.6))
			else
				W.start_downed(t, "crit", nil, true, chance(0.7), rand_range(cfg.crit_min_s, cfg.crit_max_s))
			end
		elseif k >= hurt then
			if chance(cfg.car_seizure * f) then
				W.start_ko(t, "car", string.format("hit by a car, %.0f km/h: knocked out", k), false)
			else
				W.start_downed(t, "car", nil, false, rand() < f * 0.5, rand_range(8, 25) * (0.6 + f))
				t.after = if cfg.daze_on and chance(0.3 + f * 0.5) then "daze" else ""
			end
		else
			-- knocked over: up again, sore
			t.state = "watch"
			t.seen_t = S.now
			W.set_real(t, math.clamp((t.car_real or 0) / math.max(1, T.real_max(t)), 0.3, 1.0))
			if cfg.wounded_walk then
				N.injured_walk(h, true, math.max(t.limp or 0, 0.5))
			end
			S.last_event = string.format("knocked over by a car, %.0f km/h", k)
		end
	end

	-------------------------------------------------------------------------------------------------
	-- Fights (v6): fighter types, stamina, feeling the punch, jelly legs, delayed knockouts and hard
	-- falls, grabbing a car or a wall, fights on the ground, giving up, round two, pulling a weapon,
	-- punching the weapon away, and what they do after a beating.
	-------------------------------------------------------------------------------------------------
	-- knockout toughness, knockdowns, rocked, stamina use, fights back (each of the first punches), gives up
	F.TYPES = {
		normal = { ko = 1.0, down = 1.0, rock = 1.0, stam = 1.0, fight = 0.6, quit = 0.3 },
		brawler = { ko = 1.3, down = 0.7, rock = 0.8, stam = 0.8, fight = 1.0, quit = 0.08 },
		boxer = { ko = 1.25, down = 0.5, rock = 0.6, stam = 0.6, fight = 1.0, quit = 0.05 },
		coward = { ko = 0.8, down = 1.2, rock = 1.3, stam = 1.3, fight = 0.15, quit = 0.9 },
		drunk = { ko = 0.9, down = 1.6, rock = 1.6, stam = 1.4, fight = 0.7, quit = 0.25 },
		hothead = { ko = 1.1, down = 0.9, rock = 1.0, stam = 1.0, fight = 1.0, quit = 0.03 },
	}

	function F.pick_type(): string
		if not cfg.fight_types then
			return "normal"
		end
		return pick({ { "normal", 1.6 }, { "brawler", 1.0 }, { "boxer", 0.5 }, { "coward", 1.2 }, { "drunk", 0.5 },
			{ "hothead", 0.8 } }, "normal")
	end

	-- facing the player when hit (a punch from the front)
	function F.facing(t: { [string]: any }): boolean
		local fx, fy = N.forward(t.handle)
		return (t.dir_x * fx + t.dir_y * fy) < -0.3
	end

	-- not fighting you (yet): no punches thrown back, not in a fight with you
	function F.unaware(t: { [string]: any }): boolean
		if t.fought_back or S.player == nil then
			return false
		end
		local ok, fighting = call("PED::IS_PED_IN_COMBAT", "h,h->b", t.handle, S.player)
		return not (ok and fighting == true)
	end

	-- Stamina: every punch taken wears them down, body punches most. Spent, they slow down, drop and
	-- wobble more easily and give up sooner. It comes back when the punches stop.
	function F.tire(t: { [string]: any }, amount: number)
		if not cfg.stamina_on then
			return
		end
		local ty = F.TYPES[t.ftype] or F.TYPES.normal
		t.stam = math.max(0, t.stam - amount * ty.stam)
		if t.stam < 0.3 and not t.gassed then
			t.gassed = true
			N.voice(t, if cfg.snd_gasp > 0 then "gasp" else "moan", 0.5)
			S.last_event = "out of breath"
		end
	end

	-- Feel the punch: the head snaps away; now and then a big one jolts the whole body.
	function F.feel(t: { [string]: any }, head: boolean)
		if not cfg.punch_feel then
			return
		end
		if head then
			t.snap_until = S.now + 0.3
		end
		if F.settled(t, 2) and chance(if head then 0.08 else 0.05) and N.ragdoll(t.handle, K.SCRIPT, 220, 380, K.NM_DEFAULT) then
			local f = cfg.lurch_force * 0.35
			P.queue(t.handle, t.dir_x * f, t.dir_y * f, 0.0, cfg.max_fling * 0.6, 0.5, K.LIVE_CLAMP_S)
		end
	end

	-- the head turned away from the punch (set every update while it lasts; quick in, slower out)
	function F.snap(t: { [string]: any })
		local ok, x, y, z = W.head_point(t)
		if ok then
			call("PED::SET_IK_TARGET", "h,i32,h,i32,v3,i32,i32,i32->", t.handle, K.IK_HEAD, ZERO_HANDLE, -1,
				x + t.dir_x * 2.0, y + t.dir_y * 2.0, z - 0.6, 0, 60, 250)
		end
	end

	-- a punch on the arm or the head can knock the weapon out of their hand
	function F.disarm(t: { [string]: any }, hit: { [string]: any }, head: boolean)
		if t.disarmed or (hit.zone ~= "arm" and not head) or not chance(cfg.punch_disarm) then
			return
		end
		local h = t.handle
		local ok, armed = call("WEAPON::IS_PED_ARMED", "h,i32->b", h, 7)
		if ok and armed == true then
			t.disarmed = true
			call("WEAPON::MAKE_PED_DROP_WEAPON", "h,b,i32,b,b->h", h, false, 0, false, false)
			S.last_event = "punched the weapon away"
		end
	end

	-- A knockout punch: sometimes out on their feet first (a stagger, then down). Knocked out from the
	-- front they fall backwards and the head hits the ground: a hard fall is worse.
	function F.knockout(t: { [string]: any }, cause: string, why: string)
		if cause == "fist" and (if t.ko_slow == nil then chance(cfg.ko_delay) else t.ko_slow) then
			t.ko_slow = false
			F.start_rocked(t, true)
			F.ripe(t) -- one more punch now is the game's knockout
			return
		end
		t.hard_fall = cfg.hard_fall and F.facing(t)
		W.start_ko(t, cause, why)
		F.ko_fx()
	end

	-- a knockout punch you feel: the camera shakes (experimental), slow motion if picked
	function F.ko_fx()
		if cfg.ko_shake then
			call("CAMERA::SHAKE_GAMEPLAY_CAM", "str,f32->", "JOLT_SHAKE", 0.4)
		end
		if cfg.ko_slowmo and not M.paused then
			call("MISC::SET_TIME_SCALE", "f32->", 0.3)
			S.slowmo_until = S.real + 0.7
		end
	end

	-- Rocked: jelly legs after a big punch. They wobble and stagger, maybe to a car or a wall to hold
	-- on, and can't fight back for a few seconds. pending: out on their feet, a knockout in a moment.
	function F.start_rocked(t: { [string]: any }, pending: boolean, test_brace: boolean?)
		local h = t.handle
		Fx.stop(t)
		t.state = "rocked"
		t.ko_pending = pending
		t.brace = ""
		t.end_t = S.now + (if pending then rand_range(0.8, 2.0) else rand_range(2.5, 5.0))
		t.next_lurch = S.now + rand_range(0.1, 0.4)
		t.need_task = false
		t.drunk = true
		N.drunk(h, true, 0.9)
		W.take_control(h)
		if not pending and (test_brace or chance(cfg.grab_chance)) and F.try_brace(t) then
			t.end_t = S.now + 6.0
		else
			W.stagger_away(t)
		end
		N.voice(t, "hit", 0.4)
		S.stats.rocked += 1
		S.last_event = if pending then "out on their feet" else "rocked"
		if cfg.log_hits then
			log(S.last_event .. (if t.brace ~= "" then (if t.brace_car then ", to a car" else ", to a wall") else ""))
		end
	end

	-- rocked: stagger to a car or a wall nearby and hold on to it
	function F.try_brace(t: { [string]: any }): boolean
		local ok, x, y = F.near(t, 2, cfg.car_range)
		t.brace_car = ok
		if not ok then
			ok, x, y = F.near(t, 1, 2.5)
			if not ok then
				return false
			end
		end
		t.car_x, t.car_y = x, y
		t.brace = "go"
		t.phase_t = S.now
		F.brace_go(t)
		return true
	end

	-- to just short of the spot on the car or wall (rocked people, and dying people going to a car)
	function F.brace_go(t: { [string]: any })
		local h = t.handle
		local okp, px, py, pz = N.coords(h)
		if okp then
			local dx, dy = normalize(t.car_x - px, t.car_y - py)
			call("TASK::TASK_GO_TO_COORD_ANY_MEANS", "h,v3,f32,h,b,u32,f32->", h, t.car_x - dx * 0.55,
				t.car_y - dy * 0.55, pz, 1.0, ZERO_HANDLE, false, 0, 0.0)
		end
		N.move_limit(h, 1.0)
	end

	function F.brace_tick(t: { [string]: any })
		local h = t.handle
		if t.brace == "lean" then
			if still_braced(t, t.brace_car) then
				W.ik(h, t.car_arm, t.car_x, t.car_y, t.car_z)
			else
				t.brace, t.need_task = "", true
			end
			return
		end
		local okp, px, py, pz = N.coords(h)
		if not okp then
			return
		end
		local tx, ty, reach = t.car_x, t.car_y, 0.68
		local el = S.now - t.phase_t
		if math.sqrt((tx - px) ^ 2 + (ty - py) ^ 2) < reach or el > 3.5 or (el > 1.0 and N.speed(h) < 0.2) then
			if not brace_contact(t, t.brace_car, px, py, pz, false) then
				t.brace, t.need_task = "", true
				return
			end
			t.brace = "lean"
			t.end_t = S.now + rand_range(1.5, 3.5)
			call("PED::SET_PED_CAN_ARM_IK", "h,b->", h, true)
			N.move_limit(h, 0.0)
			W.stand(t, t.end_t - S.now)
			S.last_event = if t.brace_car then "rocked: holds on to a car" else "rocked: leans on a wall"
		end
	end

	-- punched while on the ground: hands over the face, a plea
	function F.ground_hit(t: { [string]: any })
		if cfg.ground_fight then
			t.floor_until = math.max(t.floor_until, S.now + rand_range(2.5, 4.5))
			if t.fx == "" then
				Fx.start(t, "cover", rand_range(1.5, 3.0))
			end
			call("PED::_BLOCK_PED_GETUP_FOR_TIME", "h,i32->", t.handle, 1200)
		end
		N.voice(t, if rand() < 0.5 then "plead" else "scream", 0.7)
	end

	-- The game owns both sides of the mounted attack. Give the player time for
	-- follow-up punches instead of interrupting the pair with a fall or an early KO.
	-- It takes about two thirds of a knockout's punches (6 to 11 for one after 10 to 15), fewer when they had some.
	function F.mount_limit(t: { [string]: any }): number
		local k = math.clamp(1 - 0.7 * t.ko_frac, 0.3, 1)
		local lo = math.max(3, math.floor(cfg.ko_fist_min * 0.6 * k + 0.5))
		return rand_int(lo, math.max(lo + 2, math.floor(cfg.ko_fist_max * 0.7 * k + 0.5)))
	end

	function F.mount_allowed(t)
		return cfg.fight_on and cfg.ground_fight and cfg.ko_on and cfg.fist_ko
			and (t.state == "watch" or t.state == "rocked" or (t.state == "daze" and not t.fatal))
			and not t.fall_air and t.heart_t < 0 and t.buffer > 0
			and t.last_hp > t.buffer and t.last_hp <= t.owned_max
			and S.player ~= nil and not S.in_vehicle and S.weapon_cls == "fist" and S.weapon ~= K.KNUCKLES
			and (S.melee_target == nil or S.melee_target == t.handle)
			and (not t.mount or t.mount.player == S.player)
	end

	function F.mount_pose(t, contact: boolean, trace: boolean?): boolean
		local h, p = t.handle, S.player
		local paired = N.flag("PED::GET_PED_IS_GRAPPLING", p) and N.flag("PED::GET_PED_IS_BEING_GRAPPLED", h)
		local target = S.melee_target == h
		if trace then
			log(string.format("mount check: paired=%s, target=%s, damage by player=%s",
				tostring(paired), tostring(target), tostring(contact)))
		end
		if not paired and not target and not t.mount then return false end
		-- A recent fight nearby is too weak a signal. If the damage record
		-- missed the attacker, require both sides of the grapple and the target.
		if not contact and not (target and paired and N.flag("PED::IS_PED_PERFORMING_MELEE_ACTION", p)) then
			return false
		end
		local face, hx, hy, hz = N.bone_pos(h, K.HEAD_BONE)
		local hips, tx, ty, tz = N.bone_pos(h, K.PELVIS)
		local rider, px, py, pz = N.bone_pos(p, K.PELVIS)
		if not (face and hips and rider) then
			if trace then log("mount check: missing pose, checking grapple and ground") end
			return paired and target and T.on_ground(t) and N.dist(h) < 1.2
		end
		-- A horizontal torso and the player's hips low over it exclude standing
		-- grapples, stomps, and two people merely fighting beside each other.
		local length2 = (hx-tx)^2 + (hy-ty)^2
		local offset2 = (px-(hx+tx)*0.5)^2 + (py-(hy+ty)*0.5)^2
		local height = pz - (hz+tz)*0.5
		if trace then
			log(string.format("mount check: head rise %.2f m, torso %.2f m, seat offset %.2f m, seat height %.2f m",
				hz-tz, math.sqrt(length2), math.sqrt(offset2), height))
		end
		if math.abs(hz-tz) > 0.48 or length2 < 0.12 or length2 > 1.6
			or offset2 > 0.65 or height < 0.06 or height > 0.72 then return false end
		if paired or t.mount then return true end
		-- A standing kick can bring the player's hips close to the torso.
		-- Without grapple flags require a low seat directly over the opponent.
		if height > 0.56 or offset2 > 0.25 then return false end
		if N.flag("PED::IS_PED_PERFORMING_MELEE_ACTION", p) then return true end
		local ok, attack = call("PAD::IS_CONTROL_PRESSED", "i32,u32->b", 0, 0x07CE1E61)
		return ok and attack == true
	end

	function F.end_mount(t, reason: string): boolean
		local m = t.mount
		t.mount = nil
		if m.hits < m.limit then
			log(string.format("mounted finisher: %d/%d hits, %s, released", m.hits, m.limit, reason))
			return false
		end
		if N.is_dead(t.handle) or N.health(t.handle) ~= t.last_hp or not T.check_health(t, t.last_hp) then
			log("mounted finisher: health changed before finish, cancelled")
			return true
		end
		local fatal = if m.fatal == nil then chance(cfg.mount_fatal) else m.fatal
		log(string.format("mounted finisher: %d/%d hits, %.2f s, %s", m.hits, m.limit, S.now - m.start,
			if fatal then "fatal" else "KO, stay down"))
		t.ko_pending, t.hard_fall = false, false
		if fatal then
			W.collapse(t, 0, "mounted finisher")
		else
			t.mount_ko, t.mount_check = true, S.now + 0.35
			W.start_ko(t, "fist", "mounted finisher")
			if t.low then
				t.ko_look, t.ko_fair = S.now + 0.4, false
			end
		end
		return true
	end

	-- Called only after checking current health, ownership and the protected zone.
	function F.mount_wait(t, hp: number): boolean
		local m = t.mount
		if hp ~= t.last_hp or not F.mount_allowed(t) or N.is_dead(S.player) or N.dist(t.handle) > 2.0 then
			t.mount = nil
			return false
		end
		if S.now - t.last_punch >= 2.5 then
			return F.end_mount(t, "paused")
		end
		if S.now >= m.check then
			m.check = S.now + 0.1
			if F.mount_pose(t, true) then
				m.seen = S.now
			elseif S.now - m.seen >= 0.6 then
				return F.end_mount(t, "dismount")
			end
		end
		return true
	end

	function F.mount_hit(t, hit, hp: number): boolean
		if hit.cls ~= "fist" or not hit.by_player or not F.mount_allowed(t)
			or not F.mount_pose(t, hit.player_contact, hit.takedown or cfg.log_hits) or N.is_dead(S.player) then
			t.mount = nil
			return false
		end
		local h = t.handle
		local ok, weapon = call("WEAPON::GET_SELECTED_PED_WEAPON", "h->u32", S.player)
		if not ok or weapon == K.KNUCKLES or (weapon ~= 0 and WEAPON_CLASS[weapon] ~= "fist") then
			t.mount = nil
			return false
		end
		-- Count one real damage event. A blow on the ground takes little more than one
		-- standing, and never gives back more HP than the hit cost.
		local head = hit.zone == "head" or hit.zone == "neck"
		local scaled = math.floor((hit.lost or hit.raw) * cfg.fist_damage * (if head then cfg.fist_head else cfg.fist_body) + 0.5)
		local before = t.last_hp - t.buffer
		-- Several damage updates from one impact should count as one punch.
		local new_punch = not t.mount or S.now - t.last_punch >= 0.15
		local damage = if new_punch then math.min(hit.raw, before - 1, math.max(1, scaled),
			math.max(1, math.floor(F.punch_cap(t) * 1.5))) else 0
		local next_hp = t.last_hp - damage
		if N.is_dead(h) or N.health(h) ~= hp or not T.check_health(t, hp) then
			t.mount = nil
			return true
		end
		if t.low then
			t.buffer = math.max(1, hp - (before - damage)) -- at the game's line: only the hidden part changes
			next_hp = hp
		elseif next_hp ~= hp then
			N.set_health(h, next_hp)
			local actual = N.health(h)
			if actual == hp or not N.near(actual, next_hp) then
				t.mount = nil
				if actual == hp and T.check_health(t, hp) then return false end
				if actual ~= nil and actual > t.buffer then t.last_hp = actual end
				return true
			end
			next_hp = actual
			if not T.check_health(t, next_hp) then return true end
		end
		if not t.mount then
			t.mount = {player=S.player, start=S.now, hits=0, limit=F.mount_limit(t)}
			if t.rag_lock then F.unlock(t) end
			P.release(h)
			Fx.stop(t)
			t.floor_until = 0
			log(string.format("mounted finisher: started, target %d hits", t.mount.limit))
		end
		local m = t.mount
		m.seen, m.check = S.now, S.now + 0.1
		t.seen_t, t.last_hp = S.now, next_hp
		hit.dmg = damage
		if new_punch then
			m.hits += 1
			t.punches += 1
			t.last_punch = S.now
			F.ko_points(t, hit)
			B.on_hit(t, hit)
		end
		if cfg.log_hits then U.log_hit(t, hit, next_hp) end
		if m.hits >= m.limit then
			F.end_mount(t, "limit")
		elseif new_punch and m.hits == m.limit - 1 then
			m.fatal = chance(cfg.mount_fatal) -- one to go: if it won't kill them, the game can knock them out
			if not m.fatal then F.ripe(t) end
		end
		return true
	end

	-- on the floor in a fight: covering up, until they start to get up
	function F.floor_tick(t: { [string]: any })
		if t.fx == "cover" and (not cfg.ground_fight or N.getting_up(t.handle)) then
			Fx.stop(t)
		elseif cfg.ground_fight then
			Fx.tick(t)
		end
	end

	-- Gives up, but only once they're half beaten (cowards after a third; the more beaten the likelier):
	-- begs with the hands up, backs off, or limps away. Some come back for round two.
	function F.maybe_quit(t: { [string]: any }): boolean
		if t.gave_up or cfg.give_up <= 0 or S.player == nil then
			return false
		end
		local ty = F.TYPES[t.ftype] or F.TYPES.normal
		local from = if t.ftype == "coward" then 0.3 else 0.5
		if t.ko_frac < from or not chance(ty.quit * cfg.give_up * (t.ko_frac + (if t.gassed then 0.2 else 0) - from + 0.1)) then
			return false
		end
		F.quit(t)
		return true
	end

	function F.quit(t: { [string]: any })
		local h = t.handle
		local p = S.player
		t.gave_up = true
		F.calm(t)
		S.stats.gaveup += 1
		if t.rag_lock then
			F.unlock(t)
		end
		local k = pick({ { "begs", 1.2 }, { "backs off", 1.0 }, { "limps off", 0.8 } }, "begs")
		if k == "begs" and p ~= nil then
			N.hands_up(h, p, rand_int(6000, 10000))
		else
			W.walk_off(t, if k == "limps off" then 3 else 2, t.ko_frac > 0.6)
		end
		N.voice(t, "plead", 0.3)
		local f = if t.ftype == "hothead" or t.ftype == "brawler" then 2.0 elseif t.ftype == "coward" then 0.2 else 1.0
		if chance(cfg.round_two * f) then
			t.round2_t = S.now + rand_range(15, 40)
		end
		S.last_event = "gives up: " .. k
	end

	function F.round_two(t: { [string]: any })
		t.round2_t = -1
		local h = t.handle
		if S.player == nil or N.dist(h) > 35 or not T.upright(t) then
			return
		end
		t.gave_up = false
		t.fought_back = true
		t.stam = math.max(t.stam, 0.7)
		t.gassed = false
		F.fight(t)
		N.voice(t, "scream", 0.3)
		S.last_event = "back for round two"
	end

	-- A hothead (now and then a brawler) losing the fight pulls whatever they carry.
	function F.escalate(t: { [string]: any }): boolean
		if t.escalated or not cfg.fight_types or S.player == nil then
			return false
		end
		local f = if t.ftype == "hothead" then 1.0 elseif t.ftype == "brawler" then 0.3 else 0
		if f <= 0 or t.punches < 4 or not chance(cfg.escalate * f) then
			return false
		end
		t.escalated = true
		local h = t.handle
		local ok, w = call("WEAPON::GET_BEST_PED_WEAPON", "h,b,b->u32", h, false, false)
		if not ok or type(w) ~= "number" or w == 0 or WEAPON_CLASS[w] == "fist" then
			return false
		end
		call("WEAPON::SET_CURRENT_PED_WEAPON", "h,u32,b,i32,b,b,i32->", h, w, true, 0, false, false, 0)
		if t.rag_lock then
			F.unlock(t)
		end
		F.fight(t)
		N.voice(t, "scream", 0.3)
		S.last_event = string.format("%s pulls a weapon (0x%08X)", t.ftype, w)
		if cfg.log_hits then
			log(S.last_event)
		end
		return true
	end

	-- the first punches: most of them hit back now
	function F.respond(t: { [string]: any })
		if t.punches > 5 or not cfg.fight_types or t.fought_back or t.gave_up or S.player == nil then
			return
		end
		local ty = F.TYPES[t.ftype] or F.TYPES.normal
		if chance(ty.fight) then
			F.fight(t)
			if t.ftype == "drunk" then
				N.drunk(t.handle, true, 0.4)
			end
			S.last_event = t.ftype .. ": fights back"
		end
	end

	-- After a beating (woken up, or the fight is over): staggers off dazed, lies there groaning,
	-- wanders about calling for help, or limps away.
	function F.aftermath(t: { [string]: any }, why: string)
		local h = t.handle
		t.after_done = true
		if t.state ~= "watch" then
			-- coming round: back on their feet, weak
			F.come_round(t)
			Fx.stop(t)
			W.set_real(t, 0.3)
			T.release(t)
			t.state = "watch"
			t.kind = ""
			t.phase = ""
			t.grace_until = S.now + 1.0
			t.live = true
		end
		t.seen_t = S.now
		local k = pick({ { "daze", if cfg.daze_on then 1.5 else 0 }, { "lie", if T.on_ground(t) then 1.0 else 0 },
			{ "help", 0.8 }, { "limp", 1.0 } },
			"limp")
		if k == "daze" then
			W.start_daze(t, "beaten")
			t.end_t = S.now + rand_range(10, 25)
			S.last_event = why .. ": staggers off, dazed"
		elseif k == "lie" then
			W.start_downed(t, "beaten", nil, false, false, rand_range(10, 25))
			S.last_event = why .. ": lies there groaning"
		elseif k == "help" then
			Pn.begin(t, "lost")
			S.last_event = why .. ": calls for help"
		else
			t.limp = math.max(t.limp, 0.8)
			W.walk_off(t, 3, true)
			N.voice(t, "moan", 0.5)
			S.last_event = why .. ": limps off"
		end
		if cfg.log_hits then
			log(S.last_event)
		end
	end

	-- standing and watched: the fight's leftovers (stamina, the head snap, the floor, round two, the
	-- end of the fight) and a beaten face dripping. Returns true when the person moved on to another
	-- state.
	function F.watch(t: { [string]: any }, dtw: number): boolean
		if t.stam < 1 and S.now - t.last_punch > 2.5 then
			t.stam = math.min(1, t.stam + 0.05 * dtw)
			if t.gassed and t.stam > 0.5 then
				t.gassed = false
			end
		end
		if t.floor_until > S.now or t.fx ~= "" then
			F.floor_tick(t)
		end
		local fighting = t.fought_back and not t.gave_up
		if fighting and S.now - t.last_punch < 15 then
			F.keep_fighting(t)
		end
		local over = if fighting then 20 else 8 -- this long after the last punch it's over
		local need_up = t.snap_until > S.now
			or (t.round2_t > 0 and S.now >= t.round2_t)
			or (not t.after_done and t.punches >= 6 and t.ko_frac >= 0.35 and S.now - t.last_punch > over)
		if not need_up then
			return false
		end
		local up = T.upright(t)
		if t.snap_until > S.now and up then
			F.snap(t)
		end
		if t.round2_t > 0 and S.now >= t.round2_t then
			F.round_two(t)
		end
		if not t.after_done and t.punches >= 6 and t.ko_frac >= 0.35 and S.now - t.last_punch > over and up then
			t.after_done = true
			if chance(cfg.aftermath) then
				F.aftermath(t, "after the fight")
				return true
			end
		end
		return false
	end

	-------------------------------------------------------------------------------------------------
	-- The rocked state: hits and updates
	-------------------------------------------------------------------------------------------------
	function U.rocked_hit(t: { [string]: any }, hit: { [string]: any }, hp: number)
		local lethal = hp - t.buffer <= 0
		B.on_hit(t, hit)
		local head = hit.zone == "head" or hit.zone == "neck"
		if hit.cls == "fist" or hit.cls == "blunt" then
			local cause = if hit.cls == "blunt" then "bat" else "fist"
			t.punches += 1
			t.last_punch = S.now
			if (lethal or hit.takedown) and hit.cls == "blunt" then
				W.collapse(t, 0.5, "rocked: beaten to death")
				return
			end
			F.ko_points(t, hit, if hit.soft then 2 else 1.15) -- rocked: out sooner
			F.tire(t, 0.06)
			if hit.takedown or (lethal and cfg.ko_on and cfg.fist_ko)
				or (not lethal and cfg.ko_on and head and (t.ko_frac >= 1
					or (t.ko_frac >= 0.85 and (cause == "bat" or not F.own_line()) and chance(0.3)))) then
				t.ko_pending = false
				t.hard_fall = cfg.hard_fall and F.facing(t)
				W.start_ko(t, cause, "rocked, then knocked out")
				F.ko_fx()
				return
			end
			if lethal then
				W.start_dying(t, hit.bone)
				return
			end
			if hit.soft or (F.settled(t, 4) and chance(0.12)) then
				W.fall(t, rand_range(900, 1500), cfg.lurch_force * 0.4)
			end
			N.voice(t, "hit", 0.5)
			return
		end
		-- shot, stabbed or run over: no longer just rocked
		T.release(t)
		t.state = "watch"
		t.brace = ""
		t.ko_pending = false
		if hit.cls == "car" and cfg.car_on then
			Car.start(t, lethal)
			return
		end
		U.shot(t, hit, lethal)
	end

	function U.rocked_tick(t: { [string]: any })
		local h = t.handle
		if S.now >= t.end_t then
			if t.ko_pending then
				t.ko_pending = false
				t.hard_fall = cfg.hard_fall and chance(0.4)
				W.start_ko(t, "fist", "knocked out (out on their feet)")
				F.ko_fx()
			else
				T.release(t)
				t.state = "watch"
				t.brace = ""
				t.seen_t = S.now
				F.respond(t)
				if (t.fought_back or t.was_on) and not t.gave_up then
					F.fight(t) -- back into it
				else
					W.walk_off(t, 2, true)
				end
			end
			return
		end
		local up, steady = W.footing(t)
		if up and t.brace ~= "" then
			F.brace_tick(t)
		end
		if up and t.need_task then
			t.need_task = false
			if t.brace == "lean" then
				W.stand(t, t.end_t - S.now)
			elseif t.brace == "go" then
				F.brace_go(t)
			else
				W.stagger_away(t)
			end
		end
		-- jelly legs: short wobbles (not while holding on)
		if steady and t.brace ~= "lean" and S.now >= t.next_lurch then
			t.next_lurch = S.now + rand_range(1.1, 2.0)
			if rand() < 0.7 then
				W.lurch(t, cfg.stagger_lurch_force * 0.4, rand_range(250, 450))
			end
		end
		if up and t.snap_until > S.now then
			F.snap(t)
		end
	end
	-------------------------------------------------------------------------------------------------
	-- Panic and shock: what someone you shoot does next (everyone else reacts the game's own way).
	-- Panic: they run off screaming, a hand on the wound, limping, tripping. Shock: the gun drops, then
	-- they charge at you screaming and swinging, wander off lost crying for help, or freeze.
	-------------------------------------------------------------------------------------------------
	Pn.flee_ok = nil :: boolean?

	-- after a wound they live through: panic, shock, or the game's own reaction. True when it took over.
	function Pn.react(t: { [string]: any }, hit: { [string]: any }): boolean
		if not cfg.panic_on or S.player == nil or S.now - t.reacted < 20 then
			return false
		end
		local fear = 1.3 - t.brave
		if t.ftype == "coward" then
			fear += 0.4
		elseif t.ftype == "hothead" or t.ftype == "brawler" then
			fear *= 0.6
		end
		local pc = cfg.panic_chance * fear
		local r = rand()
		if r < pc then
			Pn.start_panic(t, hit)
		elseif r < pc + cfg.shock_chance then
			Pn.start_shock(t, hit)
		else
			return false
		end
		t.reacted = S.now
		return true
	end

	function Pn.start_panic(t: { [string]: any }, hit: { [string]: any })
		local h = t.handle
		Fx.stop(t)
		if t.rag_lock then
			F.unlock(t)
		end
		t.state = "panic"
		t.kind = "panic"
		t.phase = ""
		t.wound_tag = hit.bone or t.wound_tag
		t.end_t = S.now + rand_range(cfg.panic_min_s, cfg.panic_max_s)
		t.next_sound = S.now + rand_range(0.1, 0.5)
		t.next_fall = S.now + rand_range(2.0, 4.0)
		t.need_task = false
		W.choose_arm(t)
		W.take_control(h)
		call("PED::SET_PED_CAN_ARM_IK", "h,b->", h, true)
		Pn.flee(t)
		if cfg.wounded_walk and (hit.zone == "leg" or t.wounds >= 2) then
			N.injured_walk(h, true, 0.7)
		end
		W.bloody_hands(t)
		N.sound(h, "scream")
		S.stats.panics += 1
		S.last_event = "panic: runs off screaming"
	end

	function Pn.flee(t: { [string]: any })
		local h = t.handle
		if Pn.flee_ok == false or S.player == nil then
			N.run_away(h, 3.0)
		else
			N.flee(h, S.player)
			if Pn.flee_ok == nil then
				t.flee_check = S.now + 1.2
			end
		end
	end

	function Pn.start_shock(t: { [string]: any }, hit: { [string]: any })
		if chance(cfg.shock_drop) then
			call("WEAPON::MAKE_PED_DROP_WEAPON", "h,b,i32,b,b->h", t.handle, false, 0, false, false)
		end
		S.stats.shocks += 1
		t.wound_tag = hit.bone or t.wound_tag
		local kind = pick({ { "charge", cfg.w_charge * (0.4 + t.brave) }, { "lost", cfg.w_lost }, { "freeze", cfg.w_freeze } },
			"lost")
		if kind == "freeze" then
			W.start_stun(t, hit)
			S.last_event = "shock: frozen"
			return
		end
		Pn.begin(t, kind)
	end

	-- charge: runs at you screaming, then swings; lost: wanders about, unsteady, crying for help
	function Pn.begin(t: { [string]: any }, kind: string)
		local h = t.handle
		Fx.stop(t)
		if t.rag_lock then
			F.unlock(t)
		end
		if S.player == nil then
			kind = "lost"
		end
		t.state = "shock"
		t.kind = kind
		t.phase = ""
		t.end_t = S.now + (if kind == "charge" then rand_range(8, 14) else rand_range(cfg.lost_min_s, cfg.lost_max_s))
		t.next_sound = S.now + rand_range(0.2, 0.8)
		t.next_check = S.now + 0.4
		t.next_fall = S.now + rand_range(3, 6)
		t.need_task = false
		W.choose_arm(t)
		W.take_control(h)
		call("PED::SET_PED_CAN_ARM_IK", "h,b->", h, true)
		if kind == "charge" then
			call("TASK::TASK_GO_TO_ENTITY", "h,h,i32,f32,f32->", h, S.player, -1, 1.2, 3.0)
			N.sound(h, "scream")
			S.last_event = "shock: charges at you"
		else
			t.drunk = true
			N.drunk(h, true, 0.45)
			Pn.wander(t)
			N.sound(h, "plead")
			S.last_event = "shock: wanders off, lost"
		end
		W.bloody_hands(t)
	end

	function Pn.wander(t: { [string]: any })
		local h = t.handle
		local ok, x, y, z = N.coords(h)
		if not ok then
			return
		end
		local a = rand() * math.pi * 2
		local d = rand_range(4, 10)
		call("TASK::TASK_GO_TO_COORD_ANY_MEANS", "h,v3,f32,h,b,u32,f32->", h, x + math.cos(a) * d, y + math.sin(a) * d, z,
			rand_range(1.0, 2.0), ZERO_HANDLE, false, 0, 0.0)
	end

	-- hit again while panicking: the hit plays out, then they run on
	function U.panic_hit(t: { [string]: any }, hit: { [string]: any }, hp: number)
		local left = t.end_t - S.now
		U.stun_hit(t, hit, hp)
		if S.tracked[t.handle] == t and t.state == "watch" and left > 1 then
			Pn.start_panic(t, hit)
			S.stats.panics -= 1 -- the same panic
			t.end_t = S.now + left + 2
			t.need_task = true
		end
	end

	function U.panic_tick(t: { [string]: any })
		local h = t.handle
		if t.flee_check > 0 and S.now >= t.flee_check then
			t.flee_check = -1
			if N.flag("PED::IS_PED_FLEEING", h) then
				if Pn.flee_ok == nil then
					Pn.flee_ok = true
					log("panic: the game's flee task works")
				end
			else
				N.run_away(h, 3.0)
				if Pn.flee_ok == nil then
					Pn.flee_ok = false
					log("panic: the flee task didn't start; they run off on foot instead")
				end
			end
		end
		if S.now >= t.end_t then
			T.release(t)
			t.state = "watch"
			t.seen_t = S.now
			if S.player ~= nil then
				N.flee(h, S.player) -- still running
			end
			return
		end
		local up, steady = W.footing(t)
		if up then
			if t.need_task then
				t.need_task = false
				Pn.flee(t)
			end
			if (t.sore or 0) > 0 then
				W.sore_pace(t, 0.6) -- scared: faster than that wound should let them
			end
			W.hands(t)
		end
		if S.now >= t.next_sound then
			t.next_sound = S.now + N.cry_gap(1.0, 2.4)
			N.sound(h, if rand() < 0.8 then "scream" else "plead")
		end
		-- tripping while running hurt
		if steady and S.now >= t.next_fall then
			t.next_fall = S.now + rand_range(2.5, 5.0)
			if chance(cfg.panic_trip) and N.speed(h) > 2.0 then
				W.stumble(t)
				t.need_task = true
			end
		end
	end

	function U.shock_tick(t: { [string]: any })
		local h = t.handle
		if S.now >= t.end_t then
			T.release(t)
			t.state = "watch"
			t.seen_t = S.now
			if S.player ~= nil then
				if t.kind == "charge" then
					N.fight(h, S.player)
				else
					N.flee(h, S.player)
				end
			end
			return
		end
		local up, steady = W.footing(t)
		if t.kind == "charge" then
			if up and t.phase == "" and S.now >= t.next_check and S.player ~= nil then
				t.next_check = S.now + 0.3
				if N.dist(h) < 2.6 then
					-- close enough: swinging at you, screaming
					t.phase = "swing"
					t.fought_back = true
					call("PED::SET_BLOCKING_OF_NON_TEMPORARY_EVENTS", "h,b->", h, false)
					N.fight(h, S.player)
					t.end_t = math.min(t.end_t, S.now + rand_range(4, 7))
				elseif t.need_task then
					t.need_task = false
					call("TASK::TASK_GO_TO_ENTITY", "h,h,i32,f32,f32->", h, S.player, -1, 1.2, 3.0)
				end
			end
		elseif up then
			-- lost: a new way every few seconds, a hand on the wound, unsteady
			if t.need_task or S.now >= t.next_check then
				t.need_task = false
				t.next_check = S.now + rand_range(3, 6)
				Pn.wander(t)
			end
			W.hands(t)
			if steady and S.now >= t.next_fall then
				t.next_fall = S.now + rand_range(4, 8)
				if chance(0.3) then
					W.lurch(t, cfg.stagger_lurch_force * 0.4, cfg.lurch_pulse_ms * 0.5)
				end
			end
		end
		if S.now >= t.next_sound then
			t.next_sound = S.now + (if t.kind == "charge" then N.cry_gap(0.9, 1.8) else N.cry_gap(1.8, 3.5))
			-- screaming (charging: now and then for help)
			N.sound(h, if rand() < (if t.kind == "charge" then 0.7 else 0.4) then "scream" else "plead")
		end
	end
	-------------------------------------------------------------------------------------------------
	-- Falls (v7.3). Someone the mod watches falls from a height and lands: the speed they hit the
	-- ground with says how far they fell. Nobody dies on impact (the hidden health holds them). From
	-- Hurt from bones break: a leg that gives way, an arm held to the body, or they never get up while
	-- you are near. From Severe from they lie there crying until they pass out; from Knocked out from
	-- they are out cold at once. Some of those wake up screaming, pass out again and die slowly; the
	-- higher the fall, the more never wake up. Not in cars, not into water.
	-------------------------------------------------------------------------------------------------
	Fl.G2 = 19.62 -- twice the pull of gravity
	-- standing or moving: the fall does it all (lying there already: a high fall makes it deadly)
	Fl.ON_FEET = { watch = true, daze = true, stun = true, rocked = true, panic = true, shock = true, rise = true,
		buckle = true }

	-- the heights in use: the menu's, kept in order
	function Fl.heights(): (number, number, number, number)
		local hurt = cfg.fall_hurt_m
		local severe = math.max(hurt + 0.5, cfg.fall_severe_m)
		local ko = math.max(severe + 0.5, cfg.fall_ko_m)
		return hurt, severe, ko, math.max(ko + 1, cfg.fall_deadly_m)
	end

	-- Every update of a person, before their hits are read. True while a fall's landing may still take
	-- health: that health is the fall's, not a hit.
	function Fl.watch(t: { [string]: any }, st: string): boolean
		if not cfg.fall_on or st == "dying" or st == "head" or st == "fade" then
			t.fall_air = false
			return false
		end
		local h = t.handle
		if t.fall_air then
			local _, _, vz = N.velocity(h)
			local el = S.now - t.fall_t0
			if vz < -1.5 and el < 10 then
				t.fall_v = math.max(t.fall_v, -vz)
				return true
			end
			-- down (or no longer falling)
			t.fall_air = false
			t.fall_next = S.now + 0.5
			t.fall_quiet = S.now + 0.6
			if el < 10 then
				Fl.landed(t, st, el)
			end
			return true
		end
		if t.broken == "arm" and st == "watch" and T.upright(t) then
			W.hands(t) -- holding the broken arm
		end
		if S.now < t.fall_next then
			return S.now < t.fall_quiet
		end
		t.fall_next = S.now + (if (t.off or 0) > 35 and S.now - S.shot_t > 2 then 0.3 else 0.1)
		local _, _, vz = N.velocity(h)
		if vz > -4.0 then
			if t.broken == "leg" and st == "watch" and S.now >= t.leg_next then
				Fl.leg(t)
			end
			return S.now < t.fall_quiet
		end
		-- falling (in a car going downhill isn't)
		local okv, inv = call("PED::IS_PED_IN_ANY_VEHICLE", "h,b,b,b->b", h, false, false, false)
		local ok, _, _, z = N.coords(h)
		if (okv and inv == true) or not ok then
			t.fall_next = S.now + 2
			return false
		end
		t.fall_air = true
		t.fall_t0 = S.now
		t.fall_v = -vz
		-- the top: where a fall this fast began. A real fall is seen at 4-5 m/s, about a metre down; more
		-- is a jolt of the physics, so it adds no more than 1.5 m.
		t.fall_top = z + math.min(vz * vz, 29.4) / Fl.G2
		t.fall_h = 0
		return true
	end

	-- Landed after el seconds in the air.
	function Fl.landed(t: { [string]: any }, st: string, el: number)
		local h = t.handle
		local ok, _, _, z = N.coords(h)
		if not ok then
			return
		end
		-- the speed they hit the ground with, no faster than the time in the air allows (a physics jolt
		-- isn't a fall) and no higher than the drop they really made
		local v = math.min(t.fall_v, 9.81 * (el + 0.5) + 2)
		local m = math.min(v * v / Fl.G2, t.fall_top - z + 0.5) - 0.3
		local hurt, severe = Fl.heights()
		if m < hurt or N.flag("ENTITY::IS_ENTITY_IN_WATER", h) then
			return
		end
		-- hurt already: it goes worse
		if t.wounds > 0 or t.bleed_fast + t.bleed_slow > 0 then
			m = m * 1.25 + 1
		end
		t.fall_h = m
		if st == "car" then
			return -- the car hit decides, with the fall in mind
		end
		local what = ""
		if st == "downed" or st == "ko" then
			t.grace_until = math.max(t.grace_until, S.now + 0.6)
			N.sound(h, "scream")
			what = "while down"
			if m >= severe then
				if st == "ko" then
					t.ko_dies = true
				else
					t.fatal = true
					t.end_t = math.max(t.end_t, S.now + rand_range(15, 40))
				end
				t.live = false
				what = "while down: dying"
			end
			S.last_event = string.format("fell %.0f m %s", m, what)
		elseif Fl.ON_FEET[st] then
			what = Fl.hit_ground(t, m)
		else
			return
		end
		S.stats.falls += 1
		log(string.format("fall: %.1f m (%.1f m/s, %.1f s in the air): %s", m, t.fall_v, el, what))
	end

	-- What a fall does to someone on their feet; returns what happened (for the log).
	function Fl.hit_ground(t: { [string]: any }, m: number): string
		local h = t.handle
		local _, severe, ko = Fl.heights()
		if t.rag_lock then
			F.unlock(t)
		end
		t.fall_doom = false
		t.fall_relapse = false
		t.fall_stay = false
		if cfg.blood_on and m >= severe then
			B.pack(h, cfg.pack_body, math.clamp(m / ko, 0.3, 1) * cfg.blood_amount * 0.6)
			if m >= ko then
				B.pack(h, cfg.pack_face, 0.5 * cfg.blood_amount)
			end
		end
		if m >= ko then
			Fl.knock_out(t, m, string.format("fell %.0f m: out cold", m))
			return "out cold" .. (if t.ko_dies then ", won't wake" elseif t.fall_relapse then ", will wake screaming" else "")
		elseif m >= severe then
			-- lying there crying, then out cold from the pain
			W.start_downed(t, "fall", nil, false, false, rand_range(10, 25))
			t.after = "ko"
			S.last_event = string.format("fell %.0f m: badly hurt", m)
			return "lying there crying, then out cold"
		elseif chance(cfg.fall_break) then
			return Fl.broken(t, string.format("fell %.0f m", m))
		end
		-- bruised: sore, a limp, up again
		t.grace_until = math.max(t.grace_until, S.now + 0.6)
		N.voice(t, "hit", 0.5)
		t.limp = math.max(t.limp, 0.5)
		if cfg.wounded_walk then
			N.injured_walk(h, true, t.limp)
		end
		S.last_event = string.format("fell %.0f m: bruised", m)
		return "bruised"
	end

	-- Out cold after a fall. Some wake up screaming and pass out again for good (Wake up screaming);
	-- of the others, the higher the fall, the more never wake up.
	function Fl.knock_out(t: { [string]: any }, m: number, why: string)
		local _, severe, _, deadly = Fl.heights()
		local dies = t.fall_doom
		t.fall_doom = false
		t.fall_relapse = false
		if not dies then
			if chance(cfg.fall_relapse) then
				t.fall_relapse = true
			else
				dies = chance(0.1 + 0.8 * math.clamp((m - severe) / (deadly - severe), 0, 1))
			end
		end
		W.start_ko(t, "fall", why, dies)
		t.wake_daze = false
	end

	-- Waking up after a fall: screaming (then out again, for good), or with broken bones.
	function Fl.woke(t: { [string]: any })
		if t.fall_relapse then
			t.fall_relapse = false
			W.start_downed(t, "fall", nil, false, false, rand_range(6, 14))
			t.after = "ko"
			t.fall_doom = true
			N.sound(t.handle, "scream")
			S.last_event = "woke up screaming"
			log("fall: woke up screaming, will pass out again and die")
			return
		end
		if chance(math.min(1, cfg.fall_break * 1.3)) then
			log("fall: woke up with " .. Fl.broken(t, "woke up"))
		else
			W.recover(t, "woke up after the fall")
		end
	end

	-- Broken bones: some never get up while you are near (lying there crying, some crawl); the others
	-- limp off on a leg that gives way, or hold a broken arm, in no shape to fight.
	function Fl.broken(t: { [string]: any }, why: string): string
		local h = t.handle
		S.stats.broke += 1
		if chance(cfg.fall_stay_down) then
			W.start_downed(t, "fall", nil, false, false, rand_range(30, 60))
			t.fall_stay = true
			S.last_event = why .. ": can't get up"
			return "broken bones, can't get up"
		end
		local was_live = t.live
		local keep_hurt = not was_live or t.wounds > 0 or t.bleed_fast + t.bleed_slow > 0
		local prev_hp = N.health(h)
		t.fought_back = true
		t.wounds = math.max(t.wounds, 1) -- groaning, watched longer
		if chance(0.65) then
			W.recover(t, why .. ": broken leg")
			if keep_hurt then
				t.live = was_live
				local cur_hp = N.health(h)
				if prev_hp ~= nil and cur_hp ~= nil and cur_hp > prev_hp then
					N.set_health(h, prev_hp)
					t.last_hp = prev_hp
				end
			end
			t.broken = "leg"
			t.leg_next = S.now + rand_range(2.0, 5.0)
			t.slow_w = math.min(t.slow_w, 0.65)
			N.move_limit(h, 1.0) -- walking only
			return "broken leg"
		end
		W.recover(t, why .. ": broken arm")
		if keep_hurt then
			t.live = was_live
			local cur_hp = N.health(h)
			if prev_hp ~= nil and cur_hp ~= nil and cur_hp > prev_hp then
				N.set_health(h, prev_hp)
				t.last_hp = prev_hp
			end
		end
		t.broken = "arm"
		local right = rand() < 0.5
		t.wound_tag = if right then K.R_UPPERARM else K.L_UPPERARM
		t.wound_arm = if right then K.IK_LEFT else K.IK_RIGHT
		call("PED::SET_PED_CAN_ARM_IK", "h,b->", h, true)
		call("WEAPON::MAKE_PED_DROP_WEAPON", "h,b,i32,b,b->h", h, false, 0, false, false)
		return "broken arm"
	end

	-- A broken leg gives way now and then while they walk (no running: a reaction that ended since may
	-- have let them run again).
	function Fl.leg(t: { [string]: any })
		local h = t.handle
		N.move_limit(h, 1.0)
		t.leg_next = S.now + rand_range(4.0, 10.0)
		if N.speed(h) < 1.0 or not T.upright(t) or t.floor_until > S.now then
			t.leg_next = S.now + 1.0
			return
		end
		W.fall(t, rand_range(1200, 2400), cfg.lurch_force * 0.4)
		N.voice(t, if chance(0.6) then "scream" else "hit", 0.5)
		S.last_event = "broken leg gave way"
	end

	-- The fall test: lifts the person m metres straight up and lets go.
	function Fl.test(t: { [string]: any }, m: number)
		local h = t.handle
		local ok, x, y, z = N.coords(h)
		if not ok or not vector_ok(x, y, z + m) then
			return
		end
		call("ENTITY::SET_ENTITY_COORDS", "h,v3,b,b,b,b->", h, x, y, z + m, false, false, false, false)
		N.ragdoll(h, K.RELAX, 4000, 6000)
		t.fall_next = 0
	end
	-------------------------------------------------------------------------------------------------
	-- Snipers (v7.5, Guns > Sniper). A headshot drops them where they stand: limp at once, the knees
	-- fold, not a sound. No sniper hit throws anyone (no push from the mod; for a few seconds a body
	-- moves no faster than a slow step). A body hit puts them down on the spot, gasping, or into a wall
	-- or car close behind them: they stumble back into it, hold themselves up a moment (a hand on the
	-- wall, the other on the wound), slide down and sit there dying, legs out. More shots jolt them
	-- against the wall; the third one or a headshot ends it. A leg hit takes the leg for good (down,
	-- crawling), an arm hit drops the gun, a heart shot from far off freezes them a moment before they
	-- fold. Blood lands on the ground behind them, where the bullet came out.
	-------------------------------------------------------------------------------------------------
	Fx.GAIN.sit, Fx.MAX.sit, Fx.SHARE.sit = 0.3, 1.5, 0.8
	W.SN_HEAVY = 0x2F824957 -- the heavy .50 (Fairview FF-50 in VISE's weapon list): its headshots always kill

	-- A sniper hit on someone on their feet (from U.shot): true when it played out here.
	function W.snipe(t: { [string]: any }, hit: { [string]: any }, lethal: boolean): boolean
		local h = t.handle
		local zone = hit.zone
		B.exit(t, if zone == "head" then 4 else 2)
		if zone == "head" then
			S.stats.headshots += 1
			S.stats.snipe += 1
			if chance(if S.weapon == W.SN_HEAVY then 1 else cfg.sn_kill) then
				log_once("sn_head", string.format("sniper: headshot at %.0f m: dropped dead", N.dist(h)))
				if cfg.sn_nofly then
					P.snipe_hold(h)
				end
				W.collapse(t, 0, "sniper headshot", nil, nil, true)
			else
				W.start_ko(t, "head", "sniper headshot: out cold", chance(0.6)) -- the rare one, twitching
			end
			return true
		end
		if zone == "leg" then
			-- the leg is gone: down for good, crawling away
			W.start_downed(t, "leg", hit.bone, lethal)
			t.fall_stay = true
			t.crawl = cfg.crawl_on
			return true
		end
		if zone == "arm" then
			-- the arm hangs, the gun falls
			call("WEAPON::MAKE_PED_DROP_WEAPON", "h,b,i32,b,b->h", h, false, 0, false, false)
			t.broken = "arm"
			if lethal then
				return false
			end
			W.start_stun(t, hit)
			return true
		end
		if W.slump_try(t, hit) then
			return true
		end
		if hit.heart and N.dist(h) > 40 then
			-- they didn't know they were dead: frozen a moment, a look down, then they fold
			W.start_dying(t, hit.bone, "shock", S.now + rand_range(1.0, 2.2))
			t.next_sound = S.now + 9
			S.last_event = "didn't know they were dead"
			return true
		end
		-- down on the spot, gasping (a deadly hit bleeds out there)
		W.start_downed(t, if lethal then "bleed" else "drop", hit.bone, lethal)
		N.sound(h, "gasp")
		return true
	end

	-- A wall or a car close behind them (the way the shot went): they slump against it.
	function W.slump_try(t: { [string]: any }, hit: { [string]: any }): boolean
		if not chance(cfg.sn_wall) then
			return false
		end
		local ok, x, y, _, nx, ny = F.near(t, 19, cfg.sn_wall_r, t.dir_x, t.dir_y)
		if not ok then
			log_once("sn_nowall", string.format("sniper: no wall or car within %.1f m round their back: down on the spot",
				cfg.sn_wall_r))
			return false
		end
		local okp, px, py = N.coords(t.handle)
		log_once("sn_wall", string.format("sniper: wall slump (a wall or car %.1f m away)",
			if okp then math.sqrt((x - px) ^ 2 + (y - py) ^ 2) else 0))
		t.st_x, t.st_y, t.st_nx, t.st_ny = x, y, nx, ny
		W.start_dying(t, hit.bone, "wall")
		return true
	end

	-- the stumble back into it (a dying style: W.begin_style)
	function W.slump_back(t: { [string]: any })
		local h = t.handle
		t.phase = "back"
		t.dying_end = S.now + 6 -- they never got there: down where they are
		t.sn_cap = 0 -- this push is wanted
		P.release(h)
		local ok, x, y = N.coords(h)
		local f = math.clamp(1.0 + (if ok then (x - t.st_x) * t.st_nx + (y - t.st_y) * t.st_ny else 1) * 0.8, 0.5, 2.5)
		N.ragdoll(h, K.SCRIPT, 800, 1200, K.NM_DEFAULT)
		P.queue(h, -t.st_nx * f, -t.st_ny * f, 0, math.clamp(f, 0.5, 2.0), 0.2, 1.4)
		N.sound(h, "gasp")
	end

	-- from U.dying_tick: at the wall they hold themselves up; fallen, they sit there
	function W.slump_tick(t: { [string]: any }, up: boolean)
		local h = t.handle
		local el = S.now - t.phase_t
		if t.phase == "back" then
			if T.on_ground(t) then
				if el > 0.6 then
					W.slump_sit(t)
				end
				return
			end
			if not (up and el > 0.5) and el < 2.5 then
				return
			end
			local ok, x, y, z = N.coords(h)
			local nx, ny = t.st_nx, t.st_ny
			local d = (x - t.st_x) * nx + (y - t.st_y) * ny
			if not ok or d > 1.1 then
				W.slump_sit(t) -- too far from it: they sink down where they are
				return
			end
			-- the back to it, a hand on it beside the hip, the other on the wound
			call("ENTITY::SET_ENTITY_HEADING", "h,f32->", h, math.atan2(-nx, ny))
			t.phase = "hold"
			t.phase_t = S.now
			t.dying_end = S.now + rand_range(cfg.lean_min_s, cfg.lean_max_s) * t.mult
			t.car_arm = if rand() < 0.5 then K.IK_RIGHT else K.IK_LEFT
			local s = if t.car_arm == K.IK_RIGHT then 0.3 else -0.3
			x, y = x - nx * (d - 0.04), y - ny * (d - 0.04)
			t.car_x, t.car_y, t.car_z = x + ny * s, y - nx * s, z + 0.05
			if t.wound_arm == t.car_arm and BONE_ZONE[t.wound_tag] ~= "arm" then
				t.wound_arm = if s > 0 then K.IK_LEFT else K.IK_RIGHT
			end
			N.move_limit(h, 0.0)
			W.stand(t, t.dying_end - S.now + 0.5)
			S.last_event = "holding on to the wall"
		elseif up then
			W.look_wound(t)
			if S.now >= t.next_sound then
				t.next_sound = S.now + rand_range(0.9, 1.8)
				N.sound(h, "gasp")
			end
		end
	end

	-- sliding down: they sit there dying, legs out, a hand on the wound (Sitting time)
	function W.slump_sit(t: { [string]: any })
		local h = t.handle
		local nx, ny = t.st_nx, t.st_ny
		W.start_downed(t, "wall", t.wound_tag, true, true, rand_range(0.75, 1.25) * cfg.slump_s)
		t.crawl = false
		t.sl_n = 0
		t.sl_s = math.clamp(cfg.slump_s / 25, 1.0, 3.5) -- the slide down: slower with a longer sit
		P.queue(h, -nx * 0.8, -ny * 0.8, 0, 1.2, 0.2, 1.0)
		Fx.start(t, "sit", t.end_t - S.now + 1)
		S.last_event = "wall slump"
		if cfg.log_hits then
			log(string.format("wall slump: sitting for %.0f s", t.end_t - S.now))
		end
	end

	-- Shot again sitting there: jolted back into the wall with a gasp. A headshot or the third more
	-- ends it.
	function W.slump_hit(t: { [string]: any }, hit: { [string]: any }, head: boolean)
		local h = t.handle
		t.sl_n += 1
		B.exit(t, 2)
		if head or t.sl_n >= 3 then
			W.collapse(t, 0, "against the wall: finished off", nil, nil, head)
			return
		end
		local ci = N.bone_index(t, K.CHEST)
		if ci >= 0 then
			N.push_bone(h, ci, -t.st_nx * 1.5, -t.st_ny * 1.5, 0.4)
		end
		N.sound(h, "gasp")
		t.end_t -= 5 -- every wound takes time off
	end

	-- Sitting (an Fx kind): the chest back against the wall, the hips near its foot and below the
	-- chest, a hand pressed on the wound. While they slide down the chest is held up, less and less.
	function Fx.sit(t: { [string]: any }, cx: number, cy: number, cz: number)
		local h = t.handle
		local nx, ny, g = t.st_nx, t.st_ny, t.fx_gain
		local slide = 1 - math.clamp((S.now - t.fx_start) / t.sl_s, 0, 1)
		local ci = N.bone_index(t, K.CHEST)
		local out = (cx - t.st_x) * nx + (cy - t.st_y) * ny
		if ci >= 0 and out > 0.25 then
			local f = -g * math.min(out - 0.25, 0.4) * 1.5
			N.push_bone(h, ci, nx * f, ny * f, 0)
		end
		local okp, px, py, pz = N.bone_pos(h, K.PELVIS)
		if okp then
			local bi = N.bone_index(t, K.PELVIS)
			local pout = (px - t.st_x) * nx + (py - t.st_y) * ny
			if bi >= 0 and pout > 0.45 then
				local f = -g * math.min(pout - 0.45, 0.4) * 1.2
				N.push_bone(h, bi, nx * f, ny * f, 0)
			end
			if ci >= 0 and (cz < pz + 0.3 or slide > 0) then
				N.push_bone(h, ci, 0, 0, g * (0.6 + slide * 1.2)) -- sitting up, not lying
			end
		end
		local okw, wx, wy, wz = W.wound_point(t)
		if okw then
			local z = Fx.lift(t, t.fx_arm, wx, wy, wz, 0.8)
			if slide <= 0 then
				Fx.calibrate(t, z, z < wz - 0.08)
			end
		end
	end

	-- Blood on the ground behind someone shot, where the bullet came out: n drops along the shot.
	function B.exit(t: { [string]: any }, n: number)
		local ok, x, y, z = N.feet(t.handle)
		if not ok or not cfg.blood_on then
			return
		end
		for i = 1, n do
			local d = 0.3 + i * rand_range(0.25, 0.45)
			local dx, dy = rotate(t.dir_x, t.dir_y, rand_range(-0.3, 0.3))
			if B.drop_ok(x + dx * d, y + dy * d, z) then
				B.drop(x + dx * d, y + dy * d, z, cfg.drip_size * rand_range(1.5, 3.0) / i)
			end
		end
	end

	-------------------------------------------------------------------------------------------------
	-- Rays (experimental): walls and cars are found with rays, never with the game's closest-car
	-- search (v7.4: it stopped the game). Once, some seconds in, a ray straight down from your chest
	-- must find the ground: vise.log says if rays work here. A game that stopped during that test keeps
	-- rays off from then on (no wall slumps, car leans or wall grabs).
	-------------------------------------------------------------------------------------------------
	F.wall_ok = nil :: boolean?
	F.step = 0 -- how the game hands back a point: 8 or 4 bytes apart (both are tried)
	F.tries = 0
	F.next_ray = 12.0
	F.hit_buf = buffer.create(16)
	F.end_buf = buffer.create(32)
	F.nrm_buf = buffer.create(32)
	F.ent_buf = buffer.create(32)

	-- a ray, not hitting h: true, the point and the way the surface faces. flags: 1 walls and the
	-- ground, 2 cars, 16 objects
	function F.ray(h: string, x1: number, y1: number, z1: number, x2: number, y2: number, z2: number,
		flags: number): (boolean, number, number, number, number, number, number)
		if F.wall_ok == false or not vector_ok(x1, y1, z1) or not vector_ok(x2, y2, z2) then
			return false, 0, 0, 0, 0, 0, 0
		end
		local lx, ly, lz = x2 - x1, y2 - y1, z2 - z1
		local len = math.sqrt(lx * lx + ly * ly + lz * lz)
		if len < 0.001 then
			return false, 0, 0, 0, 0, 0, 0
		end
		local ok, id = call("SHAPETEST::START_EXPENSIVE_SYNCHRONOUS_SHAPE_TEST_LOS_PROBE", "v3,v3,i32,h,i32->i32", x1, y1,
			z1, x2, y2, z2, flags, h, 7)
		if not ok or type(id) ~= "number" or id == 0 then
			return false, 0, 0, 0, 0, 0, 0
		end
		local e, n = F.end_buf, F.nrm_buf
		buffer.fill(F.hit_buf, 0, 0)
		buffer.fill(e, 0, 0)
		buffer.fill(n, 0, 0)
		buffer.fill(F.ent_buf, 0, 0)
		local okr, status = call("SHAPETEST::GET_SHAPE_TEST_RESULT", "i32,buf,buf,buf,buf,b->u32", id, F.hit_buf, e, n,
			F.ent_buf, false)
		if okr and status == 2 and buffer.readu8(F.hit_buf, 0) ~= 0 then
			for _, s in { 8, 4 } do
				if F.step == 0 or F.step == s then
					local px, py, pz = buffer.readf32(e, 0), buffer.readf32(e, s), buffer.readf32(e, s * 2)
					local ax, ay, az = px - x1, py - y1, pz - z1
					local along = (ax * lx + ay * ly + az * lz) / len
					local cx, cy, cz = ay * lz - az * ly, az * lx - ax * lz, ax * ly - ay * lx
					if along > 0.05 and along <= len + 0.05 and math.sqrt(cx * cx + cy * cy + cz * cz) / len < 0.1 then
						local nx, ny, nz = buffer.readf32(n, 0), buffer.readf32(n, s), buffer.readf32(n, s * 2)
						if vector_ok(nx, ny, nz) then
							F.step = s
							return true, px, py, pz, nx, ny, nz
						end
					end
				end
			end
		end
		return false, 0, 0, 0, 0, 0, 0
	end

	-- The nearest wall or car side (flags 1, 2 or both: 19) within r of a person: all round, or with
	-- (dx, dy) behind them that way and round to their sides (F.FAN). True, the spot, the height and
	-- the way out from it.
	F.FAN = { 0, -0.35, 0.35, -0.8, 0.8, -1.25, 1.25 }
	function F.near(t: { [string]: any }, flags: number, r: number, dx: number?,
		dy: number?): (boolean, number, number, number, number, number)
		local h = t.handle
		local ok, x, y, z = N.coords(h)
		if not ok or F.wall_ok ~= true then
			return false, 0, 0, 0, 0, 0
		end
		local fx, fy = N.forward(h)
		local fan: { number }?, n: number = nil, 8
		if dx ~= nil and dy ~= nil then
			fx, fy, fan, n = dx, dy, F.FAN, #F.FAN
		end
		local best, bx, by, bnx, bny = math.huge, 0, 0, 0, 0
		for i = 1, n do
			local ux, uy = rotate(fx, fy, if fan ~= nil then fan[i] else i * math.pi / 4)
			local hit, hx, hy, _, nx, ny, nz = F.ray(h, x, y, z + 0.2, x + ux * r, y + uy * r, z + 0.2, flags)
			local d = (hx - x) ^ 2 + (hy - y) ^ 2
			if hit and math.abs(nz) < 0.6 and ux * nx + uy * ny < 0 and d < best then
				best, bx, by = d, hx, hy
				bnx, bny = normalize(nx, ny)
			end
		end
		return best < math.huge, bx, by, z, bnx, bny
	end

	-- the ray test (from the main update, until it has a verdict)
	function F.selftest()
		local key = "ray_try"
		if F.tries == 0 and storage.get(key) ~= nil then
			F.wall_ok = false
			log("rays: off (the game stopped during the last ray test): no wall slumps, car leans or wall grabs")
			return
		end
		local hag = N.hag(S.player)
		if M.paused or S.in_vehicle or hag == nil or hag > 2.5 then
			F.next_ray = S.real + 1.0
			return
		end
		local ok, x, y, z = N.coords(S.player)
		if not ok then
			return
		end
		F.tries += 1
		F.next_ray = S.real + 5
		pcall(storage.set, key, 1)
		local hit, _, _, hz, _, _, nz = F.ray(S.player, x, y, z + 0.5, x, y, z - 4, 19)
		pcall(storage.remove, key)
		if hit and nz > 0.6 then
			F.wall_ok = true
			log(string.format("rays: working (the ground %.1f m under you): wall slumps and car leans on", z - hz))
		elseif F.tries >= 3 then
			F.wall_ok = false
			log("rays: no readable result here: no wall slumps, car leans or wall grabs")
		end
	end
	-------------------------------------------------------------------------------------------------
	-- No limits (Main tab): people the game protects can be hurt and die (Kill anyone, Allies too),
	-- and a try at guns where the game puts them away (Guns anywhere)
	-------------------------------------------------------------------------------------------------
	-- "Can't be damaged" and damage proofs can be read, so they come off at once and go back as they
	-- were (newly added proofs are kept). God mode and "only this group can hurt them" can't be read:
	-- those come off when a hit of yours takes no health (Rl.dud, Rl.open), and go back only for people
	-- who surely had them: a wrong guess must never make an ordinary person immortal.
	Rl.grp = nil :: string? -- your group (people at your side)
	Rl.grp_t = -1
	Rl.count = 0 -- people whose protection came off
	Rl.logged = 0
	Rl.sum_t = 0
	Rl.sum_n = 0
	-- how far Rl.open had to go and if that's sure, for when they're watched again
	Rl.found = {} :: { [string]: { step: number, sure: boolean } }
	Rl.allies = 0
	Rl.gun_t = 0
	Rl.gun_on = 0 -- times the game's weapon choice was switched back on
	Rl.gun_log_t = -100
	Rl.PROOFS = { { 1, "bullets" }, { 2, "fire" }, { 4, "explosions" }, { 8, "falls" }, { 16, "melee" } }

	-- someone at your side: your partner (the other one you can switch to), or anyone in your group
	Rl.mate = nil :: string?
	function Rl.ally(h: string): boolean
		if S.player == nil then
			return false
		end
		if S.now >= Rl.grp_t then
			Rl.grp_t = S.now + 2
			local ok, g = call("PED::GET_PED_GROUP_INDEX", "h->h", S.player)
			Rl.grp = if ok and valid(g) then g else nil
			Rl.mate = nil
			local oka, active = call("PLAYER::_IS_SWITCH_PARTNER_ACTIVE", "->b")
			if oka and active == true then
				local okm, mate = call("PLAYER::_GET_PARTNER_PED", "->h")
				Rl.mate = if okm and valid(mate) then mate else nil
			end
		end
		if h == Rl.mate then
			return true
		elseif Rl.grp == nil then
			return false
		end
		local ok, m = call("PED::IS_PED_GROUP_MEMBER", "h,h,b->b", h, Rl.grp, false)
		return ok and m == true
	end

	-- Kill anyone and Allies too are both on, and it's them you aim at or fight
	function Rl.fair(h: string): boolean
		return cfg.kill_anyone and cfg.kill_allies
			and (h == S.melee_target or (h == Scan.on_h and S.now - Scan.on_t < 0.3))
	end

	-- they joined you, or you only looked at them: let go of them
	function Rl.leave(t: { [string]: any }): boolean
		t.ally_next = S.now + 1
		if Rl.fair(t.handle) then
			t.fair_t = S.now
		end
		if t.by_player or S.now - (t.fair_t or -9) < 5 or not Rl.ally(t.handle) then
			return false
		end
		T.forget(t, true, "idle")
		return true
	end

	local function proof_mask(h: string): number?
		local ok, mask = call("ENTITY::GET_ENTITY_PROOFS", "h->u32", h)
		if ok and type(mask) == "number" and mask >= 0 and mask <= 0xFFFFFFFF and mask == math.floor(mask) then
			return mask
		end
		return nil
	end

	function Rl.restore(t: { [string]: any })
		local h = t.handle
		if not t.unprot or not N.exists(h) or N.is_dead(h) then
			return
		end
		if t.orig_no_dmg then
			call("ENTITY::SET_ENTITY_CAN_BE_DAMAGED", "h,b->", h, false)
			local ok, can = call("ENTITY::GET_ENTITY_CAN_BE_DAMAGED", "h->b", h)
			if ok and can == false then
				t.orig_no_dmg = false
			end
		end
		local found = Rl.found[h]
		if t.inv == 1 and found and found.sure then
			call("ENTITY::SET_ENTITY_INVINCIBLE", "h,b->", h, true)
		elseif t.inv == 2 and found and found.sure then
			local okg, rel = call("PED::GET_PED_RELATIONSHIP_GROUP_HASH", "h->u32", S.player)
			if okg and type(rel) == "number" and rel ~= 0 then
				call("ENTITY::SET_ENTITY_CAN_BE_DAMAGED_BY_RELATIONSHIP_GROUP", "h,b,u32->", h, false, rel)
			end
		end
		t.inv = 0
		local removed = t.orig_proofs or 0
		if removed ~= 0 then
			local mask = proof_mask(h)
			if mask ~= nil then
				local wanted = bit32.bor(mask, removed)
				if wanted ~= mask then
					call("ENTITY::SET_ENTITY_PROOFS", "h,i32,b->", h, to_i32(wanted), false)
					mask = proof_mask(h)
				end
				if mask ~= nil and bit32.band(mask, removed) == removed then
					t.orig_proofs = 0
				end
			end
		end
		t.unprot = t.orig_no_dmg == true or (t.orig_proofs or 0) ~= 0
		t.prot_t = S.now + 1
	end

	function Rl.proof_text(mask: number): string
		local parts = {}
		for _, p in Rl.PROOFS do
			if bit32.band(mask, p[1]) ~= 0 then
				table.insert(parts, p[2])
			end
		end
		if bit32.band(mask, 0xE0) ~= 0 or #parts == 0 then
			table.insert(parts, string.format("0x%X", mask))
		end
		return table.concat(parts, ", ")
	end

	-- step 1: god mode, step 2: the limits to one group as well
	local function take_off(h: string, step: number)
		call("ENTITY::SET_ENTITY_INVINCIBLE", "h,b->", h, false)
		if step < 2 then
			return
		end
		local ok, rel = call("PED::GET_PED_RELATIONSHIP_GROUP_HASH", "h->u32", S.player)
		if ok and type(rel) == "number" and rel ~= 0 then
			call("ENTITY::SET_ENTITY_ONLY_DAMAGED_BY_RELATIONSHIP_GROUP", "h,b,u32->", h, false, rel)
			call("ENTITY::SET_ENTITY_CAN_BE_DAMAGED_BY_RELATIONSHIP_GROUP", "h,b,u32->", h, true, rel)
		end
	end

	-- True when a hit of yours landed on them and took no health. The game's damage record says who hit
	-- them; it only counts when it was seen empty since their health last moved. For guns, four shots
	-- with the crosshair on their body and no harm done count too, in case the game keeps no record of
	-- hits on protected people. A vest that took the hit isn't protection, and a blocked punch isn't
	-- either (three in a row). The second result: the record alone says so, for a shot or a car.
	function Rl.dud(t: { [string]: any }, hp: number): (boolean, boolean?)
		if hp < t.last_hp or t.state == "car" or S.now < t.grace_until or S.nl == "taser" then
			t.rec_ok, t.duds, t.dud_t = false, 0, 0
			return false
		end
		local gun = S.weapon_cls == "gun"
		local driving = S.in_vehicle and S.veh_speed > 8
		if (t.hurt and t.inv == 0) or t.prot_ally or t.mount
			or not (driving or S.now - (if gun then S.shot_t else S.melee_t) < 0.6) then
			return false
		end
		local h = t.handle
		local landed, sure = false, false
		if S.now - t.dud_s > 8 then
			t.duds = 0
		end
		local ok, rec = call("ENTITY::HAS_ENTITY_BEEN_DAMAGED_BY_ENTITY", "h,h,b,b->b", h, S.player, true, true)
		if ok and rec ~= true then
			t.rec_ok, t.dud_t = true, 0
		elseif ok and not t.rec_ok then
			call("ENTITY::CLEAR_ENTITY_LAST_DAMAGE_ENTITY", "h->", h) -- an old one
		elseif ok then
			if t.dud_t == 0 then
				t.dud_t = S.now -- the health may still follow
			elseif S.now - t.dud_t >= 0.1 then
				landed, sure = true, gun or driving
				if not sure then
					call("ENTITY::CLEAR_ENTITY_LAST_DAMAGE_ENTITY", "h->", h)
					t.rec_ok, t.dud_t, t.dud_s = false, 0, S.now
					t.duds += 1
					landed = t.duds >= 3
				end
			end
		end
		if gun and not landed and S.now - S.shot_t < 0.05 and S.now - t.dud_s > 0.15 and Scan.on_h == h
			and S.now - Scan.on_t < 0.1 and N.dist(h) < 30 then
			t.dud_s = S.now
			t.duds += 1
			landed = t.duds > (if t.inv == 3 then 1 else 3)
		end
		if landed then
			local vest = Rl.armour(h)
			local took = vest < t.vest
			t.vest = vest
			if took then
				t.rec_ok, t.duds, t.dud_t = false, 0, 0
				return false
			end
		end
		return landed, sure
	end

	function Rl.armour(h: string): number
		local ok, a = call("PED::_GET_PED_TOTAL_ARMOUR", "h->f32", h)
		return if ok and type(a) == "number" and a > 0 then a else 0
	end

	-- Gets past protection that can't be read, one step further each time: god mode, the group limits,
	-- and if neither was it, the mod takes the health itself from then on. The hit that showed it counts:
	-- it takes about what a body shot (or a blow) takes. Returns the health that leaves.
	function Rl.open(t: { [string]: any }, hp: number, sure: boolean?): number
		local h = t.handle
		-- it had worked and the game put it back: the same again
		local step = if t.inv > 0 and t.hurt then t.inv else math.min(3, t.inv + 1)
		take_off(h, step)
		local found = Rl.found[h]
		if found == nil then
			for k in Rl.found do
				if not N.exists(k) then
					Rl.found[k] = nil
				end
			end
			Rl.count += 1
			found = { step = 0, sure = false }
			Rl.found[h] = found
		end
		if found.step ~= step and Rl.logged < 12 then
			Rl.logged += 1
			log("kill anyone: your hit took no health: " .. (if step == 1 then "god mode comes off"
				elseif step == 2 then "still none, the limits to one group come off too"
				else "still none, so the mod takes the health itself"))
		end
		found.sure = sure == true or (found.sure and found.step == step)
		found.step = step
		t.inv, t.unprot, t.hurt, t.open_t = step, true, false, S.now
		t.rec_ok, t.duds, t.dud_t = false, 0, 0
		local part = if S.weapon_cls == "gun" or S.in_vehicle then 0.45 else 0.12
		local left = math.max(1, hp - math.max(10, math.floor(t.base_max * part)))
		N.set_health(h, left)
		return left
	end

	-- Your hit took health. Right after their protection came off, that proves it was there.
	function Rl.felt(t: { [string]: any })
		if t.inv > 0 and not t.hurt and S.now - t.open_t < 3 then
			Rl.found[t.handle].sure = true
		end
		t.hurt = true
	end

	-- Takes the protection that can be read off a watched person.
	function Rl.unprotect(t: { [string]: any }, _hp: number, _fresh: boolean)
		local h = t.handle
		t.prot_t = S.now + 1
		if not cfg.kill_allies and Rl.ally(h) then
			Rl.restore(t)
			if not t.prot_ally then
				t.prot_ally = true
				Rl.allies += 1
				if Rl.allies == 1 then
					log("kill anyone: someone at your side stays protected (Allies too changes that)")
				end
			end
			return
		end
		t.prot_ally = false
		if t.duds == 0 and t.dud_t == 0 then
			t.vest = Rl.armour(h)
		end
		local found = Rl.found[h]
		if found and t.inv == 0 then
			take_off(h, found.step) -- known from before: the next hit counts right away
			t.inv, t.unprot = found.step, true
		end
		-- Read both properties before either setter can affect the other.
		local okd, can = call("ENTITY::GET_ENTITY_CAN_BE_DAMAGED", "h->b", h)
		local mask = proof_mask(h)
		if not okd or type(can) ~= "boolean" or mask == nil then
			return
		end
		local what = {}
		if not can and call("ENTITY::SET_ENTITY_CAN_BE_DAMAGED", "h,b->", h, true) then
			t.orig_no_dmg = true
			table.insert(what, "could not be damaged")
		end
		if mask ~= 0 and call("ENTITY::SET_ENTITY_PROOFS", "h,i32,b->", h, 0, false) then
			t.orig_proofs = bit32.bor(t.orig_proofs or 0, mask)
			table.insert(what, "proof against " .. Rl.proof_text(mask))
		end
		if #what > 0 then
			if not t.unprot then
				t.unprot = true
				Rl.count += 1
			end
			if Rl.logged < 6 then
				Rl.logged += 1
				log("kill anyone: took the game's protection off someone near you (" .. table.concat(what, "; ") .. ")")
			end
		end
		if Rl.count ~= Rl.sum_n and S.now >= Rl.sum_t then
			Rl.sum_t = S.now + 60
			Rl.sum_n = Rl.count
			log(string.format("kill anyone: %d protected people made killable so far", Rl.count))
		end
	end

	-- Guns anywhere (a try): some places switch your weapon choice off; switch it back on
	function Rl.guns()
		if not cfg.guns_anywhere or S.player == nil or S.now < Rl.gun_t then
			return
		end
		Rl.gun_t = S.now + 0.25
		local ok, off = call("WEAPON::_IS_WEAPON_SELECTION_DISABLED_FOR_PED", "h,i32->b", S.player, 0)
		if ok and off == true then
			call("WEAPON::_ENABLE_WEAPON_SELECTION_FOR_PED", "h,b->", S.player, true)
			Rl.gun_on += 1
			if S.now - Rl.gun_log_t > 60 then
				Rl.gun_log_t = S.now
				log(string.format("guns anywhere: the game had switched weapon choice off here: switched it back on "
					.. "(%d times so far)", Rl.gun_on))
			end
		end
	end
	-------------------------------------------------------------------------------------------------
	-- Rubber bullets (v7.6). Six of the game's guns can be loaded with them. No wound, no blood, and nobody
	-- dies of it: they flinch, lose their breath, buckle, drop the gun or run, and enough of them knock people
	-- out. The stun gun makes no wound either: the game's own stun plays.
	-------------------------------------------------------------------------------------------------
	-- the game's non-lethal ammo: pistol, assault rifle, sniper rifle, shotgun
	Nl.RUBBER = { [0xC2A7045A] = true, [0x30240037] = true, [0x8328416B] = true, [0x3DF292D0] = true }
	Nl.TASER = { [0x4B741DB7] = true, [0xF591E1D5] = true } -- the stun gun
	Nl.K = { 1, 0.8, 1.1, 1.6, 2, 1 } -- how hard each kind of gun hits (GUN_KEYS); a pistol's is 1
	Nl.ZONE = { head = 2, neck = 2, arm = 0.5, leg = 0.5 } -- what a hit there counts; the body is 1
	Nl.HEAD, Nl.BODY = "rubber bullet to the head: out cold", "knocked out by rubber bullets"
	Nl.line_ok = nil :: boolean? -- has the game made a knockout of the last one?
	Nl.line_miss = 0
	Nl.MORE = {
		rub_on = "New in v7.6. Six of the game's guns take rubber ammo: the Scorpio Nipper .38, Girardi ES9, Klose K17, Duke 556, Moreland 850 and Laird 350. The mod sees by itself when it's loaded, and In your hand above says so. No wound and no blood: enough hits put people out cold, and they wake up sore. Someone bleeding to death from real bullets still dies.",
		rub_min = "Counted for a pistol, to the body. Arms and legs count half, the head double. A rifle hits a little harder, a shotgun or a sniper rifle a lot, and in a fast burst each bullet counts less. Ten seconds without a hit and they start to get over it.",
		rub_max = "Everyone gets their own number between these two. Until then they flinch, lose their breath, buckle, drop their gun, run off or give up.",
		rub_head = "The others drop, get up and stagger about dazed, holding their head. The next one to the head is likelier to put them out.",
	}

	-- What's in the gun in your hand? The game has two answers, and the first can be the gun's ordinary ammo
	-- whatever is loaded, so rubber from either one counts.
	function Nl.look(p: string, w: number, cls: string): string?
		if cls ~= "gun" then
			return nil
		elseif Nl.TASER[w] then
			return "taser"
		end
		local ok, a = call("WEAPON::GET_PED_AMMO_TYPE_FROM_WEAPON", "h,u32->u32", p, w)
		a = if ok and type(a) == "number" then a else 0
		local b = 0
		local okg, gun = call("WEAPON::GET_CURRENT_PED_WEAPON_ENTITY_INDEX", "h,i32->h", p, 0)
		if okg and valid(gun) then
			local okb, v = call("WEAPON::_GET_CURRENT_AMMO_TYPE_OF_WEAPON_OBJECT", "h->u32", gun)
			b = if okb and type(v) == "number" then v else 0
		end
		local rubber = Nl.RUBBER[a] or Nl.RUBBER[b]
		if cfg.log_hits and (a ~= Nl.a or b ~= Nl.b) then
			Nl.a, Nl.b = a, b
			local kind, okn, soft = if b ~= 0 then b else a, false, false
			if kind ~= 0 then
				okn, soft = call("WEAPON::_IS_DAMAGE_TYPE_NON_LETHAL", "u32->b", kind)
			end
			log(string.format("your ammo: 0x%08X, loaded 0x%08X%s, the game calls it non-lethal: %s", a, b,
				if rubber then " (rubber)" else "", if okn then (if soft == true then "yes" else "no") else "?"))
		end
		if not rubber or not cfg.rub_on then
			return nil
		end
		log_once("rubber", "non-lethal: rubber ammo in your gun; it hurts and knocks out, nobody dies of it")
		return "rubber"
	end

	function Nl.gun_text(name: string): string
		return if S.nl == "taser" then "stun gun" elseif S.nl == "rubber" then name .. ", rubber ammo" else name
	end

	-- was that last shot of yours one of these, just now?
	function Nl.fresh(): boolean
		return S.shot_nl == "rubber" and S.weapon_cls == "gun" and S.now - S.shot_t < 1.5
	end

	-- dying of real wounds already: rubber changes nothing about that
	local function doomed(t: { [string]: any }): boolean
		local st = t.state
		return st == "dying" or st == "fade" or (st == "rise" and t.kind == "dying") or (st == "ko" and t.ko_dies)
			or (t.fatal and (st == "head" or st == "downed" or st == "daze"))
	end

	-- the part of their health they have left
	local function part_left(t: { [string]: any }): number
		return math.clamp(T.real(t) / math.max(1, T.real_max(t)), 0.12, 1)
	end

	-- out of what they were doing
	local function stop(t: { [string]: any })
		T.release(t)
		t.state, t.phase = "watch", ""
	end

	-- Every hit counts towards the knockout, by where it landed and which gun it came from. The pellets of one
	-- shot are one hit, and the bullets of a burst count less.
	function Nl.count(t: { [string]: any }, hit: { [string]: any })
		local gap = S.now - (t.nl_t or -99)
		if t.nl_need == nil then
			-- someone the game made much tougher than ordinary people takes more
			t.nl_need = math.max(1, rand_int(cfg.rub_min, cfg.rub_max)) * (if t.base_max > 400 then math.min(10, t.base_max / 200) else 1)
			t.nl_pts = 0
		elseif gap > 10 then
			t.nl_pts *= math.max(0, 1 - (gap - 10) / 30)
		end
		t.nl_t = S.now
		hit.k = Nl.K[hit.gun or 6] or 1
		hit.same = gap < 0.04
		if not hit.same and t.state ~= "ko" then
			t.nl_pts += hit.k * (Nl.ZONE[hit.zone] or 1) * math.clamp(gap / 0.15, 0.4, 1)
		end
	end

	-- It takes a little health and never the last of it. Runs once for each of these hits (H.scale).
	function Nl.scale(t: { [string]: any }, hit: { [string]: any }, hp: number): number
		if hit.cls == "taser" then
			return hp
		end
		Nl.count(t, hit)
		local lost = hit.lost or hit.raw
		if hit.crit then
			hit.own = true -- the game's own way out in one hit: it stands
			T.sunk(t, lost)
			return hp
		end
		local most = T.real_max(t)
		local want = math.clamp(math.floor(hit.raw * 0.3 + 0.5), 1, math.max(1, math.floor(most * 0.08)))
		want = math.max(0, math.min(want, hp + lost - t.buffer - math.floor(most * 0.12)))
		hit.dmg = want
		if t.low then
			t.buffer = math.max(1, t.buffer - (lost - want)) -- at the game's line their health stays where it is
			return hp
		end
		N.set_health(t.handle, hp + lost - want)
		return hp + lost - want
	end

	-- Out cold, and they wake up. head: the way a blow to the head does it (arms up, a seizure).
	function Nl.out(t: { [string]: any }, head: boolean, why: string)
		t.nl_real = math.max(0.35, part_left(t))
		local st = t.state
		if st ~= "watch" and st ~= "daze" and st ~= "downed" then
			stop(t)
		end
		if t.rag_lock then
			F.unlock(t)
		end
		t.nl_pts, t.nl_need, t.nl_ko, t.nl_more = 0, nil, nil, 0
		t.nl_head = t.nl_head or head
		W.start_ko(t, if head then "head" else "rubber", why, false)
	end

	-- down for a few seconds: the breath knocked out of them, or a leg that gives way
	function Nl.down(t: { [string]: any }, kind: string, bone: number?, s: number)
		local part = part_left(t)
		t.nl_real = math.max(0.35, part)
		W.start_downed(t, kind, bone, false, false, s)
		W.set_real(t, part) -- only bruised: their health stays what it was
	end

	-- Would the next one to the head put them out? Decided ahead, so the game's own knockout can be ready.
	function Nl.head_ko(t: { [string]: any }): boolean
		if t.nl_ko == nil then
			t.nl_ko = chance(cfg.rub_head * math.clamp(Nl.K[S.gun or 6] or 1, 0.9, 1.3) * (if t.nl_head then 1.5 else 1))
		end
		return t.nl_ko
	end

	-- One of them landed. again: they only just went down, too soon for another reaction.
	function Nl.on_hit(t: { [string]: any }, hit: { [string]: any }, _hp: number, again: boolean?)
		local st = t.state
		if hit.cls == "taser" then
			if st == "stun" or st == "panic" or st == "shock" or st == "buckle" or st == "rocked" then
				stop(t) -- the game's stun takes over
			end
			S.last_event = "stun gun"
			return
		end
		local head = hit.zone == "head" or hit.zone == "neck"
		if S.shot_nl == "rubber" then
			t.nl_look, t.nl_line = S.now + 0.4, t.low == true -- what does the game make of it?
		end
		if t.wounds == 0 and t.face_hits < cfg.face_from and not t.hands_bloody then
			t.nl_wipe = t.nl_wipe or S.now + 0.12 -- the blood the game puts on them comes off again
		end
		if hit.gun == 5 and cfg.sn_nofly then
			t.sn_cap = S.now + 2.5
		end
		if doomed(t) or st == "ko" then
			if st ~= "ko" then
				N.voice(t, "scream", 0.5)
			elseif not again and t.nl_more ~= nil and t.nl_more < 5 then
				t.nl_more += 1
				t.end_t += 1.5
			end
			return
		end
		local known = S.shot_nl == "rubber" and F.game_out(t)
		if known then
			Nl.seen(t)
		end
		if known or hit.own then
			Nl.out(t, head, if head then Nl.HEAD else Nl.BODY)
			return
		end
		local out = t.nl_pts >= t.nl_need - 0.01
		if head and not hit.same and not out then
			out = Nl.head_ko(t)
			t.nl_ko = nil
		end
		if out then
			Nl.out(t, head, if head then Nl.HEAD else Nl.BODY)
			return
		end
		t.nl_head = t.nl_head or head
		if again or hit.same then
			N.voice(t, "hit", 0.5)
			return
		end
		if st == "downed" then
			N.voice(t, if rand() < 0.6 then "scream" else "plead", 0.5)
			t.end_t = math.max(t.end_t, S.now + rand_range(3, 6))
			P.queue(t.handle, 0, 0, 0, 1.0, 0.15, K.LIVE_CLAMP_S)
			return
		elseif st == "daze" and head then
			W.fall(t, rand_range(1800, 3500), cfg.lurch_force * 0.3)
			N.voice(t, "hit", 0.5)
			return
		elseif st ~= "watch" then
			stop(t)
		end
		Nl.react(t, hit, head)
	end

	-- what it does to someone who was on their feet
	function Nl.react(t: { [string]: any }, hit: { [string]: any }, head: boolean)
		local h, zone, bone, k = t.handle, hit.zone, hit.bone, hit.k
		if t.rag_lock then
			F.unlock(t)
		end
		t.wound_tag = bone or t.wound_tag
		if head then
			-- not out, but it rings: down, up again, and staggering about with a hand on the head
			if cfg.daze_on then
				local part = part_left(t)
				t.nl_real = math.max(0.35, part)
				W.start_daze(t, "head")
				W.set_real(t, part)
			else
				W.sore(t, 2, true, 0.5)
			end
			W.fall(t, rand_range(2000, 4200), cfg.lurch_force * 0.3)
			N.voice(t, "hit", 0.4)
			S.last_event = "rubber bullet to the head: dazed"
			return
		elseif hit.down then
			Nl.down(t, "gut", bone, rand_range(3, 7))
			S.last_event = "rubber bullet: stays down"
			return
		elseif zone == "leg" then
			W.sore(t, 2, false, 0.35)
			if N.speed(h) > 2.2 then
				W.stumble(t)
			elseif chance(0.5 * k) then
				Nl.down(t, "leg", bone, rand_range(3, 7))
				S.last_event = "rubber bullet: the leg gives way"
			else
				W.flinch(t, 40 * k, true)
			end
			return
		end
		W.sore(t, 1, false, 0.25)
		if zone == "arm" then
			if chance(cfg.disarm_chance) then
				call("WEAPON::MAKE_PED_DROP_WEAPON", "h,b,i32,b,b->h", h, false, 0, false, false)
			end
		else
			local r = rand() - 0.25 * k - 0.07 * t.nl_pts
			if r < 0 then
				Nl.down(t, "gut", bone, rand_range(4, 10))
				S.last_event = "rubber bullet: winded"
				return
			elseif cfg.buckle_on and r < 0.3 then
				W.start_buckle(t, hit)
				return
			end
		end
		W.flinch(t, 40 * k, true)
		if Pn.react(t, hit) then
			t.look_hand = false -- there's no blood to look at
		end
	end

	-- The game has them out cold as well: its yellow marker.
	function Nl.seen(t: { [string]: any })
		if t.low then
			Nl.line_ok, Nl.line_miss = true, 0
		end
		t.nl_look, t.game_ko = nil, true
		log_once("nl_game_ko", "non-lethal: a knockout is the game's own too (its yellow marker)")
	end

	-- Real rubber ammo with your crosshair on someone's head
	function Nl.aim(cx: number, cy: number, cz: number, fx: number, fy: number, fz: number)
		local t = if Scan.on_h ~= nil and S.now - Scan.on_t < 0.1 then S.tracked[Scan.on_h] else nil
		if t == nil then
			return
		end
		local ok, x, y, z = N.bone_pos(t.handle, K.HEAD_BONE)
		if not ok then
			return
		end
		x, y, z = x - cx, y - cy, z + 0.06 - cz -- (the bone is at the base of the skull)
		local along = x * fx + y * fy + z * fz
		if along > 0 and x * x + y * y + z * z - along * along < 0.04 then -- within 20 cm of its middle
			t.nl_aim = S.now
		end
	end

	-- The game's own knockout (see T.lower): someone the next rubber bullet puts out is taken to the game's line
	-- just before it lands, and back up when it doesn't come.
	function Nl.tick(t: { [string]: any })
		if t.nl_wipe ~= nil and S.now >= t.nl_wipe then
			t.nl_wipe = nil
			call("PED::CLEAR_PED_BLOOD_DAMAGE", "h->", t.handle)
		end
		if t.nl_look ~= nil then
			if F.game_out(t) then
				Nl.seen(t)
				if t.state ~= "ko" and t.state ~= "car" and not doomed(t) then
					Nl.out(t, false, Nl.BODY)
				end
			elseif S.now >= t.nl_look then
				t.nl_look = nil
				if t.nl_line then
					Nl.line_miss += 1
					if Nl.line_ok == nil and Nl.line_miss >= 4 then
						Nl.line_ok = false
						log("non-lethal: the game makes no knockout of the last rubber bullet here, so the mod does it alone")
					end
				end
			end
		end
		local st, due = t.state, false
		if S.nl == "rubber" and Nl.line_ok ~= false and st ~= "ko" and st ~= "car" and st ~= "head" and st ~= "rise"
			and not t.mount and not t.bare and not doomed(t) then
			due = (t.nl_need ~= nil and S.now - t.nl_t < 9 and t.nl_need - t.nl_pts <= (Nl.K[S.gun or 6] or 1) + 0.01)
				or (S.now - (t.nl_aim or -9) < 0.25 and Nl.head_ko(t))
		end
		if due then
			if not t.low and S.now >= (t.nl_low_t or 0) then
				t.nl_low_t = S.now + 0.15
				t.nl_low = T.lower(t, true) or nil
			end
		elseif t.nl_low and st ~= "ko" then
			t.nl_low = nil
			T.raise(t)
		end
	end

	-- They died of one at the game's line: here that line kills instead of knocking out. Never again, then.
	function Nl.line_kills(t: { [string]: any })
		if t.nl_low and t.low and t.state ~= "ko" and Nl.line_ok == nil and Nl.fresh() then
			Nl.line_ok = false
			log("non-lethal: the last rubber bullet kills here instead of knocking out, so from now on the mod does it alone")
		end
	end

	-- killed outright by one all the same: worth bringing back? (Not someone who was dying or bleeding out anyway.)
	function Nl.saves(t: { [string]: any }?): boolean
		return Nl.fresh() and (t == nil or (t.state ~= "car" and not doomed(t) and t.bleed_fast + t.bleed_slow <= 0))
	end

	-- up to six times in a row: after that, something else is killing them
	function Nl.tired(h: string, last: number): boolean
		if Nl.back_h ~= h or S.now - last > 10 then
			Nl.back_h, Nl.back = h, 0
		end
		Nl.back += 1
		return Nl.back > 6
	end

	-- brought back (T.revive): out cold instead of dead
	function Nl.saved(t: { [string]: any }, head: boolean)
		Nl.out(t, head, if head then Nl.HEAD else Nl.BODY)
	end

	-- the menu's test: one hit without a shot
	function Nl.test(t: { [string]: any }, head: boolean)
		local hit = { cls = "rubber", zone = if head then "head" else "chest", bone = if head then K.HEAD_BONE else K.CHEST,
			raw = 25, gun = 1, down = T.on_ground(t) }
		Nl.count(t, hit)
		Nl.on_hit(t, hit, t.last_hp)
	end

	-------------------------------------------------------------------------------------------------
	-- Per-person updates
	-------------------------------------------------------------------------------------------------
	function U.bone_text(bone: number?): string
		if bone == nil then
			return "none"
		end
		return string.format("0x%08X", bone)
	end

	function U.log_hit(t: { [string]: any }, hit: { [string]: any }, hp: number)
		log(string.format("hit (%s): %s %s, damage %d (game %d), health left %d, bone %s (%s), %s%s%s", t.state, hit.cls,
			hit.zone, hit.dmg, hit.raw, hp - t.buffer, U.bone_text(hit.bone), hit.how,
			if hit.down then "on the ground" else "standing", if hit.behind then ", from behind" else "",
			if hit.takedown then ", takedown"
				elseif hit.cls == "rubber" then (if t.state == "ko" then "" else string.format(", %.1f of %.1f", t.nl_pts, t.nl_need))
				elseif t.low then ", last punch"
				elseif hit.cls == "gun" and t.hs_t == S.now then ", headshot " .. t.hs else ""))
	end

	-- Every death counts once, as your kill only if you did it: people the mod watched (from their
	-- wounds) and bodies the finders come across (the game says who killed them, and if it was a
	-- headshot). by_player / head nil: ask the game.
	function U.count_kill(h: string, by_player: boolean?, head: boolean?)
		if S.counted[h] then
			return
		end
		S.counted[h] = true
		table.insert(S.counted_list, h)
		if by_player == nil then
			local ok, src = call("PED::GET_PED_SOURCE_OF_DEATH", "h->h", h)
			by_player = ok and S.player ~= nil and (src == S.player or (S.veh ~= nil and src == S.veh))
		end
		if not by_player then
			return
		end
		if head == nil then
			local okh, hs = call("PED::_PED_WAS_KILLED_BY_HEADSHOT", "h->b", h)
			local bone = if S.weapon_cls == "gun" then N.last_bone(h) else nil
			head = (okh and hs == true) or (bone ~= nil and BONE_ZONE[bone] == "head")
		end
		S.stats.kills += 1
		if head then
			S.stats.head_kills += 1
		end
	end

	-- How long the mod's updates take, from VISE's own numbers: written to vise.log when an update
	-- took 8 ms or more (a new slowest one, a few times a session), with what the mod was busy with.
	function U.perf_check()
		if S.perf_logs >= 6 then
			return
		end
		local perf = ctx.perf
		if type(perf) ~= "table" or type(perf.stats) ~= "function" then
			return
		end
		if not S.perf_started then
			-- the first look, ten seconds in: loading the mod takes one long update, that's not lag
			S.perf_started = true
			if type(perf.reset) == "function" then
				pcall(perf.reset)
			end
			return
		end
		if S.menu_seen and not S.perf_menu_reset then
			-- the menu's first opening: the game builds its font for it then (one long update, once), not lag
			S.perf_menu_reset = true
			if type(perf.reset) == "function" then
				pcall(perf.reset)
			end
			return
		end
		local ok, snap = pcall(perf.stats)
		if not ok or type(snap) ~= "table" or type(snap.scripts) ~= "table" then
			return
		end
		for _, s in snap.scripts do
			if type(s) == "table" and string.find(tostring(s.name), "agiis_euphoria", 1, true) then
				local mx = tonumber(s.max_ms) or 0
				if mx >= 8 and mx > S.perf_logged + 2 then
					S.perf_logged = mx
					S.perf_logs += 1
					log(string.format("speed: slowest update so far %.1f ms (average %.2f ms); watching %d, bodies %d, drops lately %d",
						mx, tonumber(s.avg_ms) or 0, S.count, #S.corpses, #S.drops))
				end
				return
			end
		end
	end

	-- died: the game finished them (bigger hit than the hidden health, or something else got them)
	function U.died(t: { [string]: any })
		local h = t.handle
		local st = t.state
		F.line_kills(t)
		Nl.line_kills(t)
		-- killed outright while on their feet: the revive catch may bring them back (experimental)
		if (st == "watch" or st == "stun" or st == "panic" or st == "shock" or st == "rocked" or st == "daze"
			or Nl.saves(t)) and T.revive(h, t) then
			return
		end
		if t.rag_lock then
			F.unlock(t)
		end
		Fx.stop(t)
		call("PED::SET_CORPSE_RAGDOLL_FRICTION", "h,f32->", h, cfg.corpse_grip)
		B.laid(h, T.on_ground(t), t.free_until)
		local sn = cfg.sn_on and S.gun == 5 and S.now - S.shot_t < 0.6 and S.shot_nl == nil
		if sn then
			-- a sniper kill the game made (its headshots kill whatever the health): no push and no flip
			-- (No flying), blood out of the back, counted as a sniper headshot
			if cfg.sn_nofly then
				P.snipe_hold(h)
			end
			T.shot_dir(t)
			local lb0 = N.last_bone(h)
			local head = lb0 ~= nil and BONE_ZONE[lb0] == "head"
			B.exit(t, if head then 4 else 2)
			if head then
				S.stats.snipe += 1
				log_once("sn_head", string.format("sniper: headshot at %.0f m: dropped dead", N.dist(h)))
			end
		end
		if st == "watch" then
			T.shot_dir(t)
			local down = T.on_ground(t)
			local max_h, max_up = P.caps(down)
			local f = if down then 0 else cfg.death_force * 0.4
			P.queue(h, t.dir_x * f, t.dir_y * f, 0.0, max_h, max_up, K.DEATH_CLAMP_S)
			S.last_event = "killed outright"
			if cfg.log_hits then
				local bone = N.last_bone(h)
				log(string.format("killed outright (last health %d, hidden %d of %d, bone %s = %s)", t.last_hp, t.buffer,
					t.buf_want, U.bone_text(bone), (if bone ~= nil then BONE_ZONE[bone] else nil) or "?"))
			end
		else
			S.last_event = (K.DOWNED_NAMES[t.kind] or st) .. ": died"
		end
		U.count_kill(h, if t.by_player then true else nil, if t.head_kill then true else nil)
		-- killed by a shot in the head: the nerves still answer
		local lb = N.last_bone(h)
		if lb ~= nil and BONE_ZONE[lb] == "head" and S.weapon_cls == "gun" and S.now - S.shot_t < 0.5 and not sn then
			Rx.maybe(t, true)
		end
		-- a pool for gun, knife and bleeding deaths; a beating leaves none
		if t.heavy or t.bleed_fast + t.bleed_slow > 0.003 or (S.weapon_cls == "gun" and S.shot_nl == nil)
			or S.weapon_cls == "blade" then
			B.pool_for(t, true)
		end
		B.add_corpse(t)
		T.forget(t, false)
	end

	-- watch: hit while walking around
	function U.watch_hit(t: { [string]: any }, hit: { [string]: any }, hp: number)
		local lethal = hp - t.buffer <= 0
		B.on_hit(t, hit)
		if hit.cls == "car" and cfg.car_on then
			Car.start(t, lethal)
			return
		end
		if t.rag_lock and hit.cls ~= "fist" then
			F.unlock(t)
		end
		if hit.cls == "fist" and not cfg.fight_on and F.leave(t, hit) then
			return
		end
		if not hit.down and (hit.cls == "fist" or hit.cls == "blunt") and F.on_hit(t, hit, lethal) then
			return
		end
		U.shot(t, hit, lethal)
	end

	-- a gunshot, a stab (or anything else) on someone walking around
	function U.shot(t: { [string]: any }, hit: { [string]: any }, lethal: boolean)
		local h = t.handle
		local zone = hit.zone
		local bone = hit.bone
		if hit.takedown then
			W.collapse(t, 0.4, "takedown")
			return
		end
		if hit.sn and not hit.down and W.snipe(t, hit, lethal) then
			return
		end
		if lethal and hit.raw >= cfg.overkill_damage and zone ~= "head" then
			W.collapse(t, 1.0, "killed outright (huge hit)")
			return
		end
		if hit.down then
			if lethal and hit.cls == "fist" and cfg.ko_on and cfg.fist_ko then
				W.start_ko(t, "fist", "beaten unconscious")
			elseif hit.cls == "gun" and (zone == "head" or zone == "neck") then
				S.stats.headshots += 1
				if t.buffer <= 0 or W.head_ends(t.hs, hit.wm, true) then
					W.collapse(t, 0, "shot in the head")
				else
					W.head_survivor(t, bone, false, true)
				end
			elseif lethal then
				W.collapse(t, 0, "died on the ground")
			elseif (hit.cls == "fist" or hit.cls == "blunt") and cfg.ko_on then
				t.punches += 1
				t.last_punch = S.now
				F.ko_points(t, hit)
				if t.ko_frac >= 1 then
					W.start_ko(t, if hit.cls == "blunt" then "bat" else "fist", "beaten unconscious")
				else
					F.ground_hit(t)
				end
			elseif hit.cls == "gun" or hit.cls == "blade" then
				W.worsen(t, hit) -- shot or stabbed lying there: they stay down with it
				W.start_downed(t, if zone == "leg" then "leg" else "drop", bone, false)
			else
				W.flinch(t, hit.raw)
			end
			return
		end
		if zone == "head" then
			S.stats.headshots += 1
			if lethal or hit.cls == "gun" then
				if hit.cls == "blade" or t.buffer <= 0 or W.head_ends(math.max(1, t.hs), hit.wm, false) then
					W.collapse(t, 0.3, "headshot")
				else
					W.head_survivor(t, bone)
				end
			else
				W.flinch(t, hit.raw)
			end
			return
		end
		-- the spine: a bullet in the back on a spine bone and the legs are dead (a back shot that
		-- misses the spine rarely). From behind it comes first; from the front only after the heart.
		local spine_c = 0
		if cfg.spine_on and zone ~= "arm" and zone ~= "leg" and zone ~= "neck" and hit.cls ~= "fist" then
			spine_c = if hit.behind then cfg.spine_chance * (if hit.spine then 1.0 else 0.35)
				elseif hit.spine then cfg.spine_front_chance else 0
		end
		if hit.behind and chance(spine_c) then
			W.start_downed(t, "spine", bone, lethal)
			return
		end
		-- a cut artery in the neck, a shot through the heart: they know it
		if zone == "neck" and hit.artery then
			local rate = math.max(0.02, (t.bleed_fast + t.bleed_slow) * math.max(0.1, cfg.bleed_speed))
			W.start_dying(t, bone, if rand() < 0.55 then "shock" else "stagger", S.now + math.clamp(0.6 / rate, 4, 25))
			S.last_event = "neck wound"
			return
		end
		if hit.heart then
			local r = rand()
			if r < 0.2 then
				W.collapse(t, 0.3, "heart shot")
				return
			end
			W.start_dying(t, bone, if r < 0.75 then "shock" else "stagger", math.max(S.now + 0.8, t.heart_t))
			S.last_event = "heart shot"
			return
		end
		if not hit.behind and chance(spine_c) then
			W.start_downed(t, "spine", bone, lethal)
			return
		end
		if zone == "leg" and cfg.leg_on then
			if lethal then
				W.start_downed(t, "leg_fatal", bone, true)
				return
			elseif hit.artery then
				local rate = math.max(0.02, t.bleed_fast * math.max(0.1, cfg.bleed_speed))
				W.start_downed(t, "leg", bone, false, true, math.clamp(0.6 / rate, 6, 40))
				return
			elseif chance(cfg.leg_drop_chance * (hit.wm or Wp.ONE).down) then
				W.start_downed(t, "leg", bone, false)
				return
			end
		end
		if lethal then
			if cfg.sn_wall_all == 2 and hit.cls == "gun" and W.slump_try(t, hit) then
				return
			end
			if t.buffer <= 0 then
				W.collapse(t, 1.0, "body shot")
			elseif chance(cfg.survive_chance) then
				W.start_downed(t, "crit", bone, true)
			else
				W.start_dying(t, bone)
			end
			return
		end
		-- a wound they live through: it gets worse with every one; too many and they give out
		W.worsen(t, hit)
		local hard = (hit.wm or Wp.ONE).down * (if hit.crit then 3 else 1) -- the game's critical hits always show
		if cfg.wound_on and t.wounds >= 2 and (hit.cls == "gun" or hit.cls == "blade")
			and T.real(t) < T.real_max(t) * cfg.wound_down_at then
			W.give_out(t, "badly wounded")
			return
		end
		if zone == "arm" and chance(cfg.disarm_chance) then
			call("WEAPON::MAKE_PED_DROP_WEAPON", "h,b,i32,b,b->h", h, false, 0, false, false)
			S.last_event = "disarmed"
		end
		if zone ~= "leg" and chance(cfg.body_drop_chance * hard) then
			W.start_downed(t, "drop", bone, false)
			return
		end
		-- shot again and again: the knees buckle, they fight to stay up
		if cfg.buckle_on and hit.cls == "gun" and (t.wounds >= 2 or hit.crit) and zone ~= "arm"
			and chance(cfg.buckle_chance * hard) then
			W.start_buckle(t, hit)
			return
		end
		-- panic or shock (or the game's own reaction)
		if (hit.cls == "gun" or hit.cls == "blade") and Pn.react(t, hit) then
			return
		end
		if zone == "leg" and cfg.leg_stumble and N.speed(h) > 2.2 then
			W.stumble(t)
			return
		end
		-- a moment of shock: the hand to the wound, a look at the blood
		if hit.cls ~= "other" and zone ~= "leg" and chance(cfg.look_hand_chance * 0.3) then
			W.start_stun(t, hit)
			return
		end
		W.flinch(t, hit.raw, hit.crit)
	end

	function U.dying_hit(t: { [string]: any }, hit: { [string]: any }, _hp: number)
		B.on_hit(t, hit)
		if hit.cls == "car" then
			t.free_until = S.now + 4
		elseif t.style == "wall" and hit.zone ~= "head" then
			W.slump_sit(t) -- shot again holding on to the wall: down it they slide
			return
		end
		W.collapse(t, if hit.cls == "car" then 0 else 1.0, "finished off")
	end

	function U.head_hit(t: { [string]: any }, hit: { [string]: any }, _hp: number)
		B.on_hit(t, hit)
		if hit.cls == "car" then
			t.free_until = S.now + 4
		end
		if hit.cls == "fist" and t.kind == "shot" then
			-- a punch on a dazed survivor: down they go
			W.start_ko(t, "head", "head wound: knocked down", t.fatal)
			return
		end
		-- a headshot survivor hit again: knocked down, not always killed (a second headshot mostly does)
		if t.kind == "shot" and hit.cls ~= "car" and not hit.takedown
			and not (hit.zone == "head" and (if hit.cls == "gun" then W.head_ends(t.hs, hit.wm, hit.down) else chance(0.6))) then
			local fatal = t.fatal or chance(0.35)
			if hit.zone == "head" or chance(0.5) then
				W.start_ko(t, "head", "head wound: shot again, down", fatal)
			else
				W.start_downed(t, "crit", hit.bone, true, fatal, rand_range(cfg.crit_min_s, cfg.crit_max_s))
			end
			return
		end
		W.collapse(t, if hit.cls == "car" then 0 else 0.6,
			if t.kind == "fatal" then "head blow: finished off" else "head wound: finished off")
	end

	function U.downed_hit(t: { [string]: any }, hit: { [string]: any }, _hp: number)
		local name = K.DOWNED_NAMES[t.kind] or "down"
		B.on_hit(t, hit)
		local head = hit.zone == "head" or hit.zone == "neck"
		if hit.cls == "fist" or hit.cls == "blunt" then
			-- a beating on the ground: enough hits to the head and they pass out
			if head then
				F.ko_points(t, hit)
				if cfg.ko_on and t.ko_frac >= 1 then
					W.start_ko(t, if hit.cls == "blunt" then "bat" else "fist", name .. ": beaten unconscious", t.fatal)
					return
				end
			end
			N.voice(t, if rand() < 0.5 then "scream" else "plead", 0.6)
			if t.fatal then
				t.end_t -= 1.0
			end
			return
		end
		if hit.cls == "car" then
			t.free_until = S.now + 4
			W.collapse(t, 0, name .. ": run over")
			return
		end
		if cfg.log_hits then
			log(string.format("%s, hit again: damage %d, %s", name, hit.raw, hit.zone))
		end
		if hit.takedown then
			T.shot_dir(t)
			W.collapse(t, 0, name .. ": finished off")
			return
		end
		if t.kind == "wall" then
			W.slump_hit(t, hit, head)
			return
		end
		-- a bullet in the spine of someone already down: paralysed now
		if cfg.spine_on and hit.spine and t.kind ~= "spine" and hit.cls == "gun" and chance(cfg.spine_chance * 0.5) then
			W.start_downed(t, "spine", hit.bone, false)
			return
		end
		local blade = hit.cls == "blade" -- (kneeling over them, the game mostly names a leg)
		local torso = blade or (hit.zone ~= "arm" and hit.zone ~= "leg")
		local ends = false
		if head and hit.cls == "gun" then
			ends = W.head_ends(t.hs, hit.wm, true)
		elseif torso or not cfg.downed_limb_survive then
			ends = W.body_ends(t, cfg.downed_finish * (if head then 2.5 else 1) * (if blade then 3 else 1))
		end
		if ends then
			T.shot_dir(t)
			W.collapse(t, 0, name .. ": finished off")
			return
		end
		N.voice(t, "scream", 0.5)
		if head or (torso and chance(0.5)) then
			t.fatal = true
			t.live = false
		end
		t.end_t -= if torso then 4.0 else 1.5 -- every wound takes time off
	end

	function U.ko_hit(t: { [string]: any }, hit: { [string]: any }, hp: number)
		B.on_hit(t, hit)
		if hit.cls == "car" then
			t.free_until = S.now + 4
			W.collapse(t, 0, "run over while out cold", nil, nil, true)
			return
		end
		local melee = hit.cls == "fist" or hit.cls == "blunt"
		if hit.cls == "fist" and ((cfg.fist_ko and not hit.takedown) or hit.soft or t.mount_ko) then
			-- Finishing animation damage cannot reroll the outcome.
			if hp - t.buffer <= 5 then
				W.set_real(t, 0.05)
			end
			t.end_t += 2.0
			return
		end
		if hit.takedown or (melee and hp - t.buffer <= 0) then
			W.collapse(t, 0, if melee then "beaten to death" else "killed while out cold", nil, nil, true)
			return
		end
		if not melee then
			local torso = hit.zone ~= "arm" and hit.zone ~= "leg"
			local head = hit.zone == "head" or hit.zone == "neck"
			local ends = false
			if head and hit.cls == "gun" then
				ends = W.head_ends(t.hs, hit.wm, true)
			elseif torso or hp - t.buffer <= 0 then
				ends = W.body_ends(t, cfg.downed_finish * (if head then 2.5 else 1.5))
			end
			if ends then
				W.collapse(t, 0, "killed while out cold", nil, nil, true)
				return
			end
			if torso then
				t.ko_dies = t.ko_dies or chance(0.4)
				t.live = not t.ko_dies
			end
			if hp - t.buffer <= 5 then
				W.set_real(t, 0.1)
			end
		end
		t.end_t += 2.0 -- stays out longer
	end

	-- concussed and hit again
	function U.daze_hit(t: { [string]: any }, hit: { [string]: any }, hp: number)
		local lethal = hp - t.buffer <= 0
		B.on_hit(t, hit)
		if hit.cls == "car" and cfg.car_on then
			T.release(t)
			Car.start(t, lethal or t.fatal)
			return
		end
		if hit.cls == "fist" or hit.cls == "blunt" then
			local cause = if hit.cls == "blunt" then "bat" else "fist"
			t.punches += 1
			t.last_punch = S.now
			if hit.cls == "blunt" and (lethal or hit.takedown) then
				W.collapse(t, 0.5, "concussed: beaten to death")
				return
			end
			F.ko_points(t, hit, if hit.soft then 2 else 1.1) -- already concussed: goes out sooner
			if hit.takedown or (lethal and cfg.ko_on and cfg.fist_ko) or (not lethal and cfg.ko_on and t.ko_frac >= 1) then
				W.start_ko(t, cause, "concussed: knocked out", t.fatal)
				return
			end
			if lethal then
				W.start_dying(t, hit.bone)
				return
			end
			if hit.soft or (F.settled(t, 5) and chance(cfg.daze_fall * 0.3)) then
				W.fall(t, rand_range(1000, 1800), cfg.lurch_force * 0.5)
			end
			N.voice(t, "hit", 0.6)
			return
		end
		-- shot or stabbed: no longer just concussed
		T.release(t)
		t.state = "watch"
		U.shot(t, hit, lethal)
	end

	-- in shock and hit again: the shock is over
	function U.stun_hit(t: { [string]: any }, hit: { [string]: any }, hp: number)
		T.release(t)
		t.state = "watch"
		t.phase = ""
		U.watch_hit(t, hit, hp)
	end

	-- Lasting KOs have no wake timer. Release their tracking slot on the
	-- same distance rule as bystanders, never on a failed position read.
	function U.release_distant(t): boolean
		if S.now < t.next_far then return false end
		t.next_far = S.now + 2
		local ok, x, y = N.coords(t.handle)
		local limit = if t.handle == Scan.far_h and S.now - Scan.far_t < 5 then 700 else 150
		if not ok or not S.player or (x - S.px)^2 + (y - S.py)^2 <= limit^2 then return false end
		T.forget(t, true, "idle")
		return true
	end

	function U.watch_tick(t: { [string]: any })
		local h = t.handle
		if t.rag_lock and S.now >= t.lock_until then
			F.unlock(t)
		end
		if F.watch(t, t.dtw or S.dtw) then
			return
		end
		-- wounds: slower (out of breath too), groaning
		local sore = (t.sore or 0) > 0
		local slow = t.slow_w * (if t.gassed then 0.85 else 1.0)
		if sore then
			W.sore_tick(t)
		elseif slow < 0.99 then
			N.move_rate(h, slow)
		end
		if (t.wounds > 0 or sore) and cfg.wound_on and S.now >= t.next_groan then
			t.next_groan = S.now + N.cry_gap(4, 9) / math.clamp(t.wounds, 1, 3)
			N.voice(t, if rand() < 0.7 then "moan" else "hit", 1.5)
		end
		T.measure(t)
		if t.buf_retry_t > 0 and S.now >= t.buf_retry_t and not t.low then
			t.buf_retry_t = -1
			T.apply_buffer(t)
			if S.tracked[t.handle] ~= t then return end
		end
		if U.release_distant(t) then return end
		-- wounded, bleeding or coming back for more: watched longer
		local keep = (cfg.bleed_on and (t.bleed_fast + t.bleed_slow) > 0) or t.wounds > 0 or t.round2_t > 0
			or t.floor_until > S.now or sore or (t.drip_until or 0) > S.now
		if (not keep and S.now - t.seen_t > K.FORGET_AFTER_S) or S.now - t.seen_t > 180 then
			T.forget(t, true, "idle")
		end
	end

	function U.stun_tick(t: { [string]: any })
		local h = t.handle
		local up = T.upright(t)
		if S.now >= t.phase_end then
			if t.phase == "touch" then
				t.phase_t = S.now
				t.phase = if t.look_hand then "look" else "stare"
				t.phase_end = S.now + rand_range(1.2, 2.2)
				if t.look_hand then
					N.voice(t, if cfg.snd_gasp > 0 then "gasp" else "moan", 0.5)
				end
			elseif t.phase == "look" then
				t.phase = "stare"
				t.phase_end = t.end_t
			end
		end
		if up then
			W.hands(t)
		end
		W.frozen(t, up)
		if S.now < t.end_t then
			return
		end
		-- the shock wears off: the knees give out, or what now?
		if chance(0.45) then
			W.start_downed(t, "drop", t.wound_tag, false, false, rand_range(6, 15))
			S.last_event = "frozen in shock: the knees gave out"
			return
		end
		T.release(t)
		t.state = "watch"
		t.phase = ""
		t.seen_t = S.now
		local r = rand()
		if S.player ~= nil and N.dist(h) < 15 and r < cfg.fight_back * t.brave * 1.5 and not t.fought_back then
			t.fought_back = true
			N.fight(h, S.player)
			S.last_event = "shock: fights back"
		elseif r < 0.25 + (1 - t.brave) * 0.3 and S.player ~= nil and N.dist(h) < 12 then
			N.hands_up(h, S.player, 5000)
			N.voice(t, "plead", 0.5)
			S.last_event = "shock: begging"
		else
			if S.player ~= nil then
				N.run_away(h, 2.0)
			end
			S.last_event = "shock: runs"
		end
		if cfg.wounded_walk then
			N.injured_walk(h, true, 0.7)
		end
	end

	function U.dying_tick(t: { [string]: any })
		local h = t.handle
		-- fell over by themselves (a lurch, a kerb): once they're down for a moment, they die there
		-- (stumbling back into a wall they sit down against it instead)
		if T.on_ground(t) and t.style ~= "wall" then
			if t.ground_since < 0 then
				t.ground_since = S.now
			elseif S.now - t.ground_since > 1.2 then
				W.collapse(t, 0, "fell and died")
				return
			end
		else
			t.ground_since = -1
		end
		local up, steady = W.footing(t)
		-- shock: the hand on the wound, then up in front of the face, then a stare
		if t.style == "shock" and S.now >= t.phase_end then
			if t.phase == "touch" then
				t.phase_t = S.now
				t.phase = if t.look_hand then "look" else "stare"
				t.phase_end = S.now + rand_range(1.2, 2.0)
			elseif t.phase == "look" then
				t.phase = "stare"
				t.phase_end = t.dying_end
			end
		end
		if up and t.style == "car" and t.phase == "lean" and not still_braced(t, true) then
			W.begin_style(t, "stagger", t.dying_end)
		end
		if up then
			W.hands(t)
		end
		if t.style == "shock" then
			W.frozen(t, up)
		end

		if S.now >= t.dying_end then
			W.finish_style(t)
			return
		end

		if t.style == "shock" then
			if up and t.switch_at > 0 and S.now >= t.switch_at then
				t.switch_at = -1
				W.stagger_away(t)
			end
		elseif t.style == "stagger" then
			if t.need_task and up then
				t.need_task = false
				W.stagger_away(t)
			end
			if steady and S.now >= t.next_lurch then
				if rand() < 0.6 then
					W.lurch(t, cfg.stagger_lurch_force, cfg.lurch_pulse_ms * 0.7)
				end
				t.next_lurch = S.now + cfg.lurch_gap_s * rand_range(1.6, 2.8)
			end
		elseif t.style == "reel" then
			if t.need_task and up then
				t.need_task = false
				call("TASK::TASK_WANDER_STANDARD", "h,f32,i32->", h, 10.0, 10)
			end
			if steady and S.now >= t.next_lurch then
				W.lurch(t, cfg.lurch_force, cfg.lurch_pulse_ms * rand_range(0.8, 1.3))
				t.next_lurch = S.now + cfg.lurch_gap_s * rand_range(0.7, 1.4)
			end
		elseif up and t.style == "car" and t.phase == "approach" then
			local okp, px, py, pz = N.coords(h)
			if not okp then return end
			local dist = math.sqrt((t.car_x - px) ^ 2 + (t.car_y - py) ^ 2)
			local elapsed = S.now - t.phase_t
			if dist < 0.68 or (elapsed > 1.0 and N.speed(h) < 0.25) or elapsed > 4.0 then
				W.start_lean(t, px, py, pz)
			end
		elseif t.style == "wall" then
			W.slump_tick(t, up)
		end
	end

	function U.head_tick(t: { [string]: any })
		local h = t.handle
		if T.on_ground(t) then
			if t.ground_since < 0 then
				t.ground_since = S.now
			elseif S.now - t.ground_since > 1.2 then
				if t.kind == "fatal" then
					W.collapse(t, 0, "head blow: fell and died")
				elseif chance(0.5) then
					-- fallen: out cold or seizing; it ends the way it was going to
					W.start_ko(t, "head", "head wound: fell, out cold", t.fatal)
				else
					W.start_downed(t, "crit", t.wound_tag, true, t.fatal, rand_range(cfg.head_min_s, cfg.head_max_s) * 2.5)
					S.last_event = "head wound: fell, lying there" .. (if t.fatal then "" else " (will live)")
				end
				return
			end
		else
			t.ground_since = -1
		end
		if S.now >= t.end_t then
			if t.kind == "fatal" then
				S.stats.bat_kills += 1
				if chance(0.4) then
					W.start_ko(t, "bat", "head blow: seizing", true)
				else
					W.collapse(t, 0.1, "head blow: dropped dead")
				end
			elseif t.fatal then
				if chance(0.5) then
					W.start_ko(t, "head", "head wound: seizing", true)
				else
					W.collapse(t, 0.2, "head wound: collapsed")
				end
			elseif cfg.daze_on then
				W.start_daze(t, "head")
				S.last_event = "head wound: stumbles off, brain-damaged"
			else
				W.recover(t, "head wound: stumbled off alive")
			end
			return
		end
		local up, steady = W.footing(t)
		if up then
			if t.need_task then
				t.need_task = false
				if t.kind == "shot" then
					W.face_player(t, t.end_t - S.now)
				else
					W.stand(t, t.end_t - S.now)
				end
			end
			W.hands(t)
			if t.kind == "shot" and not t.clasp then
				W.look(t) -- the game's animation bows the head into the hand; turning it would pull them apart
			end
		end
		-- screaming (a fatal blow), moaning and crying (a survivor)
		if S.now >= t.next_sound then
			if t.kind == "fatal" then
				N.sound(h, "scream")
				t.next_sound = S.now + N.cry_gap(0.9, 1.8)
			else
				N.sound(h, if rand() < 0.6 then "moan" else "plead")
				t.next_sound = S.now + N.cry_gap(1.6, 3.2)
			end
		end
		if steady and cfg.head_stumble and t.kind == "shot" and S.now >= t.next_lurch then
			t.next_lurch = S.now + rand_range(1.8, 3.5)
			if rand() < 0.55 then
				W.lurch(t, cfg.stagger_lurch_force * 0.6, cfg.lurch_pulse_ms * 0.6)
			end
		end
	end

	function U.downed_tick(t: { [string]: any })
		local h = t.handle
		local name = K.DOWNED_NAMES[t.kind] or "down"
		if W.keep_down(t) then return end
		-- crawling away from you (experimental)
		if t.crawl and t.fx == "" and S.now >= t.crawl_next and S.now < t.end_t - 1.5 then
			t.crawl_next = S.now + rand_range(0.9, 1.4)
			if N.dist(h) < 45 and t.crawl_n < 40 and N.is_ragdoll(h) then
				Fx.crawl(t)
			end
		end
		-- struggling on the ground: short twitches of the upper body, held in place
		if cfg.downed_writhe and not t.crawl and S.now >= t.next_writhe and t.fx == "" then
			t.next_writhe = S.now + rand_range(2.5, 5.0)
			N.ragdoll(h, K.SCRIPT, 500, 900, K.NM_DEFAULT)
			call("PED::_BLOCK_PED_GETUP_FOR_TIME", "h,i32->", h, 4000)
			P.queue(h, 0, 0, 0, 0.6, 0.1, K.LIVE_CLAMP_S)
		end
		-- reaching out (to you, for help)
		if S.now >= t.next_reach and t.fx == "" then
			t.next_reach = S.now + rand_range(4.0, 8.0)
			if chance(cfg.reach_chance) and N.dist(h) < 25 then
				Fx.start(t, "reach", rand_range(1.8, 3.5))
			end
		end
		Fx.tick(t)
		-- crying out
		if cfg.downed_sounds and S.now >= t.next_sound then
			local gap = cfg.sound_gap_s * rand_range(0.7, 1.5)
			if t.kind == "spine" then
				N.sound(h, if rand() < 0.6 then "plead" else "scream")
			elseif t.kind == "gut" then
				N.sound(h, "moan")
			elseif t.kind == "wall" then
				N.sound(h, if rand() < 0.5 then "gasp" else "moan")
			elseif t.kind == "fall" and t.fall_doom then
				N.sound(h, if rand() < 0.7 then "scream" else "plead") -- woke up screaming
				gap *= 0.6
			elseif t.fatal and t.end_t - S.now < 4.0 then
				N.sound(h, "moan") -- fading
				gap *= 1.4
			else
				N.sound(h, pick({ { "moan", 1.0 }, { "scream", 0.7 }, { "plead", 0.6 } }, "moan"))
			end
			t.next_sound = S.now + gap
		end

		if S.now >= t.end_t then
			if t.fatal then
				S.stats.bled += 1
				W.collapse(t, 0, name .. ": died", nil, nil, true)
			elseif t.kind == "spine" and N.dist(h) < 60 then
				t.end_t = S.now + 15 -- paralysed: still lying there while you are close
			elseif t.after == "daze" then
				t.after = ""
				W.start_daze(t, "car")
			elseif t.after == "ko" then
				t.after = ""
				Fl.knock_out(t, t.fall_h, if t.fall_doom then "passed out again" else "out cold from the pain")
			elseif t.fall_stay and N.dist(h) < 60 then
				t.end_t = S.now + 15 -- broken bones: still lying there while you are close
			else
				W.recover(t, name .. ": got back up")
			end
		end
	end

	function U.ko_tick(t: { [string]: any })
		if t.mount_ko and U.release_distant(t) then return end
		if W.keep_down(t) then return end
		-- out cold: fall, arms up stiff, seizure, still
		if S.now >= t.phase_end then
			if t.phase == "fall" then
				if t.ko_posture then
					-- the arms take a few seconds to come up, then stay up stiff a while
					t.phase = "posture"
					t.phase_end = S.now + rand_range(6.0, 11.0)
					t.end_t = math.max(t.end_t, t.phase_end + 2.0)
					Fx.start(t, "posture", t.phase_end - S.now)
				else
					t.phase = "pre"
					t.phase_end = S.now
				end
			elseif t.phase == "posture" or t.phase == "pre" then
				if t.ko_seize then
					t.phase = "seize"
					t.phase_end = S.now + rand_range(cfg.seizure_min_s, cfg.seizure_max_s)
					t.end_t = math.max(t.end_t, t.phase_end + 3.0) -- never wakes up in the middle of it
					Fx.start(t, "seize", t.phase_end - S.now)
				else
					t.phase = "still"
					t.phase_end = t.end_t
				end
			elseif t.phase == "seize" then
				Fx.stop(t)
				t.phase = "still"
				t.phase_end = t.end_t
			end
		end
		Fx.tick(t)
		if S.now >= t.end_t then
			if t.ko_dies then
				W.collapse(t, 0, "never woke up", nil, nil, true)
			elseif not t.mount_ko then
				W.wake(t)
			end
		end
	end

	function U.daze_tick(t: { [string]: any })
		local h = t.handle
		local up, steady = W.footing(t)
		if S.now >= t.end_t then
			if t.fatal then
				W.collapse(t, 0.2, "brain injury: collapsed")
			elseif t.ko_frac >= 0.9 and chance(0.25) then
				W.start_ko(t, if t.kind == "bat" then "bat" else "fist", "concussed: passed out", false)
			else
				W.recover(t, "concussion wore off")
			end
			return
		end
		if up then
			if t.need_task then
				t.need_task = false
				W.daze_task(t)
			end
			-- hand to the head for a while, then let go, then again (shot there: it stays)
			if t.head_kill then
				t.phase = "hold"
				N.move_limit(h, 1.0)
			elseif S.now >= t.phase_end then
				t.phase = if t.phase == "hold" then "" else "hold"
				t.phase_end = S.now + (if t.phase ~= "hold" then rand_range(2.5, 5.0)
					elseif cfg.hand_on_wound and W.can_clasp(t) then rand_range(5.0, 10.0) else rand_range(2.0, 4.0))
			end
			if t.phase == "hold" and N.speed(h) < (if t.clasp then 2.5 else 1.2) then
				W.hands(t) -- staggering or running: the arm drops
			end
			-- falls: the legs give way
			if steady and S.now >= t.next_fall then
				t.next_fall = S.now + rand_range(5.0, 9.0)
				if chance(cfg.daze_fall) then
					W.fall(t, rand_range(1500, 3000), cfg.lurch_force * 0.4)
					N.voice(t, "hit", 0.5)
				end
			elseif steady and S.now >= t.next_lurch then
				t.next_lurch = S.now + rand_range(2.0, 4.5)
				if rand() < 0.4 then
					W.lurch(t, cfg.stagger_lurch_force * 0.5, cfg.lurch_pulse_ms * 0.5)
				end
			end
		end
		if S.now >= t.next_sound then
			t.next_sound = S.now + N.cry_gap(2.0, 5.0)
			local s = pick({ { "moan", 1.0 }, { "scream", 0.6 }, { "plead", 0.5 } }, "moan")
			N.voice(t, s, 1.0)
		end
	end

	-- revived: lying there a moment, then back on their feet, then the standing reaction
	function U.rise_tick(t: { [string]: any })
		local h = t.handle
		if t.phase == "lie" then
			if W.keep_down(t) then return end
			if S.now >= t.phase_end then
				t.phase = "up"
				t.phase_end = S.now + 3.0
				t.end_t = S.now + 6.5
				W.let_up(t)
				N.voice(t, "moan", 0.5)
			end
			return
		end
		if T.upright(t) then
			local after = t.kind
			if after == "dying" then
				W.start_dying(t, t.wound_tag)
			elseif after == "stumble" then
				W.start_daze(t, "head")
				t.fatal = W.head_fatal(t)
				t.live = not t.fatal
			else
				W.start_head(t, t.wound_tag, "shot")
			end
			S.last_event = "back on their feet (" .. after .. ")"
			return
		end
		if t.phase == "up" and S.now >= t.phase_end and not N.getting_up(h) then
			-- still lying there: one short limp moment, the game stands them up after it
			t.phase = "push"
			call("PED::_UNBLOCK_PED_GETUP", "h->", h)
			N.ragdoll(h, K.RELAX, 200, 400)
		end
		if S.now >= t.end_t then
			W.start_downed(t, "crit", t.wound_tag, true) -- never made it up
		end
	end

	function U.rise_hit(t: { [string]: any }, hit: { [string]: any }, hp: number)
		B.on_hit(t, hit)
		if hp - t.buffer <= 0 or hit.zone == "head" or hit.takedown then
			W.collapse(t, 0, "revived: finished off")
		else
			W.start_downed(t, "crit", hit.bone, true)
		end
	end

	-- the knees buckled: the dip, a stagger to the side, then down or they keep going
	function U.buckle_tick(t: { [string]: any })
		if t.phase == "dip" then
			if S.now >= t.phase_end then
				t.phase = "stagger"
				t.need_task = true
			end
			return
		end
		local up, steady = W.footing(t)
		if t.need_task and up then
			t.need_task = false
			W.buckle_walk(t)
		end
		if up then W.balance(t) end
		if steady and S.now >= t.next_lurch then
			t.next_lurch = S.now + rand_range(0.8, 1.4)
			if rand() < 0.5 then
				W.lurch(t, cfg.stagger_lurch_force * 0.5, cfg.lurch_pulse_ms * 0.5)
			end
		end
		N.voice(t, if rand() < 0.5 then "moan" else "hit", 1.5)
		if S.now < t.end_t then
			return
		end
		local weak = 1 - T.real(t) / math.max(1, T.real_max(t))
		if chance(0.35 + weak * 0.5 + t.buckles * 0.1) then
			W.give_out(t, "knees gave out")
		else
			T.release(t)
			t.state = "watch"
			t.phase = ""
			t.seen_t = S.now
			t.grace_until = S.now + 0.5
			W.go_on(t, 2)
			S.last_event = "caught themselves, kept going"
		end
	end

	U.HIT = {
		watch = U.watch_hit, dying = U.dying_hit, head = U.head_hit, downed = U.downed_hit, ko = U.ko_hit,
		daze = U.daze_hit, stun = U.stun_hit, rocked = U.rocked_hit, panic = U.panic_hit, shock = U.stun_hit,
		rise = U.rise_hit, buckle = U.stun_hit,
	}
	U.TICK = {
		watch = U.watch_tick, dying = U.dying_tick, head = U.head_tick, downed = U.downed_tick, ko = U.ko_tick,
		car = Car.tick, daze = U.daze_tick, stun = U.stun_tick, rocked = U.rocked_tick, panic = U.panic_tick,
		shock = U.shock_tick, rise = U.rise_tick, buckle = U.buckle_tick,
	}

	-- Fire, water and the small bullets of others take health without a reaction. The hidden health mustn't keep
	-- anyone going through that: when nothing of their own is left, they die. Someone whose last moments are
	-- playing already (dying, critical, out cold) dies of it when half their health more is gone.
	U.LAST = { dying = true, head = true, downed = true, ko = true, rise = true, fade = true }
	function U.worn(t: { [string]: any }): boolean
		local real, st = T.real(t), t.state
		if real > 0 or st == "car" or t.mount or (U.LAST[st] and real > -0.5 * T.real_max(t)) then
			return false
		end
		local fire = T.burning(t)
		if not fire and S.weapon_cls == "fist" and S.now - t.last_punch < 12 then
			return false -- a fist fight: falling over cost them that, and the next punch knocks them out
		end
		if not t.by_player then
			local ok, by = call("ENTITY::HAS_ENTITY_BEEN_DAMAGED_BY_ENTITY", "h,h,b,b->b", t.handle, S.player or ZERO_HANDLE,
				true, true)
			t.by_player = ok and by == true
		end
		W.collapse(t, 0, if fire then "burned to death" else "nothing left of them", nil, nil, st == "ko")
		return true
	end

	function U.ped(t: { [string]: any })
		local h = t.handle
		local hp = N.health(h)
		if hp == nil then
			T.check_despawn(t)
			return
		end
		-- Validate before death, damage records, knockouts and queued heals.
		if not T.check_health(t, hp, true) then return end
		if hp <= 0 then
			U.died(t)
			return
		end
		local st = t.state
		local flat = st == "downed" or st == "ko" or (st == "fade" and t.phase == "lie") -- down, and to stay there
		if S.now >= t.next_dead_check then
			t.next_dead_check = S.now + (if st == "watch" then 0.5 else 0.25)
			if N.is_dead(h) then
				U.died(t)
				return
			end
		end
		if t.mount and hp >= t.last_hp and F.mount_wait(t, hp) then return end
		if S.now >= (t.ally_next or 0) and Rl.leave(t) then
			return
		end
		local opened, sure = false, false
		if cfg.kill_anyone then
			opened, sure = Rl.dud(t, hp)
			if opened then
				hp = Rl.open(t, hp, sure)
			end
		end
		if S.now >= t.prot_t then
			if cfg.kill_anyone then
				Rl.unprotect(t, hp, false)
			elseif t.unprot then
				Rl.restore(t)
			end
		end
		local drop = t.last_hp - hp
		-- a fall: the landing's own damage is the fall's, not a hit (Fl decides what it does)
		if Fl.watch(t, st) then
			st = t.state
			if S.now - S.shot_t > 0.6 then
				drop = 0
			end
		end
		local ready = S.now >= t.grace_until
			or (drop >= 0.5 * T.real_max(t) and S.now - S.shot_t > 0.6) -- (no fall takes that much)
		if not ready and st == "watch" and drop > 2 and S.weapon_cls == "gun" and S.now - S.shot_t < 0.3 then
			-- back on their feet for under a second and shot again: the game has to say it was you
			local okr, by = call("ENTITY::HAS_ENTITY_BEEN_DAMAGED_BY_ENTITY", "h,h,b,b->b", h, S.player, true, true)
			ready = okr and by == true
		end
		local soft = false -- fists, rubber, a shove: that never kills
		if st ~= "car" and drop > (if st == "watch" or t.mount or (S.nl == "taser" and not flat) then 0 elseif flat then 2 else 1) and ready then
			local hit = H.read(t, drop)
			-- people on the ground or out cold: bleeding moves health a little, only real hits count
			local counts = not hit.void
			if counts and flat then
				counts = drop > 2 and (hit.by_player or hit.melee or hit.cls == "car" or drop >= 20)
			end
			if counts then
				if hit.by_player then
					t.by_player = true
					if not opened then
						Rl.felt(t)
					end
					if hit.zone == "head" and hit.cls == "gun" then
						t.head_kill = true -- if they die of it, a head kill
					end
					W.head_shot(t, hit)
				end
				local fists = hit.cls == "fist" and (st == "watch" or st == "rocked" or st == "daze")
				local out = fists and F.at_line(t) and not t.mount and F.game_out(t)
				if not out and (t.mount or hit.cls == "fist") and F.mount_hit(t, hit, hp) then return end
				hp = H.scale(t, hit, hp)
				t.last_hp = hp
				t.seen_t = S.now
				if cfg.log_hits then
					U.log_hit(t, hit, hp)
				end
				if hit.sn and cfg.sn_nofly then
					t.sn_cap = S.now + 2.5
				end
				soft = hit.cls == "fist" or hit.cls == "rubber" or hit.cls == "taser"
				if hit.blast and hp - t.buffer <= 0 then
					t.free_until = S.now + 4 -- the blast throws them
					W.collapse(t, 0, "killed by an explosion", nil, nil, st == "ko")
					return
				end
				local f = U.HIT[st]
				if hit.cls == "rubber" or hit.cls == "taser" then
					f = Nl.on_hit
				else
					t.nl_real = nil -- a real wound: no longer only bruised
				end
				if fists and F.at_line(t) and (out or F.game_out(t)) then
					f = F.game_ko
				elseif fists then
					if t.low and cfg.fight_on and hp <= t.owned_max / 3 then
						t.ko_look = S.now + 0.3 -- was that the game's knockout?
						t.ko_fair = not hit.down and hit.zone == "head" and hp < t.owned_max / 3 - 1
					end
					if F.clinched(t) then
						f = F.clinch_hit
					end
				elseif f ~= Nl.on_hit and hit.cls ~= "car" and not flat and not t.mount and F.clinched(t) then
					f = F.hold_hit
				end
				if f ~= nil then
					f(t, hit, hp)
				end
				if hit.cls == "fist" and S.tracked[h] == t then
					F.ripen(t, hit.zone == "head" or hit.zone == "neck")
				end
				if S.now < t.sn_cap then
					P.queue(h, 0, 0, 0, 0.7, 0.05, 2.0)
				end
				if hit.zone == "head" and ((hit.cls == "gun" and not hit.sn) or hit.cls == "rubber") then
					Rx.maybe(t, S.tracked[h] ~= t) -- the hands snap to the head, the knees jerk
				end
				if S.tracked[h] ~= t then
					return
				end
			else
				soft = hit.void and (hit.melee or hit.cls == "car")
				if soft and (drop > 2 or t.buffer >= 1000) then
					hp += drop -- a grab, a shove, or one blow the game took in two parts: nothing lost
					N.set_health(h, hp)
				elseif hit.void and hit.player_contact then
					t.by_player = true -- your fire
				end
				t.last_hp = hp
			end
		elseif st ~= "car" and drop > 2 and (t.struck or (S.weapon_cls == "gun" and S.now - S.shot_t < 0.6)) then
			-- They only just went down and are shot again: too soon for another reaction, but the wound
			-- counts. The fall's own damage doesn't: the game has to say it was you.
			local hit = H.read(t, drop)
			local rubber = hit.player_contact and hit.cls == "rubber"
			if rubber then
				t.by_player = true
				hp = H.scale(t, hit, hp)
				if cfg.log_hits then
					U.log_hit(t, hit, hp)
				end
			elseif hit.player_contact and hit.cls == "gun" then
				t.by_player = true
				if not opened then
					Rl.felt(t)
				end
				hp = H.scale(t, hit, hp)
				B.on_hit(t, hit)
				if st ~= "ko" then
					N.voice(t, "scream", 0.5)
				end
				if cfg.log_hits then
					U.log_hit(t, hit, hp)
				end
				t.last_hp = hp
				if W.head_shot(t, hit) then
					t.head_kill = true
					if W.head_ends(t.hs, hit.wm, hit.down or flat) then
						W.collapse(t, 0, "shot in the head again", nil, nil, true)
						return
					end
				elseif st == "fade" and hit.zone ~= "head" and hit.zone ~= "neck" and W.fade_ends(t, hit) then
					W.collapse(t, 0, "head wound: shot again and again", nil, nil, true)
					return
				end
				if U.worn(t) then
					return
				end
			elseif t.struck then
				hp = H.scale(t, hit, hp) -- not yours, but it took nearly everything: the hidden part comes back
			end
			t.last_hp = hp
			if rubber then
				Nl.on_hit(t, hit, hp, true)
			end
		else
			t.last_hp = hp
		end
		if drop > 0 and ready and not soft and t.last_hp <= t.buffer and S.tracked[h] == t and U.worn(t) then
			return
		end
		-- a shot through the heart
		if t.heart_t > 0 and S.now >= t.heart_t and t.state ~= "dying" and t.state ~= "car" then
			t.heart_t = -1
			W.collapse(t, 0.1, "heart shot", nil, nil, t.state == "ko")
			return
		end
		if t.ko_look ~= nil then
			F.look(t)
		end
		if S.nl ~= nil or t.nl_t ~= nil or t.nl_low then
			Nl.tick(t)
		end
		if S.now >= (t.rule_next or 0) then
			F.rules(t)
		end
		local held = (F.grabbing() or t.held_t ~= nil) and not t.mount and F.held(t)
		if held and (t.state == "watch" or t.state == "rocked" or t.state == "daze" or t.state == "stun"
			or t.state == "shock" or t.state == "panic" or t.state == "buckle") and F.hold_tick(t) then
			return
		end
		if t.low or t.freed or t.bare then
			F.settle(t)
			if S.tracked[h] ~= t then return end
		end
		if t.unko_until ~= nil then
			F.unko_tick(t)
		end
		if t.drip_until ~= nil then
			B.drip_tick(t)
		end
		if t.let_go and t.state ~= "ko" then
			t.let_go = false
		end
		local tick = U.TICK[t.state]
		if tick ~= nil and not (held and F.wait(t)) then
			tick(t)
		end
		if t.clasp and S.tracked[h] == t then
			W.clasp_check(t)
		end
		if S.tracked[h] == t then
			B.bleed(t, t.dtw or S.dtw)
		end
	end
end

return Reactions
