-- Agii's Euphoria v7.5.2 (agiis_euphoria.luau) for GTA VI 1.0.2.1 under VISE 0.5.x
-- Made by Agnar, with help from Claude Opus 5.5
--
-- People react to gunshots, fists, bats, knives and cars the way hurt people do, and more of
-- them live through it - in a bad way.
--   Shots:  head, neck, heart, chest, belly, spine, arms and legs all play out differently. Many
--           live through a headshot: dazed, stumbling, seizing, or crawling on the ground. Every
--           wound makes it worse: a limp, a worse aim, groaning, until they go down or pass out.
--   Guns:   pistols, SMGs, rifles, shotguns and snipers each have their own deadliness, damage,
--           knockdown and bleeding (the Guns tab).
--   Snipers: a headshot drops them dead where they stand; a body hit never throws anyone, it puts
--           them down or slumps them against a wall or car behind them, where they sit dying.
--   Panic and shock: someone you shoot may run off screaming, or drop the gun and charge at you,
--           wander lost crying for help, or freeze. Everyone else reacts the game's own way.
--   Fights: long fist fights, fighter types, stamina, jelly legs, delayed knockouts, sucker
--           punches, grabbing a car or a wall, giving up, round two, a beaten face that drips.
--   Knockouts: out cold, arms reaching up stiff, then a seizure, then still. Many wake up later
--           and walk around hurt.
--   Blood:  wounds bleed, drip on the ground as people move, and people bleed out.
--   Cars:   what happens to someone you hit depends on how fast you were going.
--
-- v7.5.2: no more backflips. The game's own headshot damage kills whatever the health (66,834
--         measured), so a sniper headshot never reached the mod's "drop dead": the game played
--         its death with the full bullet push, and the speed cap held the hips while the body
--         turned over them. Now every sniper kill is held still for a moment, no push and no
--         turn, so they sink down where they stand; also people the mod wasn't watching yet.
--         Blood comes out of the back and the kill counts in Stats > Sniper. vise.log says once
--         whether the game takes the hold.
-- v7.5.1: snipers far away. The person in your sights is watched at any range now (a ray from the
--         camera finds them), so the sniper rules and the hidden health work at 300 m too;
--         before, anyone past about 60 m got the game's own death (the backflip). A sniper
--         headshot the game kills outright no longer comes back as a headshot survivor
--         (Headshot kills counts there too). Wall slumps look beside them too, not only behind.
--         Settings are stored as one value: VISE keeps at most 256 values per script, so the
--         settings added since v7.3 (fall damage, Kill anyone, Pad buttons, the window,
--         snipers) were never saved. vise.log says once when they moved, and once for the
--         first long-range watch, sniper headshot and wall slump.
-- v7.5: snipers. A sniper headshot drops them where they stand, limp and silent (Headshot kills:
--       98%, the heavy .50 always). No sniper hit throws anyone (No flying). A body hit puts them
--       down on the spot, or into a wall or car close behind them: they stumble back into it,
--       hold themselves up a moment, slide down and sit there dying (Wall slump, Sitting time;
--       Brutal sits and holds on longer). A leg hit takes the leg for good, an arm hit drops the
--       gun, a heart shot from far off freezes them before they fold; blood lands behind them.
--       Walls and cars are found with rays, never with the game's closest-car search (it stopped
--       the game in v7.4); vise.log says once if rays work. Main > Test: Sniper head, Sniper
--       body, Wall slump. Stats > Sniper.
-- v7.3.4: the VISE window opens at a set size (Window > Size; drag its corner for any size), its
--       sections fold, descriptions sit behind ? buttons and choices on one line, and it has a
--       Window tab of its own. vise.log says once what VISE's own pad read sees. The menu's About
--       no longer lists the AI helper (this file and GitHub still credit it).
-- v7.3.3: Main > Pad buttons (R1 + L1 + Up or R1 + Up opens the menu from a controller), Main >
--       In VISE menu (every setting in VISE's own menu again, as before v7), a controller report
--       in vise.log (with Log hits on) and a smaller compact build (spare spaces gone).
-- v7.3.2: Main > No limits: Kill anyone (people the game protects, like club staff, can be hurt
--       and die), Allies too, and Guns anywhere (a try at keeping weapon choice on where the game
--       turns it off).
-- v7.3.1: the menu always uses the game's look. The "Menu drawing: Overlay" choice is gone: it
--       drew the menu as a white screen and stayed on screen after switching back to Game.
-- v7.3: fall damage (World tab > Falls), fall tests and stats; downed people no longer spin round.
-- v7.2: a new standard: brutal and long-living, dramatic deaths, long fist fights, pain sounds
--       often (the Cry gap paces everyone), light blood on the ground, heavy bodies that don't
--       slide (weight 0.85, grip 2.3 in every preset); knocked-out arms rise whole and slowly,
--       then lock stiff; credits.
-- v7.1: no more lag where people bled: blood drops are spaced out (never on top of each other)
--       and capped around each place; a speed note in vise.log if an update ever gets slow.
-- v7.0: a Guns tab (each gun type its own deadliness, damage, knockdown and bleeding), everyone
--       near you watched before the first shot, revived headshot survivors get back up, spine
--       shots that drop people for good, a head reflex (hands snap to the head, even on the
--       dead), frozen in shock staring at the wound, fighting to stay on their feet, crawling
--       away (experimental), blood drops while they move, new seizures (stiff legs, arms rising,
--       trembling), long fist fights with sucker punches, the hand on the head instead of in the
--       air after a knockout, stats that count every kill, named saves, F1 for the menu, plain
--       descriptions with a "More info" key.
-- v6.0: headshot survivors, spine shots, badly wounded people, panic and shock, fist fight
--       features, drops from beaten faces, a revive catch, every menu row explained.
-- v5.0: knockouts with posturing and seizures, concussions, paralysis, rationed blood pools.
-- v4.0: fights, knockouts, bat head trauma, blood and bleeding, hit spots, car hits.
-- v3.0: head wounds, paralysis, legs giving out, downed people, tough people, pain sounds.
-- v2.0: death styles, hands on wounds, heavy bodies, presets, save slots.
-- v1.1: pushes wait for the ragdoll, anti-launch speed cap.
--
-- Keys:   F1 opens the menu (change it on the menu's first tab). In the menu: arrows move, Enter
--         picks, Left/Right change a value, Q / E change tab, Space shows more info on rows that
--         have it, Backspace closes (pad: D-pad, A, X, B, LB/RB).
--         Ctrl+Shift+R  mod on/off
--         Ctrl+Shift+T  test on the person at your crosshair (pick the test on the menu's first tab)
-- Settings file: scripts\.data\agiis_euphoria.json (in the game folder).   Log: vise.log, "agiis_euphoria:".
-- Menu flicker: VISE ticks scripts at most tick_hz times a second (vise.ini). Above that frame
-- rate some frames get no menu: tick_hz = 240 fixes it.

local TAG = "agiis_euphoria: "
local VERSION = "7.5.2"
local function log(msg: string)
	vise.log(string.sub(TAG .. msg, 1, 250))
end

-- The game-look menu kit that ships with VISE (scripts\lib\ui_kit.luau). It must load while this
-- script loads: it hooks the HUD then.
local ui_ok, ui_mod = pcall(require, "ui_kit")
local UI: any = if ui_ok then ui_mod else nil
if not ui_ok then
	log("menu kit failed to load; the menu is off: " .. tostring(ui_mod))
end

local ZERO_HANDLE = string.rep("\0", 16)
local ZERO_U64 = "0x0000000000000000"

local function set_of(list: { number }): { [number]: boolean }
	local s = {}
	for _, v in list do
		s[v] = true
	end
	return s
end

local K = {
	RELAX = 0x4349E22B, -- joaat("relax"): limp, falls where they stand
	SCRIPT = 0xE7A8CDF1, -- joaat("script"): natural-motion behaviour picked by a preset
	NM_DEFAULT = 0xAEF795DB, -- the preset the game's own scripts pass with "script"
	IK_HEAD = 1,
	IK_LEFT = 3,
	IK_RIGHT = 4,
	-- GTA VI bone ids are joaat hashes of the bone names (SKEL_Head = 0x34C53E77)
	HEAD_BONE = 0x34C53E77,
	NECK_BONE = 0x912C4DB2,
	PELVIS = 0x8133DE19, -- SKEL_Pelvis
	L_HAND = 0xA49BBD43, -- SKEL_L_Hand
	R_HAND = 0xB35ABA83, -- SKEL_R_Hand
	L_FOREARM = 0x052EA8FA,
	R_FOREARM = 0xB409B89D,
	L_UPPERARM = 0x3363E579, -- SKEL_L_UpperArm (where it sits: the shoulder joint)
	R_UPPERARM = 0x0295D8F8,
	L_CALF = 0xAF6F89C0,
	R_CALF = 0xD1BD2D01,
	L_FOOT = 0x3EC3BB37,
	R_FOOT = 0xAFCE3373,
	KNUCKLES = 0xE9578D10,
	MAX_TRACKED = 40,
	FORGET_AFTER_S = 25.0,
	RAGDOLL_WAIT_S = 0.4,
	LIVE_CLAMP_S = 1.6,
	DEATH_CLAMP_S = 3.0,
	MAX_PUSHES = 40,
	MAX_CORPSES = 16,
	CORPSE_S = 75.0,
	HOLD_MS = 12000, -- one "keep them down" ragdoll; renewed well before it ends
	WORLD_HZ = 60, -- people are updated at most this often (the menu draws every tick)
	TAKEDOWN = 15000, -- a melee hit this big is the game's takedown or finisher
	HEADSHOT_RAW = 25000, -- a gunshot this big is the game's headshot
	-- the menu's pause: a time scale of 0.0 locks the game's time scale in 1.0.2.1, 1% doesn't
	PAUSE_SCALE = 0.01,
	CHEST = 0xF242374F, -- SKEL_Spine2
	-- SKEL_Spine0..5 and SKEL_Spine_Root: a bullet here can cut the spinal cord (most body shots
	-- land on Spine4 and Spine5)
	SPINE = set_of({ 0x41E5D6A1, 0xE07293B0, 0xF242374F, 0x2B3FA955, 0xFA0CC6E4, 0xA54D1D66, 0x9E0FB7AF }),
	THIGH = set_of({ 0x3314F242, 0x364E7F26, 0x5F097801, 0x3A4CDB89 }),
	UPPER_ARM = set_of({ 0x3363E579, 0x0295D8F8, 0x00180D63, 0x1C4C0081 }),
	DOWNED_NAMES = {
		spine = "paralysed", leg_fatal = "leg wound", bleed = "bleeding out", leg = "leg wound", drop = "down",
		car = "hit by a car", brain = "brain injury", crit = "critical", gut = "winded", wounds = "badly wounded",
		beaten = "beaten", fall = "fall injury", wall = "against the wall",
	},
	-- how fast a wound bleeds: the part of a person's health lost per second (more wounds add up,
	-- each a little less, never past BLEED_CAP)
	BLEED_RATE = { head = 0.004, neck = 0.02, chest = 0.01, belly = 0.008, body = 0.008, arm = 0.003, leg = 0.004 },
	BLEED_CAP = 0.03,
	-- Small drops (beaten faces, blood trails) are the game's blood pools: each one stays and costs
	-- the game something to draw. Dozens on one spot made it slow to look there, so they are spaced
	-- and capped: never two within DROP_GAP metres, at most DROPS_NEAR within DROPS_NEAR_R metres,
	-- DROPS_A_MINUTE a minute for everyone together (a drop counts for DROP_KEEP_S seconds).
	DROPS_A_MINUTE = 40,
	DROP_GAP = 0.45,
	DROPS_NEAR = 30,
	DROPS_NEAR_R = 25.0,
	DROP_KEEP_S = 300.0,
	BUFFER_VALUES = { 0, 1000, 30000, 100000, 250000 },
	BUFFER_NAMES = { "Off", "1,000", "30,000", "100,000", "250,000" },
	MAX_SAVES = 12,
}

-- body zone of each bone (joaat of the bone names); other bones are placed by height
local BONE_ZONE: { [number]: string } = {}
for zone, list in {
	head = { 0x34C53E77, 0x97978081, 0xBD848D90, 0xD8B2E004, 0xEC73084C, 0x6FFC153C },
	neck = { 0x912C4DB2, 0x9ABA60CE, 0xE4A0F422, 0x216B0232, 0x5F057D66 },
	-- SKEL_Spine2..5, the collarbones and a chest bone with no known name
	chest = { 0x2B3FA955, 0xF242374F, 0xFA0CC6E4, 0xA54D1D66, 0xFB61FBB5, 0xB13045DC, 0x8BABE5A3 },
	belly = { 0xE07293B0, 0x41E5D6A1, 0x9E0FB7AF, 0x6686685C, 0x8133DE19 },
	arm = { 0x3363E579, 0x052EA8FA, 0xA49BBD43, 0x00180D63, 0x01F59E40, 0xDCDEB1D9, 0x3331F5D7,
		0xB14F571A, 0x0295D8F8, 0xB409B89D, 0xB35ABA83, 0x1C4C0081, 0xE20B1327, 0xD70D3104, 0x81D2D8BE,
		0x04666F78 },
	leg = { 0x3314F242, 0xAF6F89C0, 0x3EC3BB37, 0x7E92B994, 0x5F097801, 0xE0F536E8, 0x364E7F26, 0xD1BD2D01,
		0xAFCE3373, 0xC5AE0503, 0x3A4CDB89, 0x613868BD },
} do
	for _, b in list do
		BONE_ZONE[b] = zone
	end
end

-- the player's weapon: "fist", "blunt", "blade" (others are asked of the game: melee or gun)
local WEAPON_CLASS: { [number]: string } = {
	[0x5595784F] = "fist", -- unarmed
	[0xA2719263] = "fist", -- unarmed (older name)
	[0xE9578D10] = "fist", -- brass knuckles (they hit harder)
}
for _, w in { 0xA856495A, 0x185AE7B8, 0x29E48687, 0x304358ED, 0x3BB4EDF6, 0x573FE73A, 0xF59F9D17, 0x92B24A47,
	0xC9B42369, 0x027DF103, 0xD39BACD9, 0x0208AC5F, 0x1D1EABBB, 0x2B14D923, 0x6D3C24F6, 0x74FBF8D2, 0x2EDAFB4B,
	0x2ADA4BA0, 0xDC972F17, 0x25DCBACC } do
	WEAPON_CLASS[w] = "blunt" -- bats, batons, hammers, crowbar, golf clubs, pipes, wrenches, pool cue
end
for _, w in { 0x8D6185FC, 0x98E79C22, 0x4969611C, 0xEC26DA4A, 0xBB98E9A9, 0x1F1A340C, 0x6B992EEE, 0x6A3089E9,
	0xA17B7528, 0x3DEF9F33, 0xD5B28DE0, 0xED6E6008 } do
	WEAPON_CLASS[w] = "blade" -- knives, cleaver, machete
end

-- Gun types for the Guns tab: 1 pistol, 2 SMG, 3 rifle (machine guns too), 4 shotgun, 5 sniper,
-- 6 anything else. Weapon hashes by name from the game's own weapon text; guns not listed are
-- sorted by the game's weapon group (GROUP_PISTOL...), else "other".
local GUN_KEYS = { "pi", "sm", "ri", "sg", "sn", "ot" }
local GUN_NAMES = { "pistol", "SMG", "rifle", "shotgun", "sniper", "other gun" }
local WEAPON_TYPE: { [number]: number } = {}
for gt, list in {
	{ 0x0905EDB5, 0x0D8D730A, 0x1EA1A5F8, 0x29A36C83, 0x3053EF4E, 0x3058D715, 0x3AE85D33, 0x57F8C9B6, 0x61608186,
		0x72D1DA9D, 0x7351511C, 0x79ED8F18, 0x7A06F871, 0x7F0243FE, 0x83E01A9B, 0x857A5CD9, 0x8FC7EF8A, 0x98FD64C0,
		0x9BADFC50, 0xA3A53E1C, 0xB6617F6E, 0xBA57F42A, 0xBA5C92A6, 0xBB05E17E, 0xBD7738E4, 0xC79AFBE5, 0xC911BFE8,
		0xEAF37D56, 0xF30B0622 },
	{ 0x23046C43, 0x243A8090, 0x24784CF6, 0x34AF1DB6, 0x457BFA09, 0x4BEF5D10, 0x4CAA58EA, 0x5C8D3FBB, 0x7074FFEF,
		0x7DA48F3F, 0x91565D94, 0xBCD8E602, 0xD61F5F2D, 0xD993F28B, 0xDBF16A2E, 0xE8200B5D, 0xF8633A63 },
	{ 0x0A1A9ED3, 0x0E1E5FB9, 0x260E29A8, 0x2B9F448B, 0x331E81BD, 0x369B15FB, 0x433E022D, 0x54BE4720, 0x7537DA1A,
		0x88996B66, 0x8B79A666, 0xA13BCF8E, 0xA1A410AF, 0xA8E92E55, 0xAA6E1BAB, 0xAC7C117B, 0xB2051B12, 0xB4CEB6BD,
		0xB935906B, 0xCD64ED9F, 0xD25BA34B, 0xE1697765, 0xE9203A47, 0xEF095C0C, 0xF2FB85F4, 0xF31CA13A, 0xF6850EB5,
		0xFA94B2A7, 0xFE23E55B, 0xFE4F1686 },
	{ 0x07CF1F5A, 0x0CFB4649, 0x1E83BCDB, 0x3A06D479, 0x3FE3E5E2, 0x47DA1DB2, 0x4ACFC529, 0x57B99612, 0x632318EC,
		0x731A673B, 0x820C695B, 0x886950EC, 0x90617EE6, 0x9FEF19BC, 0xA4C79BDE, 0xAFA633BB, 0xB4465A0D, 0xCF54BB17,
		0xD5CBE3C6, 0xD75ABF0B, 0xDA8C5BF2, 0xE33BF980, 0xF802B279, 0xF83634D3 },
	{ 0x062A5E7F, 0x40A09237, 0x49C9C264, 0x534C170A, 0x55230E04, 0x5CDDCF5F, 0x7B06C824, 0x9A4E3D8B, 0xBD56DB74,
		0xC5377222, 0xD9B59571, 0xDE4AFAD0, 0xE41ED6A6 },
} do
	for _, w in list do
		WEAPON_TYPE[w] = gt
	end
end
-- the game's weapon groups (joaat("GROUP_PISTOL")...); machine guns count as rifles
local GUN_GROUP: { [number]: number } = {
	[0x18D5FA97] = 1, [0xC6E9A5C5] = 2, [0x39D5C192] = 3, [0x451B04BC] = 3, [0x33431399] = 4, [0xB7BBD827] = 5,
}

-- Damage packs that make people bloody in 1.0.2.1. Which body part each one covers isn't known:
-- try them in the Blood lab and pick the ones that look right.
local PACKS = {
	{ "Blood A", 0x34299488 },
	{ "Blood B", 0xECDB5427 },
	{ "Blood C", 0xD7D636E5 },
	{ "Blood D", 0x2222B503 },
	{ "Hands", 0xFA2CAD42 },
	{ "Mud", 0xBD2F3424 },
	{ "None", 0 },
}
local PACK_NAMES = {}
for i, p in PACKS do
	PACK_NAMES[i] = p[1]
end

-- limbs for posturing and seizures: { bone id, "arm" | "leg" }
local LIMBS = {
	{ K.L_HAND, "arm" }, { K.R_HAND, "arm" }, { K.L_FOREARM, "arm" }, { K.R_FOREARM, "arm" },
	{ K.L_CALF, "leg" }, { K.R_CALF, "leg" }, { K.L_FOOT, "leg" }, { K.R_FOOT, "leg" },
}
-------------------------------------------------------------------------------------------------
-- Settings (saved between game sessions in scripts\.data\agiis_euphoria.json)
-------------------------------------------------------------------------------------------------
local DEFAULTS = {
	enabled = true,
	menu_vk = 0x70, -- F1 (a Windows virtual-key code)
	menu_pause = true, -- the world stops while the menu is open
	menu_draw = 1, -- not used since v7.3.1 (the menu always uses game sprites); kept so older settings load
	menu_pictures = false, -- the game's own pictures (palms, row bar); off: drawn ones, steadier
	pad_open = 2, -- controller buttons that open the menu: 1 off, 2 R1 + L1 + Up, 3 R1 + Up
	vise_menu = true, -- every setting in VISE's own menu too
	vw_desc = 2, -- descriptions in the VISE window: 1 hidden, 2 behind "?", 3 always
	vw_size = 2, -- size the VISE window opens at: 1 small, 2 medium, 3 large
	kill_anyone = false, -- No limits: people the game protects can be hurt and die
	kill_allies = false, -- ...people at your side (your group) too
	guns_anywhere = false, -- a try at keeping weapon choice on where the game turns it off
	log_hits = false,
	test_kind = 1,

	-- deaths: how often each is picked for a fatal body shot (weights, 0 = never)
	w_shock = 4.0,
	w_stagger = 4.5,
	w_reel = 2.0,
	w_drop = 0.5,
	w_down = 4.0,
	car_grab_chance = 0.85,
	car_range = 4.0,
	shock_min_s = 2.5,
	shock_max_s = 6.0,
	shock_steps_chance = 0.45,
	stagger_min_s = 3.5,
	stagger_max_s = 8.0,
	stagger_speed = 0.5,
	reel_min_s = 2.0,
	reel_max_s = 4.0,
	lean_min_s = 2.0,
	lean_max_s = 5.0,

	-- head
	head_survive = true,
	head_instant = 0.1, -- a headshot kills on the spot
	head_fatal_chance = 0.45, -- a survivor dies in the end
	head_min_s = 6.0,
	head_max_s = 15.0,
	head_stumble = true,
	head_mult_on = true, -- experimental: the game's huge headshot damage cut down (bursts get through less)
	head_mult = 0.05,
	revive_on = true, -- experimental: killed outright by your shot a moment ago: may live on after all
	head_reflex = 0.6, -- a head hit: the hands snap to the head, the legs jerk (also on the dying and the dead)
	reflex_force = 1.0,
	w_hs_stand = 3.5, -- survivors: stand dazed, hand on the head
	w_hs_seize = 3.5, -- drop and seize
	w_hs_stumble = 2.5, -- brain-damaged stumbling
	w_hs_down = 2.5, -- down, crying, reaching
	-- spine
	spine_on = true,
	spine_chance = 0.85, -- a shot in the back on a spine bone
	spine_front_chance = 0.08,
	spine_min_s = 60.0,
	spine_max_s = 150.0,
	spine_fatal = 0.3,
	-- legs, arms, body
	leg_on = true,
	leg_drop_chance = 0.65,
	leg_live_min_s = 10.0,
	leg_live_max_s = 25.0,
	leg_down_min_s = 6.0,
	leg_down_max_s = 16.0,
	recover_chance = 0.6,
	body_drop_chance = 0.15,
	leg_stumble = true, -- running people trip when hit in the leg
	disarm_chance = 0.5, -- an arm hit makes them drop their gun
	gun_damage = 0.5, -- body shots do this much of the game's damage
	limb_damage = 0.4, -- arm and leg shots
	survive_chance = 0.7, -- a deadly body shot leaves them alive on the ground instead
	crit_fatal = 0.5, -- and they die in the end
	crit_min_s = 40.0,
	crit_max_s = 120.0,
	downed_finish = 0.15, -- shot in the body again while down: dies (a head shot: 2.5 times as likely)
	-- badly wounded: every wound they live through makes it worse
	wound_on = true,
	wound_down_at = 0.3, -- they give out with this much health left
	wound_pass_out = 0.35, -- giving out: passed out (else down on the ground)
	wound_fatal = 0.25, -- giving out: they die of it later
	exert = 1.8, -- running and fighting bleed this much faster
	buckle_on = true, -- shot again and again: the knees buckle, they stagger, then go down or keep going
	buckle_chance = 0.55,
	-- people on the ground
	downed_writhe = true,
	downed_drop_gun = true,
	downed_limb_survive = true,
	look_at_player = true,
	beg_chance = 0.5, -- people who get back up put their hands up and beg
	reach_chance = 0.7, -- people on the ground reach out
	crawl_on = true, -- experimental: people on the ground drag themselves away from you
	crawl_chance = 0.8,
	crawl_force = 1.0,

	-- health
	tough_on = true,
	tough_chance = 0.45,
	tough_min = 1.3,
	tough_max = 2.0,
	death_buffer = 100000,
	overkill_damage = 1500,
	nearby_on = true, -- everyone near you is watched (with the hidden health) before the first shot
	guard_on = true, -- experimental: the game's own damage settings, tested on the first shots and logged

	-- physics
	body_weight = 0.85,
	death_force = 2.0,
	lurch_force = 2.5,
	stagger_lurch_force = 1.0,
	lurch_pulse_ms = 450,
	lurch_gap_s = 1.0,
	corpse_grip = 2.3,
	anti_launch = true,
	max_fling = 4.5,

	-- effects
	hand_on_wound = true,
	look_hand_chance = 0.75, -- they look at the blood on their hand
	wounded_walk = true,
	hit_flinch = true,
	hit_flinch_chance = 0.6,
	slowmo_kills = false,
	slowmo_scale = 0.35,
	slowmo_s = 0.8,

	-- fights
	fight_on = true,
	fist_damage = 0.3, -- punch damage (1 = the game's)
	fist_head = 1.3, -- head punches do this much more
	fist_body = 0.5, -- body punches
	blunt_damage = 0.45, -- bats, pipes, hammers
	blade_damage = 1.0, -- knives
	fight_stand = true, -- harder to knock over in a fist fight
	knockdown_chance = 0.04,
	fight_types = true, -- brawlers, boxers, cowards, drunks, hotheads
	stamina_on = true,
	punch_feel = true, -- the head snaps away, a big punch jolts the body
	rocked_on = true, -- jelly legs after a big punch
	rocked_chance = 0.06,
	grab_chance = 0.5, -- rocked: staggers to a car or a wall and holds on
	ground_fight = true, -- on the ground: covers the face, fails to get up
	give_up = 0.5,
	round_two = 0.35, -- some come back for more
	escalate = 0.25, -- hotheads pull whatever they carry
	punch_disarm = 0.15, -- a punch knocks the weapon out of their hand
	aftermath = 0.65, -- after a beating: stagger off, lie there groaning, call for help, limp off
	ko_on = true,
	fist_ko = true, -- a beating with fists knocks out instead of killing
	ko_fist_min = 22, -- head punches it takes to knock someone out (long fights)
	ko_fist_max = 34,
	ko_bat_min = 5, -- head hits with a bat
	ko_bat_max = 12,
	ko_body = 0.15, -- a body punch counts as this much of a head punch
	ko_lucky = 0.005, -- a one-punch knockout (rare)
	sucker_chance = 0.3, -- the first punch to the head of someone not fighting you: out cold
	ko_min_s = 20.0,
	ko_max_s = 50.0,
	ko_delay = 0.3, -- out on their feet for a moment, then down
	hard_fall = true, -- knocked out falling backwards: worse (arms up, seizures, concussion)
	ko_shake = true, -- experimental: the camera shakes on a knockout punch
	ko_slowmo = true,
	body_hits_min = 35, -- body punches before the body is hurt inside
	body_hits_max = 50,
	bat_trauma = true,
	bat_daze_chance = 0.4, -- a bat to the head: concussed
	bat_fatal_chance = 0.15, -- screams, staggers, seizes and dies
	bat_ko_fatal = 0.1, -- a bat knockout they never wake from

	-- brain damage
	daze_on = true,
	daze_at = 0.7, -- concussed from this much of a knockout on
	daze_chance = 0.7,
	daze_min_s = 30.0,
	daze_max_s = 75.0,
	daze_fight = 0.4, -- the brave keep fighting
	daze_fall = 0.45, -- falls while concussed
	posture_chance = 0.85, -- knocked out: arms reach up, stiff
	posture_force = 1.0,
	seizure_chance = 0.9, -- then a seizure
	seizure_force = 1.2,
	seizure_min_s = 6.0,
	seizure_max_s = 20.0,
	wake_chance = 0.75, -- knocked-out people wake up
	wake_daze = true, -- and walk around hurt

	-- blood
	blood_on = true,
	blood_amount = 0.75,
	face_blood = true,
	face_max = 0.6, -- the most blood punches put on a face
	face_from = 6, -- face punches before any blood shows
	face_drips = true, -- a badly beaten face drips on the floor
	drip_hits = 14, -- face punches before it drips
	drip_max = 6, -- drops from one person
	drip_kind = 1, -- 1: small drops (experimental), 2: the game's blood pool
	drip_size = 0.1,
	blood_pools = true,
	pool_limit = 4, -- blood pools a minute, at most
	bleed_on = true,
	bleed_speed = 0.75,
	bleed_clot = true,
	bleed_trails = true, -- small drops under bleeding people as they move
	trail_max = 10, -- drops one person leaves
	neck_artery = 0.85, -- a neck wound cuts an artery
	artery_chance = 0.2, -- an arm or leg wound cuts an artery
	heart_chance = 0.2, -- a chest wound goes through the heart
	heart_min_s = 4.0,
	heart_max_s = 10.0,
	spot_bleed = true, -- bats, knives and guns: the same spot hit again opens up
	spot_hits = 3,
	corpse_bleed = true,
	pack_face = 1,
	pack_body = 2,
	pack_big = 3,
	pack_hands = 5,
	lab_pack = 1,

	-- cars
	car_on = true,
	car_scan = true,
	car_hurt_kmh = 25,
	car_fatal_kmh = 80,
	car_seizure = 0.4,

	-- falls (v7.3): the speed they land with says how far they fell
	fall_on = true,
	fall_hurt_m = 3.0, -- bones break from here
	fall_severe_m = 6.0, -- lying there crying, then out cold
	fall_ko_m = 10.0, -- out cold at once
	fall_deadly_m = 25.0, -- from here most die slowly
	fall_break = 0.7, -- a fall that hurts breaks a leg or an arm
	fall_stay_down = 0.3, -- broken bones: never get up while you are near
	fall_relapse = 0.35, -- out cold: wake up screaming, pass out again, die

	-- panic and shock: what people you shoot do (bystanders react the game's own way)
	panic_on = true,
	panic_chance = 0.3, -- runs off screaming
	panic_min_s = 10.0,
	panic_max_s = 22.0,
	panic_trip = 0.3,
	shock_chance = 0.35,
	shock_drop = 0.8, -- drops the gun
	w_charge = 1.0, -- runs at you screaming, swinging
	w_lost = 1.2, -- wanders off lost, crying for help
	w_freeze = 1.5, -- frozen, a hand on the wound
	lost_min_s = 15.0,
	lost_max_s = 30.0,
	fight_back = 0.25, -- the brave ones fight back after being hurt

	-- sounds: PLAY_PAIN ids. GTA VI's ids aren't documented yet: try them on the Sound tab.
	pain_sounds = true,
	downed_sounds = true,
	sound_gap_s = 2.0,
	snd_hit = 6,
	snd_hit2 = 0,
	snd_death = 7,
	snd_scream = 8,
	snd_scream2 = 0,
	snd_moan = 25,
	snd_moan2 = 0,
	snd_plead = 26,
	snd_plead2 = 0,
	snd_gasp = 0,
	lab_id = 1,

	-- guns: the Guns tab's values are used
	guns_on = true,
	-- v7.5 snipers (Guns > Sniper; sn_head and sn_down count only with Sniper wounds off)
	sn_on = true, -- headshots drop dead, no flying, body hits put them down or against a wall
	sn_kill = 0.98, -- a sniper headshot kills at once (the heavy .50 always does)
	sn_nofly = true, -- no push from a sniper hit, a slow step at most for a few seconds
	sn_wall = 0.75, -- a body hit with a wall or car close behind: they slump against it
	sn_wall_r = 2.5, -- how close behind them it must be (m)
	sn_wall_all = 1, -- wall slumps from: 1 snipers, 2 every gun (deadly hits)
	slump_s = 40.0, -- how long they sit against the wall dying (Brutal longer, Realistic shorter)
}
-- each gun type: head (how deadly a headshot is), body (damage), down (knockdown), bleed; 1 = normal
local GUN_DEFAULTS = {
	pi = { 0.8, 0.85, 0.8, 0.9 }, sm = { 0.9, 0.8, 0.7, 0.9 }, ri = { 1.2, 1.1, 1.1, 1.2 },
	sg = { 1.5, 1.3, 2.0, 1.4 }, sn = { 2.5, 2.0, 1.8, 1.5 }, ot = { 1.0, 1.0, 1.0, 1.0 },
}
for g, v in GUN_DEFAULTS do
	DEFAULTS[g .. "_head"], DEFAULTS[g .. "_body"], DEFAULTS[g .. "_down"], DEFAULTS[g .. "_bleed"] = v[1], v[2], v[3], v[4]
end

-- defaults that changed: a saved value still on an old default takes the new one
local OLD_DEFAULTS: { [string]: { any } } = {
	death_buffer = { 150, 30000 }, fist_damage = { 0.35 }, fist_body = { 0.6 }, ko_fist_min = { 8 },
	ko_fist_max = { 16 }, ko_bat_min = { 9 }, ko_bat_max = { 15 }, ko_body = { 0.25 }, ko_lucky = { 0.03 },
	knockdown_chance = { 0.1 }, blood_amount = { 1.0 }, head_fatal_chance = { 0.7 }, head_min_s = { 3.0 },
	head_max_s = { 8.0 }, spine_min_s = { 15.0 }, spine_max_s = { 45.0 }, leg_live_min_s = { 6.0 },
	leg_live_max_s = { 18.0 }, leg_down_min_s = { 4.0 }, leg_down_max_s = { 12.0 }, recover_chance = { 0.5 },
	limb_damage = { 0.7 }, beg_chance = { 0.25 }, w_shock = { 5.6 }, w_drop = { 2.2 }, w_down = { 2.0 },
	shock_min_s = { 1.5 }, shock_max_s = { 4.0 }, stagger_min_s = { 2.5 }, stagger_max_s = { 6.0 },
	stagger_speed = { 0.55 }, overkill_damage = { 900 }, sound_gap_s = { 4.0 }, bat_fatal_chance = { 0.12 },
	bat_ko_fatal = { 0.2 },
	-- v6: headshots and the spine (v5 defaults and preset values)
	head_instant = { 0.45, 0.3, 0.7, 0.35 }, spine_chance = { 0.7, 0.85 }, spine_front_chance = { 0.1 },
	spine_fatal = { 0.5, 0.4 }, survive_chance = { 0.45 },
}
OLD_DEFAULTS.head_fatal_chance = { 0.7, 0.5, 0.6, 0.75 }
OLD_DEFAULTS.spine_min_s = { 15.0, 25.0, 30.0 }
OLD_DEFAULTS.spine_max_s = { 45.0, 70.0, 80.0, 100.0 }
-- v7: long fist fights, spine shots, seizures (v6 defaults and preset values)
OLD_DEFAULTS.ko_fist_min = { 10, 8 }
OLD_DEFAULTS.ko_fist_max = { 18, 16 }
OLD_DEFAULTS.ko_lucky = { 0.02, 0.03 }
OLD_DEFAULTS.daze_at = { 0.5 }
OLD_DEFAULTS.rocked_chance = { 0.12, 0.1, 0.18 }
OLD_DEFAULTS.knockdown_chance = { 0.08, 0.1 }
OLD_DEFAULTS.spine_chance = { 0.5, 0.6, 0.7, 0.85 }
OLD_DEFAULTS.seizure_chance = { 0.6, 0.5 }
OLD_DEFAULTS.trail_max = { 60, 90 } -- v7.0 (lag where people bled)
-- settings older versions left in the file
local STALE_KEYS = { "corpse_slide", "stagger_force", "stagger_gap_s", "stagger_pulse_ms", "stumble_chance",
	"stumble_max_s", "stumble_min_s", "head_survive_chance", "headshot_instant", "headshot_mult", "downed_native",
	"ko_native", "brain_min_s", "brain_max_s", "brain_death_chance", "panic_radius", "panic_max", "panic_scream",
	"game_menu" }
-- never changed by presets, defaults or slots
local KEEP_KEYS = { enabled = true, menu_vk = true, menu_draw = true, menu_pictures = true, kill_anyone = true,
	kill_allies = true, guns_anywhere = true, pad_open = true, vise_menu = true, vw_desc = true,
	vw_size = true }

local KEY_ORDER = {}
for k, _ in DEFAULTS do
	table.insert(KEY_ORDER, k)
end
table.sort(KEY_ORDER)

local function same_value(a: any, b: any): boolean
	if type(a) == "number" and type(b) == "number" then
		return math.abs(a - b) < 1e-6
	end
	return a == b
end

local CFG_VERSION = 10
local cfg: { [string]: any } = {}
local saved_version = vise.storage.get("cfg_version")
local upgraded = saved_version ~= CFG_VERSION
local kept_settings = 0
local renewed_settings = 0
-- v7.5.1: every setting lives in one stored value, "cfg" ("key=value;..."). VISE keeps at most
-- 256 values per script and one value per setting had filled them: settings added since v7.3 were
-- never saved. Without "cfg" the old values are read, and save_settings moves them over.
local stored: { [string]: string }? = nil
do
	local s = vise.storage.get("cfg")
	if type(s) == "string" then
		local map: { [string]: string } = {}
		for _, pair in string.split(s, ";") do
			local eq = string.find(pair, "=", 1, true)
			if eq ~= nil then
				map[string.sub(pair, 1, eq - 1)] = string.sub(pair, eq + 1)
			end
		end
		stored = map
	end
end
local function stored_value(k: string, d: any): any
	if stored == nil then
		return vise.storage.get(k)
	end
	local v = stored[k]
	if v == nil then
		return nil
	elseif type(d) == "boolean" then
		return v == "true"
	end
	local n = tonumber(v)
	if n ~= nil and n == n and math.abs(n) < 1e9 then
		return n
	end
	return nil
end
for k, v in DEFAULTS do
	local saved = stored_value(k, v)
	local old_default = false
	if upgraded and OLD_DEFAULTS[k] ~= nil then
		for _, old in OLD_DEFAULTS[k] do
			if same_value(saved, old) then
				old_default = true
			end
		end
	end
	if upgraded and k == "pain_sounds" and saved == false and (type(saved_version) ~= "number" or saved_version < 4) then
		old_default = true -- v2 had them off by default
	end
	if type(saved) == type(v) and not old_default then
		cfg[k] = saved
		kept_settings += 1
	else
		cfg[k] = v
		if old_default then
			renewed_settings += 1
		end
	end
end
if upgraded and (type(saved_version) ~= "number" or saved_version < 8) then
	if cfg.menu_vk == 0x76 then
		cfg.menu_vk = 0x70 -- F7 clashed with a first-person view key: the menu moved to F1
		renewed_settings += 1
	end
	-- v7 makes fist fights long: knockouts set shorter than that move up once (Fights tab to change)
	local fists = 0
	if cfg.ko_fist_min < DEFAULTS.ko_fist_min then
		cfg.ko_fist_min = DEFAULTS.ko_fist_min
		fists += 1
	end
	if cfg.ko_fist_max < DEFAULTS.ko_fist_max then
		cfg.ko_fist_max = DEFAULTS.ko_fist_max
		fists += 1
	end
	if cfg.ko_lucky > DEFAULTS.ko_lucky then
		cfg.ko_lucky = DEFAULTS.ko_lucky
		fists += 1
	end
	if fists > 0 then
		renewed_settings += fists
		log(string.format("v7: fist fights are long now: knockout after %d-%d head punches, lucky one-punch KO %.1f%%",
			cfg.ko_fist_min, cfg.ko_fist_max, cfg.ko_lucky * 100))
	end
end
-- v7.2 has a new standard: brutal and long-living, dramatic deaths, long fist fights, pain sounds
-- often, light blood on the ground, heavy bodies that don't slide. An older install takes it once
-- for every setting it changed (the menu key, the menu look and named saves stay as they were).
local V72_KEYS = { "aftermath", "artery_chance", "bat_daze_chance", "bat_fatal_chance", "bat_ko_fatal",
	"beg_chance", "bleed_speed", "blood_amount", "blunt_damage", "body_weight", "buckle_chance",
	"car_fatal_kmh", "car_grab_chance", "car_seizure", "corpse_grip", "crawl_chance", "crit_fatal",
	"crit_max_s", "crit_min_s", "daze_chance", "daze_fall", "daze_max_s", "daze_min_s", "death_force",
	"downed_finish", "drip_max", "drip_size", "escalate", "give_up", "grab_chance", "gun_damage",
	"head_fatal_chance", "head_instant", "head_max_s", "head_min_s", "head_reflex", "heart_chance",
	"heart_max_s", "heart_min_s", "hit_flinch_chance", "ko_bat_min", "ko_max_s", "ko_min_s", "ko_slowmo",
	"lean_max_s", "lean_min_s", "leg_down_max_s", "leg_down_min_s", "leg_drop_chance", "leg_live_max_s",
	"leg_live_min_s", "limb_damage", "look_hand_chance", "lost_max_s", "lost_min_s", "panic_chance",
	"panic_max_s", "panic_min_s", "pool_limit", "posture_chance", "reach_chance", "reel_max_s", "reel_min_s",
	"round_two", "seizure_chance", "seizure_force", "seizure_max_s", "seizure_min_s", "shock_chance",
	"shock_max_s", "shock_min_s", "shock_steps_chance", "sound_gap_s", "spine_chance", "spine_fatal",
	"spine_max_s", "spine_min_s", "stagger_lurch_force", "stagger_max_s", "stagger_min_s", "survive_chance",
	"tough_chance", "trail_max", "w_down", "w_drop", "w_freeze", "w_hs_down", "w_hs_seize", "w_reel", "w_shock",
	"w_stagger", "wound_fatal", "wound_pass_out", }
if upgraded and type(saved_version) == "number" and saved_version < 10 then
	local moved = 0
	for _, k in V72_KEYS do
		if DEFAULTS[k] ~= nil and not same_value(cfg[k], DEFAULTS[k]) then
			cfg[k] = DEFAULTS[k]
			moved += 1
		end
	end
	renewed_settings += moved
	log(string.format("v7.2: the new standard settings are in (%d changed): brutal, long-living, loud, light blood, no sliding", moved))
end
if upgraded then
	cfg.enabled = true -- a new version starts switched on
	for _, k in STALE_KEYS do
		pcall(vise.storage.remove, k)
	end
end

local pending_save = upgraded or stored == nil
local save_failed = false
local function save_settings()
	local parts = table.create(#KEY_ORDER)
	for _, k in KEY_ORDER do
		table.insert(parts, k .. "=" .. tostring(cfg[k]))
	end
	local s = table.concat(parts, ";")
	-- the first time: one old value makes room (the file may hold 256 already), the rest go after
	local first = vise.storage.get("cfg") == nil
	local freed: string? = nil
	local freed_val: any = nil
	if first then
		for _, k in KEY_ORDER do
			local v = vise.storage.get(k)
			if v ~= nil then
				freed = k
				freed_val = v
				pcall(vise.storage.remove, k)
				break
			end
		end
	end
	local ok = pcall(vise.storage.set, "cfg", s)
	if not ok or vise.storage.get("cfg") ~= s then
		if first then
			pcall(vise.storage.remove, "cfg")
		end
		if freed ~= nil then
			pcall(vise.storage.set, freed, freed_val)
		end
		if not save_failed then
			save_failed = true
			log("settings: VISE would not save them (its storage is full or read-only)")
		end
		return
	end
	if first then
		for _, k in KEY_ORDER do
			pcall(vise.storage.remove, k)
		end
		log(string.format("settings: moved into one stored value (%d settings): all of them save now", #KEY_ORDER))
	end
	pcall(vise.storage.set, "cfg_version", CFG_VERSION)
end

-- "key=value;key=value" (for save slots and the log export)
local function serialize(): string
	local parts = {}
	for _, k in KEY_ORDER do
		local v = cfg[k]
		if type(v) == "number" then
			table.insert(parts, k .. "=" .. string.format("%.3f", v))
		else
			table.insert(parts, k .. "=" .. tostring(v))
		end
	end
	return table.concat(parts, ";")
end

-- what a loaded save may set (from the menu's sliders): a file from someone else can't push past them
local RANGE: { [string]: { number } } = {}

local function deserialize(s: string): number
	local n = 0
	for _, pair in string.split(s, ";") do
		local eq = string.find(pair, "=", 1, true)
		if eq ~= nil then
			local k = string.sub(pair, 1, eq - 1)
			local v = string.sub(pair, eq + 1)
			local d = DEFAULTS[k]
			if KEEP_KEYS[k] then
				continue
			end
			if type(d) == "boolean" then
				cfg[k] = (v == "true")
				n += 1
			elseif type(d) == "number" then
				local num = tonumber(v)
				if num ~= nil and num == num and math.abs(num) < 1e9 then
					local r = RANGE[k]
					if r ~= nil then
						num = math.clamp(num, r[1], r[2])
					end
					cfg[k] = num
					n += 1
				end
			end
		end
	end
	return n
end

local function apply_values(values: { [string]: any })
	for k, v in values do
		if DEFAULTS[k] ~= nil and type(DEFAULTS[k]) == type(v) and not KEEP_KEYS[k] then
			cfg[k] = v
		end
	end
	pending_save = true
end

local PRESETS = {
	{
		name = "Realistic",
		values = {
			w_shock = 5.0, w_stagger = 3.5, w_reel = 0.5, w_drop = 3.0, w_down = 3.0, w_freeze = 1.0,
			car_grab_chance = 0.7, shock_min_s = 1.5, shock_max_s = 4.0, stagger_min_s = 2.0, stagger_max_s = 5.0,
			reel_min_s = 1.5, reel_max_s = 3.0, lean_min_s = 1.5, lean_max_s = 3.5, death_force = 1.5,
			lurch_force = 1.75, slowmo_kills = false, ko_slowmo = false, head_instant = 0.5, head_fatal_chance = 0.6,
			head_min_s = 4.0, head_max_s = 10.0, head_reflex = 0.4, spine_chance = 0.75, spine_min_s = 40.0,
			spine_max_s = 120.0, spine_fatal = 0.4, leg_drop_chance = 0.75, recover_chance = 0.5,
			body_drop_chance = 0.25, tough_chance = 0.3, gun_damage = 0.8, limb_damage = 0.6, survive_chance = 0.35,
			crit_fatal = 0.7, crit_min_s = 20.0, crit_max_s = 60.0, downed_finish = 0.3, wound_fatal = 0.5,
			wound_pass_out = 0.4, bleed_speed = 1.25, blood_amount = 1.0, heart_chance = 0.3, artery_chance = 0.3,
			seizure_chance = 0.5, posture_chance = 0.6, daze_fight = 0.3, daze_min_s = 20.0, daze_max_s = 60.0,
			beg_chance = 0.3, reach_chance = 0.5, crawl_chance = 0.5, look_hand_chance = 0.5, panic_chance = 0.35,
			shock_chance = 0.2, rocked_chance = 0.05, buckle_chance = 0.4, sound_gap_s = 3.5,
			fall_hurt_m = 2.5, fall_severe_m = 5.0, fall_ko_m = 8.0, fall_deadly_m = 18.0, fall_break = 0.8,
			fall_relapse = 0.3, slump_s = 20.0, sn_kill = 1.0,
		},
	},
	{
		name = "Cinematic",
		values = {
			w_shock = 3.0, w_stagger = 3.0, w_reel = 3.0, w_drop = 0.5, w_down = 2.0, car_grab_chance = 0.9,
			stagger_speed = 0.45, death_force = 4.0, lurch_force = 3.5, stagger_lurch_force = 2.0,
			slowmo_kills = true, slowmo_scale = 0.35, slowmo_s = 0.9, head_instant = 0.2, head_fatal_chance = 0.3,
			tough_chance = 0.5, blood_amount = 1.0, look_hand_chance = 0.8, posture_chance = 0.8,
			seizure_chance = 0.7, panic_chance = 0.3, shock_chance = 0.3, w_charge = 1.5, rocked_chance = 0.15,
			ko_delay = 0.45, grab_chance = 0.6, buckle_chance = 0.6, crawl_chance = 0.6, sound_gap_s = 3.0,
			fall_hurt_m = 4.0, fall_severe_m = 8.0, fall_ko_m = 13.0, fall_deadly_m = 30.0, fall_break = 0.6,
			fall_stay_down = 0.2, slump_s = 45.0, sn_wall = 0.9,
		},
	},
	{
		name = "Brutal",
		values = {
			w_shock = 3.5, w_stagger = 4.0, w_down = 5.0, w_freeze = 2.0, head_instant = 0.05, head_min_s = 8.0,
			head_max_s = 20.0, w_hs_seize = 4.5, w_hs_down = 4.0, survive_chance = 0.8, crit_min_s = 60.0,
			crit_max_s = 150.0, spine_chance = 0.9, spine_min_s = 80.0, spine_max_s = 180.0, spine_fatal = 0.25,
			gun_damage = 0.4, limb_damage = 0.35, tough_chance = 0.55, wound_fatal = 0.2, wound_pass_out = 0.25,
			downed_finish = 0.1, buckle_chance = 0.65, beg_chance = 0.6, reach_chance = 0.8, crawl_chance = 0.85,
			look_hand_chance = 0.85, posture_chance = 0.9, seizure_chance = 0.95, seizure_max_s = 24.0,
			daze_fall = 0.5, car_seizure = 0.5, panic_chance = 0.35, shock_chance = 0.4, head_reflex = 0.7,
			bleed_speed = 0.5, blood_amount = 1.25, drip_max = 12, trail_max = 20, pool_limit = 6, sound_gap_s = 1.5,
			fall_ko_m = 9.0, fall_deadly_m = 22.0, fall_break = 0.85, fall_stay_down = 0.5, fall_relapse = 0.55,
			slump_s = 75.0, lean_min_s = 3.0, lean_max_s = 6.5, sn_wall = 0.85,
		},
	},
}

-------------------------------------------------------------------------------------------------
-- Small helpers
-------------------------------------------------------------------------------------------------
-- The sandbox has no math.random: a small xorshift generator, stirred with the host clock.
local rng_state = 0x2545F491
local function rand(): number
	rng_state = bit32.bxor(rng_state, bit32.lshift(rng_state, 13))
	rng_state = bit32.bxor(rng_state, bit32.rshift(rng_state, 17))
	rng_state = bit32.bxor(rng_state, bit32.lshift(rng_state, 5))
	if rng_state == 0 then
		rng_state = 0x2545F491
	end
	return (rng_state % 1000000) / 1000000
end
local function rand_range(a: number, b: number): number
	if b < a then
		a, b = b, a
	end
	return a + (b - a) * rand()
end
local function rand_int(a: number, b: number): number
	a, b = math.floor(a), math.floor(b)
	if b < a then
		a, b = b, a
	end
	return math.min(b, a + math.floor(rand() * (b - a + 1)))
end
local function chance(p: number): boolean
	return p > 0 and rand() < p
end

local function lerp(a: number, b: number, t: number): number
	return a + (b - a) * math.clamp(t, 0, 1)
end

local function valid(h: any): boolean
	return type(h) == "string" and #h == 16 and h ~= ZERO_HANDLE
end

local function call(name: string, sig: string, ...: any): (boolean, ...any)
	return pcall(vise.native.call, name, sig, ...)
end

-- bone hashes are unsigned; natives take them as signed 32-bit numbers
local function to_i32(u: number): number
	u = math.floor(u)
	if u >= 0x80000000 then
		return u - 0x100000000
	end
	return u
end

local function normalize(x: number, y: number): (number, number)
	local len = math.sqrt(x * x + y * y)
	if len < 0.001 then
		return 0, 1
	end
	return x / len, y / len
end

local function norm3(x: number, y: number, z: number): (number, number, number)
	local len = math.sqrt(x * x + y * y + z * z)
	if len < 0.001 then
		return 0, 0, 1
	end
	return x / len, y / len, z / len
end

local function rotate(x: number, y: number, ang: number): (number, number)
	local c, s = math.cos(ang), math.sin(ang)
	return x * c - y * s, x * s + y * c
end

-- picks a name by weight: { { name, weight }, ... }
local function pick(list: { { any } }, fallback: string): string
	local total = 0
	for _, e in list do
		total += math.max(0, e[2])
	end
	if total <= 0 then
		return fallback
	end
	local r = rand() * total
	for _, e in list do
		r -= math.max(0, e[2])
		if r <= 0 then
			return e[1]
		end
	end
	return fallback
end

-- keys -------------------------------------------------------------------------------------------
local VK_NAMES: { [number]: string } = {
	[0x05] = "Mouse 4", [0x06] = "Mouse 5", [0x08] = "Backspace", [0x09] = "Tab", [0x0D] = "Enter",
	[0x13] = "Pause", [0x14] = "Caps Lock", [0x1B] = "Esc", [0x20] = "Space", [0x21] = "Page Up",
	[0x22] = "Page Down", [0x23] = "End", [0x24] = "Home", [0x25] = "Left", [0x26] = "Up", [0x27] = "Right",
	[0x28] = "Down", [0x2D] = "Insert", [0x2E] = "Delete", [0x6A] = "Num *", [0x6B] = "Num +", [0x6D] = "Num -",
	[0x6E] = "Num .", [0x6F] = "Num /", [0x90] = "Num Lock", [0x91] = "Scroll Lock", [0xBA] = ";", [0xBB] = "=",
	[0xBC] = ",", [0xBD] = "-", [0xBE] = ".", [0xBF] = "/", [0xC0] = "`", [0xDB] = "[", [0xDC] = "\\",
	[0xDD] = "]", [0xDE] = "'",
}
local function vk_name(vk: number): string
	vk = math.floor(vk)
	if vk >= 0x70 and vk <= 0x87 then
		return "F" .. tostring(vk - 0x6F)
	end
	if (vk >= 0x30 and vk <= 0x39) or (vk >= 0x41 and vk <= 0x5A) then
		return string.char(vk)
	end
	if vk >= 0x60 and vk <= 0x69 then
		return "Num " .. tostring(vk - 0x60)
	end
	return VK_NAMES[vk] or string.format("key 0x%02X", vk)
end

local function key_is_down(vk: number): boolean
	local ok, down = pcall(vise.input.is_key_down, math.floor(vk))
	return ok and down == true
end

-------------------------------------------------------------------------------------------------
-- State, and the parts of the mod (tables, so they can call each other in any order)
-------------------------------------------------------------------------------------------------
local S: { [string]: any } = {
	tracked = {}, -- handle -> tracked person
	count = 0,
	now = 0.0, -- world clock (game time in seconds: slows with slow motion, stops in the paused menu)
	real = 0.0, -- real clock (seconds)
	dtw = 0.0, -- world time since the last world update
	world_acc = 0.0, -- real time since the last world update
	wtick = 0, -- world updates so far
	slowmo_until = -1.0, -- real clock
	px = 0.0,
	py = 0.0,
	pz = 0.0,
	weapon = 0,
	weapon_cls = "fist",
	next_weapon = 0.0,
	in_vehicle = false,
	veh_speed = 0.0,
	shot_t = -99.0, -- the player last fired (world clock)
	melee_t = -99.0, -- the player was last in a fight
	stats = {
		kills = 0, headshots = 0, ground = 0, shock = 0, stagger = 0, reel = 0, car = 0, drop = 0, down = 0,
		head = 0, spine = 0, legs = 0, drops = 0, recovered = 0, tough = 0, caught = 0, kos = 0, dazes = 0,
		bat_kills = 0, bled = 0, car_hits = 0, cuts = 0, survivors = 0, seizures = 0, panics = 0, crits = 0,
		stuns = 0, shocks = 0, rocked = 0, gaveup = 0, revived = 0, wounded = 0, head_kills = 0, head_hits = 0,
		reflexes = 0, crawls = 0, buckles = 0, suckers = 0, risen = 0, frozen = 0, falls = 0, broke = 0,
		wall = 0, snipe = 0,
	},
	gun = nil :: number?, -- the gun type in your hand (1 pistol ... 6 other), nil for no gun
	counted = {}, -- handle -> true: a death already counted (every kill counts once)
	counted_n = 0,
	reflexes = {}, -- head reflexes playing out right now
	last_event = "waiting",
	buffer_note = "-",
	force_note = "-",
	test_requested = false,
	logged = {},
	note_text = "",
	note_until = 0.0,
	pushes = {},
	corpses = {},
	corpse_set = {}, -- handle -> true for bodies in the list
	corpse_i = 0,
	reject = {}, -- handle -> world time: not a person we watch (checked again after that)
	next_reject_sweep = 0.0,
	pools = {}, -- world times of the last blood pools (the rationing)
	drops = {} :: { { number } }, -- the mod's drops lately: { x, y, z, world time }, oldest first
	perf_next = 0.0, -- the next look at how long the mod's updates take
	perf_logged = 0.0,
	perf_logs = 0,
	perf_started = false,
	menu_seen = false, -- the menu has been open (its first opening has the game build a font: one long update)
	perf_menu_reset = false,
	revived = {}, -- handle -> world time: brought back (never twice in a minute)
	gt_last = nil :: number?, -- the game timer (ms) at the last tick
}
-- N natives, P pushes, T tracking, H hits, W wounds and deaths, Fx posturing, seizures, reaching
-- and crawling, B blood, F fights, Car car hits, U per-person updates, Scan finding people, Pn panic
-- and shock of the people you shoot, Lab tests, M the menu, Sv named saves, Rx head reflexes, Wp guns,
-- Fl falls, Rl the No limits rules, Pd the controller and the VISE menu window
local N, P, T, H, W, Fx, B, F, Car, U, Scan, Pn, Lab, M, Sv, Rx, Wp, Fl, Rl, Pd = {}, {}, {}, {}, {}, {}, {}, {}, {},
	{}, {}, {}, {}, {}, {}, {}, {}, {}, {}, {}

-- a short message on screen (and in the log)
local function note(msg: string)
	S.note_text = msg
	S.note_until = S.real + 3.5
	log(msg)
end

-- logs a message once per key (for the experimental parts)
local function log_once(key: string, msg: string)
	if not S.logged[key] then
		S.logged[key] = true
		log(msg)
	end
end

-------------------------------------------------------------------------------------------------
-- Natives
-------------------------------------------------------------------------------------------------
function N.exists(h: string): boolean
	local ok, r = call("ENTITY::DOES_ENTITY_EXIST", "h->b", h)
	return ok and r == true
end

function N.coords(h: string): (boolean, number, number, number)
	local ok, x, y, z = call("ENTITY::GET_ENTITY_COORDS", "h,b->v3", h, true)
	if not ok or type(x) ~= "number" or type(y) ~= "number" or type(z) ~= "number" then
		return false, 0, 0, 0
	end
	return true, x, y, z
end

function N.forward(h: string): (number, number)
	local ok, fx, fy = call("ENTITY::GET_ENTITY_FORWARD_VECTOR", "h->v3", h)
	if ok and type(fx) == "number" and type(fy) == "number" then
		return fx, fy
	end
	return 0, 1
end

function N.health(h: string): number?
	local ok, hp = call("ENTITY::GET_ENTITY_HEALTH", "h->i32", h)
	if ok and type(hp) == "number" then
		return hp
	end
	return nil
end

function N.max_health(h: string): number?
	local ok, hp = call("ENTITY::GET_ENTITY_MAX_HEALTH", "h,b->i32", h, false)
	if ok and type(hp) == "number" then
		return hp
	end
	return nil
end

function N.set_health(h: string, hp: number)
	call("ENTITY::SET_ENTITY_HEALTH", "h,i32,h,b,b->", h, math.floor(hp), ZERO_HANDLE, false, false)
end

-- both kinds of max health: some people only take the ped one
function N.set_max_health(h: string, hp: number)
	call("ENTITY::SET_ENTITY_MAX_HEALTH", "h,i32->", h, math.floor(hp))
	call("PED::SET_PED_MAX_HEALTH", "h,i32->", h, math.floor(hp))
end

function N.is_dead(h: string): boolean
	local ok, r = call("PED::IS_PED_DEAD_OR_DYING", "h,b->b", h, true)
	return ok and r == true
end

function N.is_ragdoll(h: string): boolean
	local ok, r = call("PED::IS_PED_RAGDOLL", "h->b", h)
	return ok and r == true
end

function N.getting_up(h: string): boolean
	local ok, r = call("TASK::IS_PED_GETTING_UP", "h->b", h)
	return ok and r == true
end

function N.hag(h: string): number?
	local ok, ht = call("ENTITY::GET_ENTITY_HEIGHT_ABOVE_GROUND", "h,b->f32", h, false)
	if ok and type(ht) == "number" and ht > -5 and ht < 50 then
		return ht
	end
	return nil
end

function N.speed(h: string): number
	local ok, s = call("ENTITY::GET_ENTITY_SPEED", "h->f32", h)
	if ok and type(s) == "number" then
		return s
	end
	return 0
end

function N.velocity(h: string): (number, number, number)
	local ok, vx, vy, vz = call("ENTITY::GET_ENTITY_VELOCITY", "h,i32->v3", h, -1)
	if ok and type(vx) == "number" and type(vy) == "number" and type(vz) == "number" then
		return vx, vy, vz
	end
	return 0, 0, 0
end

function N.flag(name: string, h: string): boolean
	local ok, r = call(name, "h->b", h)
	return ok and r == true
end

-- Puts a ped into a natural-motion ragdoll; returns whether the game accepted it.
function N.ragdoll(h: string, kind: number, min_ms: number, max_ms: number, preset: number?): boolean
	local t = S.tracked[h]
	if t ~= nil and t.rag_lock then
		F.unlock(t)
	end
	local req = buffer.create(128)
	buffer.writeu32(req, 0x00, kind)
	buffer.writei32(req, 0x04, math.floor(min_ms))
	buffer.writei32(req, 0x08, math.floor(max_ms))
	if preset ~= nil then
		buffer.writeu32(req, 0x0C, preset)
	end
	local ok, accepted = call("PED::_REQUEST_RAGDOLL_FOR_PED", "h,buf->b", h, req)
	if ok and accepted == true then
		if t ~= nil then
			t.rag_until = S.now + max_ms / 1000
		end
		return true
	end
	return false
end

-- Pushes a ped (force at its centre of mass, world direction). Slot 4 is a dead legacy cell.
function N.push(h: string, fx: number, fy: number, fz: number)
	call("ENTITY::APPLY_FORCE_TO_ENTITY_CENTER_OF_MASS", "h,i32,v3,u64,b,b,b->", h, 1, fx, fy, fz, ZERO_U64, false,
		true, false)
end

-- A push on one bone (an index from N.bone_index), in world directions.
function N.push_bone(h: string, index: number, fx: number, fy: number, fz: number): boolean
	local ok = call("ENTITY::APPLY_FORCE_TO_ENTITY", "h,i32,v3,v3,i32,b,b,b,b,b->", h, 1, fx, fy, fz, 0.0, 0.0, 0.0,
		math.floor(index), false, true, false, false, true)
	return ok
end

-- a bone's index in this ped's skeleton (cached per person), or -1
function N.bone_index(t: { [string]: any }, bone: number): number
	local cache = t.bix
	local v = cache[bone]
	if v ~= nil then
		return v
	end
	local ok, i = call("PED::GET_PED_BONE_INDEX", "h,i32->i32", t.handle, to_i32(bone))
	v = if ok and type(i) == "number" and i >= 0 then i else -1
	cache[bone] = v
	return v
end

-- The bone the last hit landed on: a joaat hash of the bone's name.
function N.last_bone(h: string): number?
	local out = buffer.create(8)
	local ok, got = call("PED::GET_PED_LAST_DAMAGE_BONE", "h,buf->b", h, out)
	if ok and got == true then
		return buffer.readu32(out, 0)
	end
	return nil
end

function N.bone_pos(h: string, bone: number): (boolean, number, number, number)
	local ok, x, y, z = call("PED::GET_PED_BONE_COORDS", "h,i32,v3->v3", h, to_i32(bone), 0.0, 0.0, 0.0)
	if ok and type(x) == "number" and type(y) == "number" and type(z) == "number" and (x ~= 0 or y ~= 0) then
		return true, x, y, z
	end
	return false, 0, 0, 0
end

function N.offset(h: string, ox: number, oy: number, oz: number): (boolean, number, number, number)
	local ok, x, y, z = call("ENTITY::GET_OFFSET_FROM_ENTITY_IN_WORLD_COORDS", "h,v3->v3", h, ox, oy, oz)
	if ok and type(x) == "number" and type(y) == "number" and type(z) == "number" then
		return true, x, y, z
	end
	return false, 0, 0, 0
end

-- the ground under a ped
function N.feet(h: string): (boolean, number, number, number)
	local ok, x, y, z = N.coords(h)
	if not ok then
		return false, 0, 0, 0
	end
	local hag = N.hag(h)
	if hag ~= nil and hag >= 0 and hag < 3 then
		z -= hag
	end
	return true, x, y, z
end

function N.dist(h: string): number
	local ok, x, y = N.coords(h)
	if not ok or S.player == nil then
		return 999
	end
	return math.sqrt((x - S.px) ^ 2 + (y - S.py) ^ 2)
end

-- moves: drunk walking, fleeing, cowering, hands up, fighting
function N.drunk(h: string, on: boolean, level: number)
	if on then
		call("PED::_SET_PED_DRUNKNESS", "h,b,f32->", h, true, math.clamp(level, 0.0, 1.0))
		call("PED::_ADD_PED_DRUNKNESS", "h,f32,f32->", h, math.clamp(level, 0.0, 1.0), 60.0)
		call("AUDIO::SET_PED_IS_DRUNK", "h,b->", h, true)
	else
		call("PED::_RESET_PED_DRUNKNESS", "h->", h)
		call("PED::_SET_PED_DRUNKNESS", "h,b,f32->", h, false, 0.0)
		call("AUDIO::SET_PED_IS_DRUNK", "h,b->", h, false)
	end
end

function N.injured_walk(h: string, on: boolean, amount: number)
	call("PED::_FAKE_SET_PED_LOCO_INJURED", "h,b,f32->", h, on, amount)
end

function N.flee(h: string, from: string)
	call("TASK::TASK_FLEE_PED", "h,h,i32,i32->", h, from, 4, 0)
end

-- runs to a point away from the player (works when the flee task doesn't)
function N.run_away(h: string, speed: number)
	local ok, x, y, z = N.coords(h)
	if not ok then
		return
	end
	local dx, dy = normalize(x - S.px, y - S.py)
	dx, dy = rotate(dx, dy, rand_range(-0.5, 0.5))
	call("TASK::TASK_GO_TO_COORD_ANY_MEANS", "h,v3,f32,h,b,u32,f32->", h, x + dx * 35, y + dy * 35, z, speed,
		ZERO_HANDLE, false, 0, 0.0)
end

function N.cower(h: string, from: string, ms: number)
	call("TASK::TASK_COWER", "h,i32,h,i32->", h, math.floor(ms), from, 0)
end

function N.hands_up(h: string, from: string, ms: number)
	call("TASK::TASK_HANDS_UP", "h,i32,h,i32,i32->", h, math.floor(ms), from, -1, 0)
end

function N.fight(h: string, target: string)
	call("TASK::TASK_COMBAT_PED", "h,h,u32,i32,i32,i32->", h, target, 0, 16, 0, 0)
end

function N.pain(h: string, id: number)
	call("AUDIO::PLAY_PAIN", "h,i32,f32,b->", h, math.floor(id), 0.0, false)
end

-- which: "hit", "death", "scream", "moan", "plead" or "gasp"; each can have a second id, picked at random
function N.sound(h: string, which: string)
	if not cfg.pain_sounds then
		return
	end
	local t = S.tracked[h]
	if t ~= nil and t.silenced then
		return
	end
	local a = cfg["snd_" .. which]
	local b = cfg["snd_" .. which .. "2"]
	local id = a
	if type(b) == "number" and b > 0 and (type(a) ~= "number" or a <= 0 or rand() < 0.5) then
		id = b
	end
	if type(id) == "number" and id > 0 then
		N.pain(h, id)
	end
end

-- the time to a hurt person's next cry: the Cry gap setting (the seconds between cries on the
-- ground) paces everyone's cries; 3.5 s is the pace before v7.2. Never closer than 0.8 s.
function N.cry_gap(lo: number, hi: number): number
	return math.max(0.8, rand_range(lo, hi) * math.clamp(cfg.sound_gap_s, 1.0, 10.0) / 3.5)
end

-- a person's voice, at most every `gap` seconds
function N.voice(t: { [string]: any }, which: string, gap: number?)
	if S.now < t.next_voice then
		return
	end
	t.next_voice = S.now + (gap or 1.2)
	N.sound(t.handle, which)
end

-------------------------------------------------------------------------------------------------
-- Pushes and speed caps
--
-- A push waits until the ped really is a ragdoll (pushing a ped that's about to go limp gave random
-- launches in v1.0). For a while after every hit, push and death the ped's speed is capped; dying
-- bodies get tight caps set by Body weight, bodies on the ground the tightest. People thrown by a
-- car fly freely.
-------------------------------------------------------------------------------------------------
function P.caps(on_ground: boolean): (number, number)
	local w = cfg.body_weight
	local max_h = lerp(5.0, 0.8, w)
	local max_up = lerp(1.2, 0.08, w)
	if on_ground then
		max_h *= 0.35
		max_up = math.min(max_up, 0.1)
	end
	return max_h, max_up
end

local function thrown(h: string): boolean
	local t = S.tracked[h]
	return t ~= nil and S.now < t.free_until
end

-- Queues a push for a ped; a zero push only switches on the speed cap. Caps only ever get tighter.
function P.queue(h: string, fx: number, fy: number, fz: number, max_h: number, max_up: number, clamp_s: number)
	if thrown(h) then
		return
	end
	-- a sniper hit (Guns > Sniper > No flying): no push, a slow step at most
	local t = S.tracked[h]
	local sn = t ~= nil and S.now < t.sn_cap
	if sn then
		fx, fy, fz, max_h, max_up = 0, 0, 0, math.min(max_h, 0.7), math.min(max_up, 0.05)
	end
	local has_force = fx ~= 0 or fy ~= 0 or fz ~= 0
	for _, p in S.pushes do
		if p.handle == h then
			p.sn = p.sn or sn
			if p.sn then
				p.fx, p.fy, p.fz, p.pushed = 0, 0, 0, true
			elseif has_force then
				p.fx, p.fy, p.fz = fx, fy, fz
				p.pushed = false
				p.wait_until = S.now + K.RAGDOLL_WAIT_S
			end
			p.max_h = math.min(p.max_h, max_h)
			p.max_up = math.min(p.max_up, max_up)
			p.clamp_until = math.max(p.clamp_until, S.now + K.RAGDOLL_WAIT_S + clamp_s)
			return
		end
	end
	if #S.pushes >= K.MAX_PUSHES then
		table.remove(S.pushes, 1)
	end
	table.insert(S.pushes, {
		handle = h,
		fx = fx,
		fy = fy,
		fz = fz,
		pushed = not has_force,
		wait_until = S.now + K.RAGDOLL_WAIT_S,
		clamp_until = S.now + K.RAGDOLL_WAIT_S + clamp_s,
		max_h = max_h,
		max_up = max_up,
		sn = sn,
	})
end

function P.release(h: string)
	for i = #S.pushes, 1, -1 do
		if S.pushes[i].handle == h then
			table.remove(S.pushes, i)
		end
	end
end

function P.clamp(p: { [string]: any })
	local vx, vy, vz = N.velocity(p.handle)
	if vx ~= vx or vy ~= vy or vz ~= vz then
		return
	end
	local hs = math.sqrt(vx * vx + vy * vy)
	if p.sn then
		p.pk = math.max(p.pk or 0, hs) -- for the log: how fast it would have gone
	end
	local cap_h = math.max(0, p.max_h)
	if hs <= cap_h and vz <= p.max_up then
		return
	end
	local nvx, nvy, nvz = vx, vy, vz
	if hs > 0 and hs > cap_h then
		local s = cap_h / hs
		nvx, nvy = vx * s, vy * s
	end
	if nvz > p.max_up then
		nvz = p.max_up
	end
	call("ENTITY::SET_ENTITY_VELOCITY", "h,v3->", p.handle, nvx, nvy, nvz)
	S.stats.caught += 1
end

-- A sniper kill (Guns > Sniper > No flying, v7.5.2): no push, a slow step at most, and for a moment
-- no turn. The game's own headshots kill anyone (its damage is huge), and its bullet push turned
-- bodies over backwards round their hips while the speed cap held the hips: now the body's turn is
-- stopped too, so they sink down where they stand. Works on people the mod wasn't watching yet.
P.SPIN_S = 0.7 -- how long a sniper kill's turn is held
P.spin_ok = nil :: boolean? -- nil: not tried yet
P.sn_c = nil :: string? -- the person in a sniper's sights when you fired
P.sn_ct = -99.0
if vise.storage.get("spin_try") ~= nil then
	P.spin_ok = false -- the game stopped while a turn was held: never again
	log("sniper: the game stopped while a body's turn was held; only the speed cap holds them now")
end

function P.spin(p: { [string]: any })
	if P.spin_ok == false then
		return
	end
	local first = P.spin_ok == nil
	if first then
		pcall(vise.storage.set, "spin_try", "1") -- still there at the next start: this stopped the game
	end
	local ok = call("ENTITY::SET_ENTITY_ANGULAR_VELOCITY", "h,v3->", p.handle, 0.0, 0.0, 0.0)
	if first then
		pcall(vise.storage.remove, "spin_try")
		P.spin_ok = ok == true
		log(if P.spin_ok then "sniper: a killed body's turn is held here (no backflips)"
			else "sniper: the game won't hold a body's turn; only the speed cap holds them")
	end
	if ok then
		p.spins = (p.spins or 0) + 1
	end
end

function P.snipe_hold(h: string)
	if P.sn_c == h then
		P.sn_c = nil
	end
	local t = S.tracked[h]
	if t ~= nil then
		t.sn_cap = math.max(t.sn_cap, S.now + 2.5)
	end
	P.queue(h, 0, 0, 0, 0.7, 0.05, 2.0)
	for _, p in S.pushes do
		if p.handle == h then
			p.sn = true
			p.fx, p.fy, p.fz, p.pushed = 0, 0, 0, true -- a push still waiting from the hit is dropped
			p.max_h, p.max_up = math.min(p.max_h, 0.7), math.min(p.max_up, 0.05)
			p.spin_until = math.max(p.spin_until or 0, S.now + P.SPIN_S)
			P.spin(p)
			P.clamp(p)
			return
		end
	end
end

-- the person in a sniper's sights when you fired, killed before the mod watched them
function P.catch()
	local h = P.sn_c
	if h == nil then
		return
	end
	if S.now - P.sn_ct > 0.8 or not (cfg.sn_on and cfg.sn_nofly) then
		P.sn_c = nil
		return
	end
	if S.tracked[h] ~= nil or not N.exists(h) or not N.is_dead(h) then
		return
	end
	P.snipe_hold(h)
	log_once("sn_catch", "sniper: someone the mod wasn't watching yet was killed: held still too")
end

function P.update()
	local okc, errc = pcall(P.catch)
	if not okc then
		P.sn_c = nil
		log_once("sn_catch_err", "sniper: the kill catch failed: " .. tostring(errc))
	end
	local i = 1
	while i <= #S.pushes do
		local p = S.pushes[i]
		local keep = N.exists(p.handle) and not thrown(p.handle)
		if keep then
			if not p.pushed and not p.sn then
				local rag = N.is_ragdoll(p.handle)
				if rag or S.now >= p.wait_until then
					p.pushed = true
					if rag or N.is_dead(p.handle) then
						N.push(p.handle, p.fx, p.fy, p.fz)
					end
				end
			end
			if cfg.anti_launch or p.sn then
				P.clamp(p)
			end
			if p.spin_until ~= nil and S.now < p.spin_until then
				P.spin(p)
			end
			keep = S.now < p.clamp_until
		end
		if keep then
			i += 1
		else
			if p.sn and cfg.log_hits then
				log(string.format("sniper hit: fastest %.1f m/s (held to %.1f%s)", p.pk or 0, p.max_h,
					if (p.spins or 0) > 0 then string.format("; turn held %d times", p.spins) else ""))
			end
			table.remove(S.pushes, i)
		end
	end
end

-------------------------------------------------------------------------------------------------
-- Tracking
-------------------------------------------------------------------------------------------------
-- Is the ped down (lying)? A ragdoll that is still standing height doesn't count: the bullet's own
-- hit reaction ragdolls standing peds for a moment.
function T.on_ground(t: { [string]: any }): boolean
	local h = t.handle
	local sh = t.stand_h
	if sh ~= nil and sh > 0.4 then
		local ht = N.hag(h)
		if ht ~= nil and ht < sh * 0.5 then
			return true
		end
		return false
	end
	return N.is_ragdoll(h)
end

function T.measure(t: { [string]: any })
	if t.stand_h ~= nil or N.is_ragdoll(t.handle) then
		return
	end
	local ht = N.hag(t.handle)
	if ht ~= nil and ht >= 0.4 and ht <= 1.6 and not t.fall_air then
		t.stand_h = ht
	end
end

-- standing on their feet and in control of their body (hands and head can be moved)
function T.upright(t: { [string]: any }): boolean
	local h = t.handle
	return not N.is_ragdoll(h) and not N.getting_up(h)
end

-- gives a living ped back to the game
function T.release(t: { [string]: any })
	local h = t.handle
	-- the wounded keep their limp
	if t.limp > 0 and cfg.wounded_walk then
		N.injured_walk(h, true, t.limp)
	else
		N.injured_walk(h, false, 0.0)
	end
	call("PED::SET_PED_MOVE_RATE_OVERRIDE", "h,f32->", h, 1.0)
	call("PED::SET_PED_MAX_MOVE_BLEND_RATIO", "h,f32->", h, 3.0)
	call("PED::SET_BLOCKING_OF_NON_TEMPORARY_EVENTS", "h,b->", h, false)
	call("PED::SET_PED_KEEP_TASK", "h,b->", h, false)
	W.let_up(t)
	if t.silenced then
		W.unsilence(t)
	end
	if t.drunk then
		t.drunk = false
		N.drunk(h, false, 0)
	end
	if t.dmg_mod then
		t.dmg_mod = false
		call("PED::_SET_TOTAL_PED_DAMAGE_MODIFIER", "h,f32->", h, 1.0)
	end
end

function T.forget(t: { [string]: any }, restore: boolean)
	local h = t.handle
	if t.rag_lock then
		F.unlock(t)
	end
	if restore and N.exists(h) and not N.is_dead(h) then
		if t.buffer > 0 or t.extra > 0 then
			-- health back to normal so nothing stays tougher than it should
			local hp = N.health(h) or 0
			N.set_max_health(h, t.base_max)
			N.set_health(h, math.max(1, math.min(t.base_max, hp - t.buffer)))
		end
		if t.hmult then
			call("PED::_SET_PED_HEADSHOT_DAMAGE_MULTIPLIER", "h,f32->", h, 1.0)
		end
		if t.gmod then
			Wp.set_mod(h, 1.0)
		end
		if t.unprot and (t.orig_no_dmg or (t.orig_proofs or 0) ~= 0) then
			Rl.restore(t)
		end
		T.release(t)
		if t.wounds > 0 and cfg.wounded_walk then
			N.injured_walk(h, true, 0.6) -- still hurt, still limping
		end
	end
	if S.tracked[h] ~= nil then
		S.tracked[h] = nil
		S.count -= 1
	end
end

-- Raises max health and health by `b`; true when the game kept it.
function T.try_buffer(h: string, mx: number, hp: number, b: number): boolean
	N.set_max_health(h, mx + b)
	N.set_health(h, hp + b)
	local check = N.health(h)
	return check ~= nil and check >= hp + b - 1
end

-- Puts the hidden health on (or more of it, on a retry). Some people refuse it at first.
function T.apply_buffer(t: { [string]: any })
	local h = t.handle
	local want = t.buf_want
	local hp = (N.health(h) or t.last_hp) - t.buffer
	local mx = t.base_max + t.extra
	if hp <= 0 then
		return
	end
	t.buf_tries += 1
	local got = -1
	for _, b in { want, 100000, 30000, 1000 } do
		if b <= want and b > t.buffer and T.try_buffer(h, mx, hp, b) then
			got = b
			break
		end
	end
	if got < 0 then
		-- nothing taken: put it back as it was
		N.set_max_health(h, mx + t.buffer)
		N.set_health(h, hp + t.buffer)
	else
		t.buffer = got
	end
	t.last_hp = N.health(h) or (hp + t.buffer)
	if t.buffer >= want then
		S.buffer_note = string.format("%d", want)
		return
	end
	S.buffer_note = string.format("%d of %d (try %d)", t.buffer, want, t.buf_tries)
	if t.buf_tries < 3 then
		t.buf_retry_t = S.now + 1.5
	elseif t.buffer <= 0 and not t.dmg_mod then
		-- the last resort: they take less damage (experimental)
		t.dmg_mod = call("PED::_SET_TOTAL_PED_DAMAGE_MODIFIER", "h,f32->", h, 0.5)
		S.buffer_note = "refused: damage x0.5"
	end
	if cfg.log_hits then
		log("hidden health: " .. S.buffer_note .. string.format(" (health %d, max %d)", hp, mx))
	end
end

function T.track(h: string)
	local existing = S.tracked[h]
	if existing ~= nil then
		existing.seen_t = S.now
		return
	end
	if S.count >= K.MAX_TRACKED or h == S.player or S.corpse_set[h] then
		return
	end
	local rej = S.reject[h]
	if rej ~= nil and S.now < rej then
		return
	end
	local ok_h, human = call("PED::IS_PED_HUMAN", "h->b", h)
	if not ok_h or human ~= true then
		S.reject[h] = S.now + 30
		return
	end
	local ok_p, is_player = call("PED::IS_PED_A_PLAYER", "h->b", h)
	if ok_p and is_player == true then
		S.reject[h] = S.now + 60
		return
	end
	if N.is_dead(h) then
		if T.revive(h, nil) then
			return
		end
		B.add_body(h) -- a body: shots into it can still bleed
		S.reject[h] = S.now + 20
		return
	end
	local ok_v, in_veh = call("PED::IS_PED_IN_ANY_VEHICLE", "h,b,b,b->b", h, false, false, false)
	if ok_v and in_veh == true then
		S.reject[h] = S.now + 3
		return
	end
	local hp = N.health(h)
	local mx = N.max_health(h)
	if hp == nil or mx == nil or hp <= 0 or mx <= 0 then
		S.reject[h] = S.now + 5
		return
	end

	-- some people are tougher than others
	local extra = 0
	if cfg.tough_on and chance(cfg.tough_chance) then
		extra = math.max(0, math.floor(hp * (rand_range(cfg.tough_min, cfg.tough_max) - 1)))
		if extra > 0 and T.try_buffer(h, mx, hp, extra) then
			S.stats.tough += 1
		else
			extra = 0
			N.set_max_health(h, mx)
			N.set_health(h, hp)
		end
	end
	-- fresh damage records, so the first hit we read is really new
	call("ENTITY::CLEAR_ENTITY_LAST_DAMAGE_ENTITY", "h->", h)
	-- the game's headshot damage is about 500 times a body shot's: cut down, a burst of headshots
	-- doesn't go through the hidden health (experimental: the native's name is a guess)
	local hmult = cfg.head_mult_on and cfg.head_survive and call("PED::_SET_PED_HEADSHOT_DAMAGE_MULTIPLIER",
		"h,f32->", h, math.clamp(cfg.head_mult, 0.01, 1.0))
	local gmod = Wp.guard(h)
	local ftype = F.pick_type()
	local ty = F.TYPES[ftype] or F.TYPES.normal

	local t: { [string]: any } = {
		handle = h,
		state = "watch", -- "watch" | "stun" | "dying" | "head" | "downed" | "ko" | "daze" | "car"
		last_hp = hp + extra,
		buffer = 0, -- hidden health we added
		buf_want = math.max(0, math.floor(cfg.death_buffer)),
		buf_tries = 0,
		buf_retry_t = -1,
		dmg_mod = false,
		base_max = mx, -- the ped's own max health
		extra = extra, -- toughness health we added
		brave = rand(), -- 0: a coward, 1: fearless
		stand_h = nil,
		seen_t = S.now,
		last_upd = S.now,
		dtw = 0,
		next_far = S.now + 2,
		next_dead_check = 0,
		slot = rand_int(0, 1), -- quiet people are checked every other world update
		dir_x = 0, -- direction it was hit (away from the player)
		dir_y = 1,
		style = "",
		phase = "",
		phase_t = 0,
		phase_end = 0,
		dying_end = 0,
		next_lurch = 0,
		need_task = false,
		ground_since = -1,
		switch_at = -1,
		wound_tag = nil,
		wound_arm = K.IK_RIGHT,
		brace_car = false, -- rocked: holding on to a car (else a wall)
		sn_cap = 0, -- until then a sniper hit's speed cap holds (No flying)
		st_x = 0, -- a wall slump: the spot on the wall and the way out from it
		st_y = 0,
		st_nx = 0,
		st_ny = 1,
		sl_n = 0, -- shots taken sitting against it
		sl_s = 1, -- how long the slide down takes
		car_x = 0,
		car_y = 0,
		car_z = 0,
		car_arm = K.IK_RIGHT,
		mult = 1,
		kind = "",
		fatal = true,
		end_t = 0,
		next_sound = 0,
		next_voice = 0,
		next_writhe = 0,
		next_check = 0,
		next_fall = 0,
		next_reach = 0,
		grace_until = 0,
		rag_until = 0,
		bix = {}, -- bone indexes
		-- fights
		ko_frac = 0, -- knockout: 1 = out cold
		need_fist = math.max(1, math.floor(rand_int(cfg.ko_fist_min, cfg.ko_fist_max) * ty.ko + 0.5)),
		need_bat = math.max(1, math.floor(rand_int(cfg.ko_bat_min, cfg.ko_bat_max) * ty.ko + 0.5)),
		body_hits = 0,
		need_body = rand_int(cfg.body_hits_min, cfg.body_hits_max),
		gut_hurt = false,
		punches = 0,
		daze_rolled = false,
		fought_back = false,
		silenced = false,
		drunk = false,
		rag_lock = false,
		lock_until = 0,
		face = 0,
		face_shown = 0,
		-- knockouts, posturing and seizures
		ko_cause = "",
		ko_dies = false,
		ko_posture = false,
		ko_seize = false,
		fx = "", -- "posture" | "seize" | "reach" | ""
		fx_end = 0,
		fx_next = 0,
		fx_gain = 0,
		fx_last_z = 0,
		fx_check = 0,
		fx_arm = 0,
		fx_arms = {} :: { any }, -- posturing and seizures: each arm's lengths and how it lay
		fx_rise = 0, -- posturing: seconds the arms take to come up
		fx_face = 1, -- 1 lying on the back, -1 face down
		fx_face_t = 0,
		-- blood
		spots = {}, -- hits on each body zone
		bleed_fast = 0, -- arteries: don't clot
		bleed_slow = 0,
		bleed_acc = 0,
		heart_t = -1,
		next_drip = 0,
		drips = 0,
		pools = 0,
		heavy = false,
		hands_bloody = false,
		free_until = 0,
		car_kmh = 0,
		car_t0 = 0,
		car_lethal = false,
		after = "", -- what a dazed person does after
		-- v6: wounds, panic and shock, fights
		hmult = hmult == true, -- the headshot damage cut is on
		wounds = 0, -- bullet and knife wounds (each one makes it worse)
		limp = 0, -- how badly they limp, kept after every release
		slow_w = 1.0, -- move speed the wounds leave
		live = false, -- will live: bleeding can't kill them any more
		next_groan = 0,
		reacted = -99, -- world time of the last panic or shock
		flee_check = -1,
		ftype = ftype, -- "brawler" | "boxer" | "coward" | "drunk" | "hothead" | "normal"
		stam = 1.0, -- stamina in a fight (0: spent)
		gassed = false,
		last_punch = -99, -- world time of the last punch taken
		ko_pending = false, -- rocked: out on their feet, down in a moment
		hard_fall = false,
		brace = "", -- rocked: "go" to a car or a wall, "lean" on it
		gave_up = false,
		round2_t = -1, -- back for round two at this time
		escalated = false,
		disarmed = false,
		after_done = false,
		floor_until = 0, -- knocked down in a fight until then
		slips = 0,
		snap_until = 0,
		face_hits = 0,
		drip_n = 0,
		next_fdrip = 0,
		-- v7
		by_player = false, -- you hurt them: their death counts as your kill
		head_kill = false, -- the deadly wound was in the head
		reflex_t = -99, -- world time of the last head reflex
		gmod = gmod, -- the experimental per-gun damage test is on them
		trail_n = 0, -- blood drops left while moving
		next_trail = 0,
		crawl = false, -- crawling away (experimental)
		crawl_next = 0,
		crawl_n = 0,
		crawl_moved = 0,
		crawl_x = 0,
		crawl_y = 0,
		crawl_hand = 0,
		crawl_yaw = 99, -- which way they lay at the last pull (99: not looked at)
		crawl_spun = false, -- turned round instead of moving: the pull doesn't learn up
		buckles = 0, -- times the knees buckled
		fx_start = 0,
		fx_flip = 1,
		fx_bad = 0, -- checks where the pushes didn't move a hand (this person only)
		fx_mode = "", -- "" pushes on bones, "shake" the whole body trembles instead
		fx_sound = 0,
		fx_unsilenced = false, -- out cold but seizing: their voice is on for the grunts
		fx_ok = false, -- the pushes moved their hands: the strength may be passed on
		fx_yaw = 99, -- which way the shoulders lie (99: not looked at yet)
		fx_yaw_t = 0,
		fx_turn = 0, -- how fast the body turns (rad/s, smoothed)
		fx_hold = 0, -- no pushes until then (the body was turning)
		fx_eased = 0,
		gaze = "wound", -- frozen in shock: "wound" or "you"
		gaze_t = 0,
		side_x = 0, -- buckled knees: the way they stagger
		side_y = 0,
		-- v7.3: falls
		fall_next = 0, -- next look at how fast they move down
		fall_air = false, -- falling right now
		fall_t0 = 0, -- world time the fall began
		fall_top = 0, -- where it began (body height)
		fall_v = 0, -- fastest downward speed in it (m/s)
		fall_quiet = 0, -- until then a health drop is the landing's, not a hit
		fall_h = 0, -- the last fall that hurt: how high (m)
		fall_relapse = false, -- out cold: will wake up screaming
		fall_doom = false, -- the next time out cold is for good
		fall_stay = false, -- broken bones: lies there while you are near
		broken = "", -- "leg" | "arm": broken in a fall
		leg_next = 0, -- a broken leg gives way next at
		prot_t = 0, -- Kill anyone: the next protection check
		unprot = false, -- Kill anyone: the game's protection came off
		prot_ally = false, -- Kill anyone: at your side, left protected
	}
	T.measure(t)
	S.tracked[h] = t
	S.count += 1
	if cfg.kill_anyone then
		local okr, errr = pcall(Rl.unprotect, t, t.last_hp, true)
		if not okr then
			log_once("unprotect", "kill anyone failed: " .. tostring(errr))
		end
	end
	if t.buf_want > 0 then
		T.apply_buffer(t)
	end
end

-- direction from the player to the ped (the way the bullet travelled)
function T.shot_dir(t: { [string]: any })
	if S.player == nil then
		return
	end
	local ok2, ex, ey = N.coords(t.handle)
	if ok2 then
		t.dir_x, t.dir_y = normalize(ex - S.px, ey - S.py)
	end
end

-- the hit travelled the way the ped faces: it went in through the back
function T.from_behind(t: { [string]: any }): boolean
	local fx, fy = N.forward(t.handle)
	return (t.dir_x * fx + t.dir_y * fy) > 0.3
end

-- real health left (health minus the hidden part)
function T.real(t: { [string]: any }): number
	return t.last_hp - t.buffer
end

function T.real_max(t: { [string]: any }): number
	return t.base_max + t.extra
end

-- Does the headshot damage cut work? Logged once: a headshot still this big means no.
function T.check_mult(raw: number)
	if raw >= K.HEADSHOT_RAW then
		log_once("hmult_no", string.format("headshot damage cut: no effect here (headshot damage %d)", raw))
	elseif raw >= 500 then
		log_once("hmult_yes", string.format("headshot damage cut: works (headshot damage %d)", raw))
	end
end

-- Revive catch (experimental): someone the game killed outright with your shot a moment ago (a
-- burst through the hidden health, or someone not watched yet) lives on after all, the way the head
-- and body rules say: instant deaths stay dead. Never for mission people. Off by itself when the
-- game doesn't bring people back.
T.revive_works = nil :: boolean?
T.revive_fails = 0
function T.revive(h: string, t: { [string]: any }?): boolean
	if not cfg.revive_on or T.revive_works == false or S.player == nil or S.now - S.shot_t > 1.5
		or S.count >= K.MAX_TRACKED - 1 then
		return false
	end
	local last = S.revived[h]
	if last ~= nil and S.now - last < 60 then
		return false
	end
	local okm, mission = call("ENTITY::IS_ENTITY_A_MISSION_ENTITY", "h->b", h)
	local oks, src = call("PED::GET_PED_SOURCE_OF_DEATH", "h->h", h)
	if not okm or mission == true or not oks or src ~= S.player or N.dist(h) > 120 then
		return false
	end
	-- only someone who died just now: watched alive until this moment, or the game's clock says so
	local fresh = t ~= nil
	local okt, tod = call("PED::GET_PED_TIME_OF_DEATH", "h->i32", h)
	if okt and type(tod) == "number" and tod > 0 and S.gt_last ~= nil then
		local ago = S.gt_last - tod
		if ago >= -500 and ago < 600000 then
			if ago > 2500 then
				return false -- died a while ago
			end
			fresh = true
		end
	end
	if not fresh then
		log_once("tod", "revive catch: the game's time of death can't be read; only people already watched are caught")
		return false
	end
	local okh, by_head = call("PED::_PED_WAS_KILLED_BY_HEADSHOT", "h->b", h)
	local head = okh and by_head == true
	local wm = Wp.mult(S.gun)
	local sn = cfg.sn_on and S.gun == 5 -- a sniper: Headshot kills decides (the heavy .50 always kills)
	if head and sn then
		if S.weapon == W.SN_HEAVY or chance(cfg.sn_kill) then
			return false
		end
	elseif head then
		if not cfg.head_survive or chance(cfg.head_instant * wm.head) then
			return false
		end
	elseif not chance(cfg.survive_chance / math.max(0.5, wm.body)) then
		return false
	end
	S.revived[h] = S.now
	local base = if t ~= nil and (t.base_max or 0) > 0 then t.base_max else (N.max_health(h) or 200)
	if t == nil and base > 1000 then
		base = 200
	end
	call("PED::RESURRECT_PED", "h->", h)
	call("PED::REVIVE_INJURED_PED", "h->", h)
	N.set_max_health(h, math.max(base, 100))
	N.set_health(h, math.clamp(base, 100, 400))
	if N.is_dead(h) or (N.health(h) or 0) <= 0 then
		T.revive_fails += 1
		if T.revive_fails >= 3 and T.revive_works == nil then
			T.revive_works = false
			log("revive catch: the game doesn't bring people back here; switched off until the next start")
		end
		return false
	end
	if T.revive_works == nil then
		T.revive_works = true
		log("revive catch: works (people the game killed outright can live on)")
	end
	-- watched again from the start, alive, lying where they fell
	if t ~= nil and t.gmod then
		Wp.set_mod(h, 1.0)
	end
	if t ~= nil and S.tracked[h] == t then
		T.forget(t, false)
	end
	S.reject[h] = nil
	S.corpse_set[h] = nil
	T.track(h)
	local nt = S.tracked[h]
	if nt == nil then
		W.hold_down({ handle = h, rag_until = 0 }, 4000)
		return true
	end
	T.shot_dir(nt)
	nt.heavy = true
	nt.by_player = true
	S.stats.revived += 1
	if head and sn then
		W.start_ko(nt, "head", "sniper headshot: out cold", chance(0.6)) -- the rare one that lives
	elseif head then
		-- the headshot survivor's own way: most get back up (dazed, stumbling), some seize or lie there
		W.head_survivor(nt, K.HEAD_BONE, true)
	elseif not sn and chance(0.55) then
		W.start_rise(nt, "dying", nil) -- back on their feet, dying
	else
		W.start_downed(nt, "crit", nil, true)
	end
	S.last_event = "revived: " .. S.last_event
	if cfg.log_hits then
		log("revive catch: " .. S.last_event)
	end
	return true
end

-- Where the hit landed: "head", "neck", "chest", "belly", "arm", "leg" or "body", and how that was
-- decided. Known bones first; any other bone by where it sits on an upright body.
function T.classify(t: { [string]: any }, bone: number?, upright: boolean): (string, string)
	if bone == nil or bone == 0 then
		return "body", "no bone"
	end
	local z = BONE_ZONE[bone]
	if z ~= nil then
		return z, "bone"
	end
	if not upright then
		return "body", "unknown bone, lying"
	end
	local h = t.handle
	local okb, bx, by, bz = N.bone_pos(h, bone)
	local okp, px, py, pz = N.coords(h)
	local hag = N.hag(h)
	if not okb or not okp or hag == nil or math.abs(bx - px) > 1.2 or math.abs(by - py) > 1.2 then
		return "body", "unknown bone"
	end
	local sh = t.stand_h
	local scale = if sh ~= nil and sh > 0.4 then math.clamp(sh, 0.8, 1.25) else 1.0
	local rel = (bz - (pz - hag)) / scale
	local fx, fy = N.forward(h)
	local side = math.abs((bx - px) * fy - (by - py) * fx)
	local how = string.format("height %.2f, side %.2f", rel, side)
	if rel >= 1.5 then
		return "head", how
	elseif rel >= 1.38 and side < 0.12 then
		return "neck", how
	elseif rel < 0.88 then
		return "leg", how
	elseif side > 0.22 and rel > 0.95 then
		return "arm", how
	elseif rel >= 1.15 then
		return "chest", how
	end
	return "belly", how
end

-------------------------------------------------------------------------------------------------
-- Reading a hit: where, what with, by whom
-------------------------------------------------------------------------------------------------
function H.read(t: { [string]: any }, raw: number): { [string]: any }
	local h = t.handle
	local hit: { [string]: any } = {
		raw = raw, dmg = raw, cls = "other", zone = "body", how = "", bone = nil, melee = false, down = false,
		behind = false, heart = false, artery = false, by_player = false, takedown = false, spine = false,
		gun = nil :: number?, wm = Wp.ONE,
	}
	local okv, by_veh = call("ENTITY::HAS_ENTITY_BEEN_DAMAGED_BY_ANY_VEHICLE", "h->b", h)
	local okp, by_pl = call("ENTITY::HAS_ENTITY_BEEN_DAMAGED_BY_ENTITY", "h,h,b,b->b", h, S.player or ZERO_HANDLE,
		true, true)
	call("ENTITY::CLEAR_ENTITY_LAST_DAMAGE_ENTITY", "h->", h)
	local dist = N.dist(h)
	-- the damage record can miss a hit on someone lying down: you firing or fighting right then counts
	hit.by_player = (not okp) or by_pl == true or (S.now - S.shot_t < 0.6 and (dist < 150 or S.gun == 5))
		or (S.now - S.melee_t < 1.0 and dist <= 3.2)
	T.shot_dir(t)
	hit.down = T.on_ground(t)
	hit.bone = N.last_bone(h)
	hit.zone, hit.how = T.classify(t, hit.bone, not hit.down)
	hit.behind = T.from_behind(t)
	hit.spine = hit.bone ~= nil and K.SPINE[hit.bone] == true
	if okv and by_veh == true and (N.speed(h) > 1.5 or (S.in_vehicle and dist < 12)) then
		hit.cls = "car"
	elseif hit.by_player and S.weapon_cls ~= "gun" and not S.in_vehicle and dist <= 3.2 then
		hit.cls = S.weapon_cls -- the player's fists, bat or knife
		if hit.bone == nil or hit.bone == 0 then
			-- the game gave no bone: most swings go for the head
			hit.zone = if rand() < (if hit.cls == "fist" then 0.55 else 0.5) then "head" else "body"
			hit.how = "melee, no bone"
		end
	elseif hit.by_player and dist <= 2.2 and S.now - S.shot_t > 0.6 and raw < 300 and not S.in_vehicle then
		hit.cls = "blunt" -- a pistol whip, not a shot
		hit.how ..= ", pistol whip"
	elseif hit.by_player then
		hit.cls = "gun"
		hit.gun = S.gun
		if raw >= K.HEADSHOT_RAW and (hit.bone == nil or hit.bone == 0) then
			hit.zone, hit.how = "head", "headshot damage"
		end
	end
	if hit.cls == "car" and S.in_vehicle and dist < 15 then
		hit.by_player = true -- your car
	end
	hit.melee = hit.cls == "fist" or hit.cls == "blunt" or hit.cls == "blade"
	hit.takedown = hit.melee and raw >= K.TAKEDOWN
	hit.wm = Wp.mult(hit.gun)
	hit.sn = cfg.sn_on and hit.gun == 5 -- a sniper (Guns > Sniper)
	return hit
end

-- Our own damage scale: punches, bats, knives, and gunshots to the body, arms and legs. The game's
-- damage is given back in part. Returns the health after the change.
function H.scale(t: { [string]: any }, hit: { [string]: any }, hp: number): number
	if hit.takedown then
		return hp
	end
	local mult = 1.0
	local cls = hit.cls
	local zone = hit.zone
	local head = zone == "head" or zone == "neck"
	if hit.melee then
		if not cfg.fight_on then
			return hp
		end
		if cls == "fist" then
			mult = cfg.fist_damage * (if head then cfg.fist_head else cfg.fist_body)
			if S.weapon == K.KNUCKLES then
				mult *= 1.6
			end
		elseif cls == "blunt" then
			mult = cfg.blunt_damage
		else
			mult = cfg.blade_damage
		end
	elseif cls == "gun" or cls == "other" then
		if zone == "head" then
			return hp -- headshots: the head model decides
		end
		Wp.sample(t, hit)
		local body = (hit.wm or Wp.ONE).body
		if zone == "arm" or zone == "leg" then
			mult = cfg.limb_damage * body
		else
			mult = cfg.gun_damage * body
		end
	else
		return hp
	end
	mult = math.clamp(mult, 0.02, 3.0)
	if math.abs(mult - 1) < 0.01 then
		return hp
	end
	local want = math.floor(hit.raw * mult + 0.5)
	local new_hp = math.max(1, hp + (hit.raw - want))
	N.set_health(t.handle, new_hp)
	hit.dmg = want
	return new_hp
end


-------------------------------------------------------------------------------------------------
-- Guns: the gun type of the weapon in your hand, the Guns tab's values for a hit, and the game's
-- own damage settings (experimental, tested on the first shots and logged)
-------------------------------------------------------------------------------------------------
Wp.ONE = { head = 1.0, body = 1.0, down = 1.0, bleed = 1.0 }

-- 1 pistol, 2 SMG, 3 rifle, 4 shotgun, 5 sniper, 6 other (GUN_KEYS)
function Wp.type_of(w: number): number
	local gt = WEAPON_TYPE[w]
	if gt ~= nil then
		return gt
	end
	local ok, g = call("WEAPON::GET_WEAPONTYPE_GROUP", "u32->u32", w)
	gt = (if ok and type(g) == "number" then GUN_GROUP[g] else nil) or 6
	WEAPON_TYPE[w] = gt
	log(string.format("gun 0x%08X: weapon group 0x%08X, counted as %s", w, if ok and type(g) == "number" then g else 0,
		GUN_NAMES[gt]))
	return gt
end

-- head: how deadly a headshot is, body: damage, down: knockdown, bleed: bleeding (1 = normal)
function Wp.mult(gt: number?): { [string]: number }
	if gt == nil or not cfg.guns_on then
		return Wp.ONE
	end
	local k = GUN_KEYS[gt] or "ot"
	return { head = cfg[k .. "_head"], body = cfg[k .. "_body"], down = cfg[k .. "_down"], bleed = cfg[k .. "_bleed"] }
end

function Wp.set_mod(h: string, v: number)
	for g, _ in GUN_GROUP do
		call("PED::_SET_DAMAGE_MODIFIER_FOR_WEAPON_GROUP", "h,u32,f32->", h, g, v)
	end
end

-- Game protection (experimental), for each person watched: they stop dying from being "injured"
-- (the game's own setting), and until a test is done half of them get the game's per-gun damage
-- setting at 50%: body shots on both halves show whether it works (vise.log says). Returns true
-- for someone in the test.
Wp.tests = {} :: { [number]: { on: { number }, off: { number } } }
Wp.done = false
Wp.note = "testing"
Wp.parts_logged = false
function Wp.guard(h: string): boolean
	if not cfg.guard_on then
		return false
	end
	if call("PED::SET_PED_DIES_WHEN_INJURED", "h,b->", h, false) then
		log_once("guard_inj", "game protection: watched people don't die from being 'injured' (the game's own setting)")
	end
	if not Wp.parts_logged then
		-- which body parts can take armour (learning for later versions)
		Wp.parts_logged = true
		local parts = {}
		for i = 0, 7 do
			local ok, a = call("PED::_GET_PED_MAX_ARMOUR_ON_BODY_PART", "h,i32->f32", h, i)
			table.insert(parts, string.format("%d=%s", i, if ok and type(a) == "number" then string.format("%.0f", a) else "?"))
		end
		log("game protection: armour by body part " .. table.concat(parts, " "))
	end
	if Wp.done or rand() < 0.5 then
		return false
	end
	call("PED::_SET_ALLOW_PED_DAMAGE_MODIFIER_OVERRIDE", "h,b->", h, true)
	Wp.set_mod(h, 0.5)
	return true
end

function Wp.median(list: { number }): number
	local c = table.clone(list)
	table.sort(c)
	return c[math.floor((#c + 1) / 2)]
end

-- a body shot from your gun: one sample for the test (people with and without the 50% setting)
function Wp.sample(t: { [string]: any }, hit: { [string]: any })
	if Wp.done or not cfg.guard_on or hit.cls ~= "gun" or not hit.by_player or hit.raw <= 0
		or (hit.zone ~= "chest" and hit.zone ~= "belly" and hit.zone ~= "body") then
		return
	end
	local e = Wp.tests[S.weapon]
	if e == nil then
		e = { on = {}, off = {} }
		Wp.tests[S.weapon] = e
	end
	table.insert(if t.gmod then e.on else e.off, hit.raw)
	if #e.on < 3 or #e.off < 3 then
		return
	end
	local ratio = Wp.median(e.on) / math.max(1, Wp.median(e.off))
	local verdict = if ratio < 0.75 then "works" elseif ratio > 0.9 then "has no effect here" else nil
	if verdict == nil and #e.on + #e.off < 16 then
		return
	end
	Wp.done = true
	Wp.note = if verdict == "works" then "works" elseif verdict ~= nil then "no effect" else "unclear"
	log(string.format("game protection: the game's per-gun damage setting %s (test body shots did %.0f%% of the damage)",
		verdict or "is unclear", ratio * 100))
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
	Fx.stop(t)
	N.ragdoll(h, K.RELAX, 4000, 8000)
	call("PED::_BLOCK_PED_GETUP_FOR_TIME", "h,i32->", h, 15000)
	N.injured_walk(h, false, 0.0)
	call("PED::SET_PED_MOVE_RATE_OVERRIDE", "h,f32->", h, 1.0)
	if t.drunk then
		t.drunk = false
		N.drunk(h, false, 0)
	end
	N.set_max_health(h, t.base_max)
	N.set_health(h, 0)
	call("PED::SET_CORPSE_RAGDOLL_FRICTION", "h,f32->", h, cfg.corpse_grip)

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
	local ok = call("PED::SET_IK_TARGET", "h,i32,h,i32,v3,i32,i32,i32->", h, part, ZERO_HANDLE, -1, x, y, z, 0, 250,
		250)
	if not ok then
		log_once("ik", "IK call failed; hands and heads stay where the animation puts them")
	end
end

function W.wound_point(t: { [string]: any }): (boolean, number, number, number)
	if t.wound_tag ~= nil then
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
	if t.wound_tag == nil then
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
	if math.abs(lat) > 0.3 then
		-- far to one side (an arm or the flank): the other hand reaches across
		t.wound_arm = if lat > 0 then K.IK_LEFT else K.IK_RIGHT
	else
		t.wound_arm = if lat >= 0 then K.IK_RIGHT else K.IK_LEFT
	end
end

-- the bloody hand held up in front of the face
function W.face_point(t: { [string]: any }): (boolean, number, number, number)
	local side = if t.wound_arm == K.IK_RIGHT then 0.12 else -0.12
	return N.offset(t.handle, side, 0.38, 0.5)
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
	if t.state == "head" or t.state == "daze" then
		-- a hand pressed on the side of the head, a little behind the ear (v6 aimed in front of the
		-- face, and the arm floated in the air)
		local ok, x, y, z = W.head_point(t)
		if ok then
			local fx, fy = N.forward(h)
			local side = if t.wound_arm == K.IK_RIGHT then 0.11 else -0.11
			W.ik(h, t.wound_arm, x + fy * side - fx * 0.03, y - fx * side - fy * 0.03, z + 0.02)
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
	call("PED::SET_PED_MAX_MOVE_BLEND_RATIO", "h,f32->", h, 1.0)
	call("PED::SET_PED_MOVE_RATE_OVERRIDE", "h,f32->", h, math.clamp(cfg.stagger_speed * t.mult, 0.2, 1.2))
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

function W.lurch(t: { [string]: any }, force: number, pulse_ms: number)
	local h = t.handle
	local dx, dy = rotate(t.dir_x, t.dir_y, rand_range(-0.9, 0.9))
	if not N.is_ragdoll(h) then
		N.ragdoll(h, K.SCRIPT, pulse_ms, pulse_ms, K.NM_DEFAULT)
	end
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
	N.set_health(t.handle, t.buffer + real)
	t.last_hp = N.health(t.handle) or (t.buffer + real)
end

function W.take_control(h: string)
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
	call("AUDIO::DISABLE_PED_PAIN_AUDIO", "h,b->", h, true)
	call("AUDIO::STOP_CURRENT_PLAYING_SPEECH", "h,i32->", h, 0)
	call("AUDIO::_SET_SPEECH_DISABLED_FOR_PED", "h,b->", h, true)
end

function W.unsilence(t: { [string]: any })
	local h = t.handle
	t.silenced = false
	call("AUDIO::DISABLE_PED_PAIN_AUDIO", "h,b->", h, false)
	call("AUDIO::_SET_SPEECH_DISABLED_FOR_PED", "h,b->", h, false)
end

-- Keeps a ped on the ground with one long limp ragdoll, renewed before it runs out, so they never
-- start to get up (v4 let them get up and knocked them down again: the get-up-and-fall loop).
function W.hold_down(t: { [string]: any }, ms: number)
	local h = t.handle
	N.ragdoll(h, K.RELAX, ms, ms)
	call("PED::_BLOCK_PED_GETUP_FOR_TIME", "h,i32->", h, math.floor(ms + 2500))
end

function W.keep_down(t: { [string]: any })
	if N.getting_up(t.handle) or S.now >= t.rag_until - 0.3 then
		W.hold_down(t, K.HOLD_MS)
	end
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

-- A wounded ped gets back on its feet and walks off hurt. It stays watched, its hidden health kept:
-- hit again, it reacts again (and it can still bleed out).
function W.recover(t: { [string]: any }, why: string)
	local h = t.handle
	Fx.stop(t)
	W.set_real(t, 0.35)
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
	if S.player ~= nil and N.dist(h) < 12 then
		if chance(cfg.beg_chance * (1.3 - t.brave)) then
			N.hands_up(h, S.player, 6000)
			N.voice(t, "plead", 0.5)
			why ..= ", begging"
		elseif chance(cfg.fight_back * t.brave) and not t.fought_back then
			t.fought_back = true
			N.fight(h, S.player)
			why ..= ", fights back"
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
		t.fatal = chance(cfg.head_fatal_chance)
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
	call("PED::SET_PED_MAX_MOVE_BLEND_RATIO", "h,f32->", h, 0.0)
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

-- A headshot they live through (for now): stand dazed, drop and seize, stumble off brain-damaged, or
-- lie there crying.
function W.head_survivor(t: { [string]: any }, bone: number?, revived: boolean?)
	local kind = pick({
		{ "stand", cfg.w_hs_stand }, { "seize", cfg.w_hs_seize }, { "stumble", cfg.w_hs_stumble },
		{ "down", cfg.w_hs_down },
	}, "stand")
	t.wound_tag = bone or K.HEAD_BONE
	t.head_kill = true -- if this kills them later, it was the headshot
	if cfg.bleed_on and t.bleed_slow < K.BLEED_RATE.head then
		t.bleed_slow = K.BLEED_RATE.head -- the wound itself added it already (not twice)
	end
	t.heavy = true
	S.stats.survivors += 1
	if kind == "seize" then
		W.start_ko(t, "head", "shot in the head: seizing", chance(cfg.head_fatal_chance))
	elseif revived and (kind == "stand" or kind == "stumble") then
		W.start_rise(t, kind, t.wound_tag)
	elseif kind == "stumble" then
		W.start_daze(t, "head")
		t.fatal = chance(cfg.head_fatal_chance)
		t.live = not t.fatal
		S.last_event = "shot in the head: stumbling" .. (if t.fatal then "" else " (will live)")
	elseif kind == "down" then
		W.start_downed(t, "crit", t.wound_tag, true, chance(cfg.head_fatal_chance),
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
	local fight = (cause == "fist" or cause == "bat") and chance(cfg.daze_fight * (0.4 + t.brave))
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
	t.phase_end = S.now + rand_range(2.0, 4.0) -- holding the head until then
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
		N.run_away(h, 1.6)
	elseif a == "stand" then
		W.face_player(t, rand_range(3.0, 6.0))
	else
		call("TASK::TASK_WANDER_STANDARD", "h,f32,i32->", h, 10.0, 10)
	end
	call("PED::SET_PED_MOVE_RATE_OVERRIDE", "h,f32->", h, rand_range(0.7, 0.9))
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
	t.buckles += 1
	t.wound_tag = hit.bone or t.wound_tag
	t.phase_end = S.now + rand_range(0.45, 0.7)
	t.end_t = S.now + rand_range(3.5, 6.0)
	t.need_task = true
	t.next_lurch = S.now + rand_range(0.9, 1.4)
	W.take_control(h)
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
	local ok, x, y, z = N.coords(h)
	if ok then
		call("TASK::TASK_GO_TO_COORD_ANY_MEANS", "h,v3,f32,h,b,u32,f32->", h, x + t.side_x * 3, y + t.side_y * 3, z, 1.0,
			ZERO_HANDLE, false, 0, 0.0)
	end
	call("PED::SET_PED_MOVE_RATE_OVERRIDE", "h,f32->", h, rand_range(0.55, 0.75))
end

-- Out cold. cause: "fist", "bat", "head" (a headshot) or "car". Limp, then (maybe) arms up stiff,
-- then (maybe) a seizure, then still; most wake up later. dies: never wakes.
function W.start_ko(t: { [string]: any }, cause: string, why: string, dies: boolean?)
	local h = t.handle
	Fx.stop(t)
	t.state = "ko"
	t.kind = cause
	t.ko_cause = cause
	local strong = cause ~= "fist" and cause ~= "wounds"
	-- a hard fall (knocked out from the front: backwards, the head hits the ground) is worse
	local hard = t.hard_fall
	t.hard_fall = false
	t.wake_daze = hard
	t.ko_dies = dies == true or (cause == "bat" and chance(cfg.bat_ko_fatal))
	t.live = not t.ko_dies
	-- passing out from blood loss: no arms up, no seizure
	local quiet = cause == "wounds"
	t.ko_posture = not quiet and chance(cfg.posture_chance * (if strong then 1.2 else 0.8) * (if hard then 1.5 else 1.0))
	t.ko_seize = not quiet and chance(cfg.seizure_chance * (if strong then 1.15 else 0.7) * (if hard then 1.4 else 1.0))
	t.ko_frac = 0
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
	else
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
			if hard then ", hard fall" else ""))
	end
end

function W.wake(t: { [string]: any })
	local h = t.handle
	Fx.stop(t)
	W.unsilence(t)
	call("PED::_UNBLOCK_PED_GETUP", "h->", h)
	N.voice(t, "moan", 0.5)
	local beaten = t.ko_cause == "fist" or t.ko_cause == "bat"
	if t.ko_cause == "fall" then
		Fl.woke(t)
	elseif t.ko_cause == "wounds" then
		W.recover(t, "came round, badly hurt")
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
	t.next_groan = S.now + rand_range(1.5, 3.5)
end

-- Too weak to go on (wounds, blood loss): down on the ground or passed out. Wound deaths decides
-- who dies of it later; the others stop bleeding and live.
function W.give_out(t: { [string]: any }, why: string)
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
		call("PED::SET_PED_MAX_MOVE_BLEND_RATIO", "h,f32->", h, 0.0)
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
		call("PED::SET_PED_MOVE_RATE_OVERRIDE", "h,f32->", h, 0.8)
	elseif style == "car" then
		t.phase = "approach"
		t.dying_end = S.now + 4.0 + cfg.lean_max_s + 1.0 -- safety net
		F.brace_go(t)
		call("PED::SET_PED_MOVE_RATE_OVERRIDE", "h,f32->", h, math.clamp(cfg.stagger_speed * t.mult * 1.15, 0.2, 1.2))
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

function W.start_lean(t: { [string]: any })
	local h = t.handle
	local okp, px, py, pz = N.coords(h)
	if not okp then
		W.begin_style(t, "stagger")
		return
	end
	local tx, ty = normalize(t.car_x - px, t.car_y - py)
	-- the hand goes about half a metre towards the car, a little above the hip
	t.car_x, t.car_y, t.car_z = px + tx * 0.5, py + ty * 0.5, pz + 0.08
	local fx, fy = N.forward(h)
	local rx, ry = fy, -fx
	t.car_arm = if (tx * rx + ty * ry) >= 0 then K.IK_RIGHT else K.IK_LEFT
	if t.wound_arm == t.car_arm then
		t.wound_arm = if t.car_arm == K.IK_RIGHT then K.IK_LEFT else K.IK_RIGHT
	end
	t.phase = "lean"
	t.phase_t = S.now
	local lean_s = rand_range(cfg.lean_min_s, cfg.lean_max_s) * t.mult
	t.dying_end = S.now + lean_s
	call("PED::SET_PED_MAX_MOVE_BLEND_RATIO", "h,f32->", h, 0.0)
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

function W.flinch(t: { [string]: any }, damage: number)
	local h = t.handle
	if T.on_ground(t) then
		-- lying down: no push at all, and hold the body down
		P.queue(h, 0, 0, 0, 1.0, 0.15, K.LIVE_CLAMP_S)
		return
	end
	P.queue(h, 0, 0, 0, cfg.max_fling, 1.0, K.LIVE_CLAMP_S)
	if not cfg.hit_flinch or rand() > cfg.hit_flinch_chance then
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
	N.ragdoll(h, K.RELAX, ms, ms + 400)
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

-- Which way the chest faces: 1 lying on the back, -1 face down (looked at about once a second).
function Fx.face_up(t: { [string]: any }): number
	if S.now < t.fx_face_t then
		return t.fx_face
	end
	t.fx_face_t = S.now + 1.0
	local h = t.handle
	local okl, lx, ly, lz = N.bone_pos(h, K.L_UPPERARM)
	local okr, rx, ry, rz = N.bone_pos(h, K.R_UPPERARM)
	local okp, px, py, pz = N.bone_pos(h, K.PELVIS)
	local okn, nx, ny, nz = N.bone_pos(h, K.NECK_BONE)
	if okl and okr and okp and okn then
		-- the front of the chest: up the spine, crossed with left shoulder to right shoulder
		local sx, sy, sz = nx - px, ny - py, nz - pz
		local ax, ay, az = rx - lx, ry - ly, rz - lz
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
	local face = Fx.face_up(t)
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
			-- the upper arm and the forearm each swing from how they lay towards it
			local ux, uy, uz = norm3(lerp(st.ux, dx, p), lerp(st.uy, dy, p), lerp(st.uz, dz, p))
			local fx, fy, fz = norm3(lerp(st.fx, dx, p), lerp(st.fy, dy, p), lerp(st.fz, dz, p))
			local tex, tey, tez = sx + ux * st.l1, sy + uy * st.l1, sz + uz * st.l1
			local wob = if st.locked then math.sin(S.now * 23 + side * 2) * 0.012 else 0
			local twx, twy, twz = tex + fx * st.l2, tey + fy * st.l2, tez + fz * st.l2 + wob
			local dt = math.max(0.005, S.now - st.t)
			local k = if st.locked then 1.6 else 1.0
			local lift = if down then 0 else 0.1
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

-- A seizure: stiff straight legs, the arms rising slowly and reaching out while they tremble fast,
-- grunts and gasps; the last third fades out.
function Fx.seize(t: { [string]: any }, cx: number, cy: number, cz: number)
	local h = t.handle
	local dur = math.max(0.5, t.fx_end - t.fx_start)
	local fade = math.clamp((t.fx_end - S.now) / (dur * 0.35), 0.15, 1.0)
	local rise = math.clamp((S.now - t.fx_start) / (dur * 0.5), 0, 1)
	t.fx_flip = -t.fx_flip -- the trembling: every update the other way
	local g = t.fx_gain * cfg.seizure_force * fade
	local tr = g * 0.35 * t.fx_flip
	-- the whole arms rise slowly, reaching up and out, trembling fast
	local z, short = Fx.arms(t, "seize", rise * rise * (3 - 2 * rise), g, math.abs(tr))
	local okp, px, py = N.bone_pos(h, K.PELVIS)
	if okp then
		for _, foot in { K.L_FOOT, K.R_FOOT } do
			local ok, fx, fy = N.bone_pos(h, foot)
			local idx = N.bone_index(t, foot)
			if ok and idx >= 0 then
				local lx, ly = normalize(fx - px, fy - py)
				N.push_bone(h, idx, lx * g * 0.5, ly * g * 0.5, tr * 0.6)
			end
		end
	end
	if z ~= 0 then
		Fx.calibrate(t, z, rise > 0.3 and short > 0.15)
	end
	Fx.grunt(t, fade)
end

-- the fallback for someone whose hands never move: the whole body trembles (seizures only)
function Fx.shake(t: { [string]: any })
	if t.fx ~= "seize" then
		return
	end
	local fade = math.clamp((t.fx_end - S.now) / (math.max(0.5, t.fx_end - t.fx_start) * 0.35), 0.15, 1.0)
	t.fx_flip = -t.fx_flip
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

function Fx.tick(t: { [string]: any })
	if t.fx == "" then
		return
	end
	local h = t.handle
	if S.now >= t.fx_end then
		Fx.stop(t)
		return
	end
	if not N.is_ragdoll(h) then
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
	local okc, cx, cy, cz = N.bone_pos(h, K.CHEST)
	if not okc then
		return
	end
	if kind == "posture" then
		-- the whole arms come up slowly to the sky, then lock stiff, trembling a little
		local r = math.clamp((S.now - t.fx_start) / math.max(0.5, t.fx_rise), 0, 1)
		local z, short = Fx.arms(t, "posture", r * r * (3 - 2 * r), t.fx_gain * cfg.posture_force, 0)
		if z ~= 0 then
			Fx.calibrate(t, z, r > 0.3 and short > 0.15)
		end
	elseif kind == "cover" then
		-- beaten on the ground: both hands up over the face
		local okh, hx, hy, hz = N.bone_pos(h, K.HEAD_BONE)
		if okh then
			local z1 = Fx.lift(t, K.L_HAND, hx, hy, hz + 0.06, 1.0)
			local z2 = Fx.lift(t, K.R_HAND, hx, hy, hz + 0.06, 1.0)
			if z1 ~= 0 and z2 ~= 0 then
				Fx.calibrate(t, (z1 + z2) / 2, math.min(z1, z2) < hz - 0.05)
			elseif z1 ~= 0 then
				Fx.calibrate(t, z1, z1 < hz - 0.05)
			elseif z2 ~= 0 then
				Fx.calibrate(t, z2, z2 < hz - 0.05)
			end
		end
	elseif kind == "reach" then
		-- one hand up and towards you
		local dx, dy = normalize(S.px - cx, S.py - cy)
		local z = Fx.lift(t, t.fx_arm, cx + dx * 0.3, cy + dy * 0.3, cz + 0.38, 1.0)
		if z ~= 0 then
			Fx.calibrate(t, z, z < cz + 0.2)
		end
	elseif kind == "seize" then
		Fx.seize(t, cx, cy, cz)
	elseif kind == "sit" then
		Fx.sit(t, cx, cy, cz)
	end
end

-- Crawling away (experimental): one hand reaches forward along the ground, the chest is dragged
-- after it, away from you; a bleeding person leaves drops behind. The pull learns its strength
-- from how far people really move.
function Fx.crawl(t: { [string]: any })
	local h = t.handle
	local ok, px, py, pz = N.coords(h)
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
	if moved < 0.08 then
		Rx.GAIN = math.min(4.0, Rx.GAIN * 1.4)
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
function B.drop_ok(x: number, y: number, z: number): boolean
	if not cfg.blood_on then
		return false
	end
	local list = S.drops
	while #list > 0 and S.now - list[1][4] > K.DROP_KEEP_S do
		table.remove(list, 1)
	end
	local gap2 = K.DROP_GAP * K.DROP_GAP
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

-- a badly beaten face drips: a small drop under the head now and then, a few per person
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
	if not okh or math.abs(x - fx) > 0.8 or math.abs(y - fy) > 0.8 then
		x, y = fx, fy
	end
	x += rand_range(-0.06, 0.06)
	y += rand_range(-0.06, 0.06)
	if not B.drop_ok(x, y, z) then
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
			-- the face shows it only after a good many punches
			t.face_hits += 1
			if t.face_hits >= cfg.face_from then
				B.face(t, 0.06, cfg.face_max)
			end
		end
		return
	end
	if cls == "car" then
		return -- the car code bloodies them once they land
	end
	if cls == "blunt" and head then
		B.face(t, 0.15, math.max(cfg.face_max, 0.9))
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
	if st == "downed" or st == "ko" then
		if t.heavy and rate >= 0.012 and S.now >= t.next_drip then
			t.next_drip = S.now + rand_range(3.0, 6.0)
			B.pool_for(t, false)
		end
	elseif cfg.bleed_trails and S.now >= t.next_trail then
		t.next_trail = S.now + math.clamp(0.012 / math.max(rate, 0.0005), 0.35, 5.0) * rand_range(0.7, 1.3)
		if N.speed(h) > 0.4 or st == "dying" or st == "buckle" or st == "daze" or st == "rocked" then
			B.trail_drop(t)
		end
	end
	if st == "dying" or st == "downed" or st == "head" or st == "car" then
		if st == "downed" and t.fatal and t.bleed_fast > 0 then
			t.end_t = math.min(t.end_t, S.now + math.clamp(1.2 / rate, 8, 90))
		end
		return
	end
	local upright = st == "watch" or st == "panic" or st == "shock" or st == "rocked"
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
		and not T.on_ground(t) then
		if st ~= "watch" then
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
	if zone == "head" and firing and S.now - c.died_t < 12 then
		Rx.maybe(c, true) -- the nerves still answer: the hands snap to the head
	end
	if c.hits > 10 or not cfg.blood_on or cls == "fist" then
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

function B.update_corpses()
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
	if not cfg.fight_on or not cfg.fight_stand or t.rag_lock then
		return
	end
	t.rag_lock = true
	call("PED::SET_PED_CAN_RAGDOLL", "h,b->", t.handle, false)
end

function F.unlock(t: { [string]: any })
	t.rag_lock = false
	call("PED::SET_PED_CAN_RAGDOLL", "h,b->", t.handle, true)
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
end

-- 35-50 punches to the body hurt them inside: doubled over, coughing, then down for a while.
-- Returns true when that took over.
function F.gut(t: { [string]: any }): boolean
	t.body_hits += 1
	if t.body_hits >= t.need_body and not t.gut_hurt then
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
	if hit.takedown then
		if not bat and cfg.ko_on and cfg.fist_ko then
			W.start_ko(t, "fist", "taken down")
		else
			W.collapse(t, 0.5, "takedown")
		end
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
	F.tire(t, if head then 0.05 else 0.09)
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
		local lucky = head and not bat and chance(cfg.ko_lucky)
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
	if head and cfg.rocked_on and chance(cfg.rocked_chance * ty.rock * (1 + t.ko_frac) * (if t.gassed then 1.4 else 1.0)) then
		F.start_rocked(t, false)
		return true
	end
	-- knocked over for a moment
	if cfg.fight_on and chance(cfg.knockdown_chance * (if bat then 2.0 else 1.0) * (if head then 1.5 else 1.0) * ty.down
		* (if t.gassed then 1.6 else 1.0)) then
		W.fall(t, rand_range(900, 1600), cfg.lurch_force * 0.5)
		t.floor_until = S.now + 4.0
		t.slips = 0
		N.voice(t, "hit", 0.5)
		S.last_event = "knocked down"
		F.escalate(t)
		return true
	end
	if F.maybe_quit(t) or F.escalate(t) then
		return true
	end
	F.respond(t)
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
-- knockout toughness, knockdowns, rocked, stamina use, fights back (first punch), gives up
F.TYPES = {
	normal = { ko = 1.0, down = 1.0, rock = 1.0, stam = 1.0, fight = 0.3, quit = 0.3 },
	brawler = { ko = 1.3, down = 0.7, rock = 0.8, stam = 0.8, fight = 0.9, quit = 0.08 },
	boxer = { ko = 1.25, down = 0.5, rock = 0.6, stam = 0.6, fight = 0.9, quit = 0.05 },
	coward = { ko = 0.8, down = 1.2, rock = 1.3, stam = 1.3, fight = 0.05, quit = 0.9 },
	drunk = { ko = 0.9, down = 2.0, rock = 1.6, stam = 1.4, fight = 0.5, quit = 0.25 },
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
	if chance(if head then 0.15 else 0.1) then
		N.ragdoll(t.handle, K.SCRIPT, 220, 380, K.NM_DEFAULT)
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
	if cause == "fist" and chance(cfg.ko_delay) then
		F.start_rocked(t, true)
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
function F.start_rocked(t: { [string]: any }, pending: boolean)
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
	if not pending and chance(cfg.grab_chance) and F.try_brace(t) then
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
	call("PED::SET_PED_MAX_MOVE_BLEND_RATIO", "h,f32->", h, 1.0)
end

function F.brace_tick(t: { [string]: any })
	local h = t.handle
	if t.brace == "lean" then
		if T.upright(t) then
			W.ik(h, t.car_arm, t.car_x, t.car_y, t.car_z)
		end
		return
	end
	local okp, px, py, pz = N.coords(h)
	if not okp then
		return
	end
	local tx, ty, reach = t.car_x, t.car_y, 0.85
	local el = S.now - t.phase_t
	if math.sqrt((tx - px) ^ 2 + (ty - py) ^ 2) < reach or el > 3.5 or (el > 1.0 and N.speed(h) < 0.2) then
		-- hold on: a hand on it
		local dx, dy = normalize(tx - px, ty - py)
		t.car_z = pz + (if t.brace_car then 0.08 else 0.25)
		local fx, fy = N.forward(h)
		t.car_arm = if (dx * fy - dy * fx) >= 0 then K.IK_RIGHT else K.IK_LEFT
		t.brace = "lean"
		t.end_t = S.now + rand_range(1.5, 3.5)
		call("PED::SET_PED_CAN_ARM_IK", "h,b->", h, true)
		call("PED::SET_PED_MAX_MOVE_BLEND_RATIO", "h,f32->", h, 0.0)
		W.stand(t, t.end_t - S.now)
		S.last_event = if t.brace_car then "rocked: holds on to a car" else "rocked: leans on a wall"
	end
end

-- punched while on the ground: hands over the face, a plea; the next try to get up may fail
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

-- on the floor in a fight: covering up, and slipping back down once while getting up
function F.floor_tick(t: { [string]: any })
	Fx.tick(t)
	local h = t.handle
	if cfg.ground_fight and t.slips < 1 and S.now < t.floor_until and N.getting_up(h) and chance(0.4) then
		t.slips += 1
		N.ragdoll(h, K.RELAX, 500, 900)
		N.voice(t, "moan", 0.8)
		S.last_event = "tried to get up, fell back"
	end
end

-- Gives up (cowards soonest, the more beaten or out of breath the likelier): begs with the hands
-- up, backs off, or limps away. Some come back for round two.
function F.maybe_quit(t: { [string]: any }): boolean
	if t.gave_up or cfg.give_up <= 0 or S.player == nil then
		return false
	end
	local ty = F.TYPES[t.ftype] or F.TYPES.normal
	local beaten = math.max(t.ko_frac, 1 - t.stam)
	if beaten < 0.3 or not chance(ty.quit * cfg.give_up * beaten) then
		return false
	end
	F.quit(t)
	return true
end

function F.quit(t: { [string]: any })
	local h = t.handle
	local p = S.player
	t.gave_up = true
	S.stats.gaveup += 1
	if t.rag_lock then
		F.unlock(t)
	end
	local k = pick({ { "begs", 1.2 }, { "backs off", 1.0 }, { "limps off", 0.8 } }, "begs")
	if k == "begs" and p ~= nil then
		N.hands_up(h, p, rand_int(6000, 10000))
	else
		if k == "limps off" and cfg.wounded_walk then
			N.injured_walk(h, true, 0.8)
		end
		N.run_away(h, 1.0)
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
	N.fight(h, S.player)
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
	t.fought_back = true
	N.fight(h, S.player)
	N.voice(t, "scream", 0.3)
	S.last_event = string.format("%s pulls a weapon (0x%08X)", t.ftype, w)
	if cfg.log_hits then
		log(S.last_event)
	end
	return true
end

-- the first punch: fighter types that fight back do it now
function F.respond(t: { [string]: any })
	if t.punches ~= 1 or not cfg.fight_types or t.fought_back or S.player == nil then
		return
	end
	local ty = F.TYPES[t.ftype] or F.TYPES.normal
	if chance(ty.fight) then
		t.fought_back = true
		N.fight(t.handle, S.player)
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
	local k = pick({ { "daze", if cfg.daze_on then 1.5 else 0 }, { "lie", 1.0 }, { "help", 0.8 }, { "limp", 1.0 } },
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
		if cfg.wounded_walk then
			N.injured_walk(h, true, t.limp)
		end
		N.run_away(h, 1.0)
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
	local need_up = t.snap_until > S.now or (t.face_hits >= cfg.drip_hits and S.now >= t.next_fdrip)
		or (t.round2_t > 0 and S.now >= t.round2_t)
		or (not t.after_done and t.punches >= 6 and t.ko_frac >= 0.35 and S.now - t.last_punch > 8)
	if not need_up then
		return false
	end
	local up = T.upright(t)
	if t.snap_until > S.now and up then
		F.snap(t)
	end
	F.drip_check(t, up)
	if t.round2_t > 0 and S.now >= t.round2_t then
		F.round_two(t)
	end
	if not t.after_done and t.punches >= 6 and t.ko_frac >= 0.35 and S.now - t.last_punch > 8 and up then
		t.after_done = true
		if chance(cfg.aftermath) then
			F.aftermath(t, "after the fight")
			return true
		end
	end
	return false
end

-- a badly beaten face drips now and then while they're on their feet
function F.drip_check(t: { [string]: any }, up: boolean)
	if t.face_hits >= cfg.drip_hits and S.now >= t.next_fdrip then
		t.next_fdrip = S.now + rand_range(2.0, 5.0)
		if up then
			B.face_drip(t)
		end
	end
end

-------------------------------------------------------------------------------------------------
-- The rocked state: hits and updates
-------------------------------------------------------------------------------------------------
function U.rocked_hit(t: { [string]: any }, hit: { [string]: any }, hp: number)
	local lethal = hp - t.buffer <= 0
	B.on_hit(t, hit)
	local head = hit.zone == "head" or hit.zone == "neck"
	if hit.cls == "fist" or hit.cls == "blunt" then
		t.punches += 1
		t.last_punch = S.now
		if (lethal or hit.takedown) and hit.cls == "blunt" then
			W.collapse(t, 0.5, "rocked: beaten to death")
			return
		end
		F.ko_points(t, hit, 1.8) -- rocked: out sooner
		F.tire(t, 0.06)
		if hit.takedown or (lethal and cfg.ko_on and cfg.fist_ko) or (not lethal and cfg.ko_on and head and (t.ko_frac >= 1 or chance(0.35))) then
			t.ko_pending = false
			t.hard_fall = cfg.hard_fall and F.facing(t)
			W.start_ko(t, if hit.cls == "blunt" then "bat" else "fist", "rocked, then knocked out")
			F.ko_fx()
			return
		end
		if lethal then
			W.start_dying(t, hit.bone)
			return
		end
		if chance(0.25) then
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
			if t.fought_back and S.player ~= nil then
				N.fight(h, S.player) -- back into it
			end
		end
		return
	end
	if t.brace ~= "" then
		F.brace_tick(t)
	end
	local up = T.upright(t)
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
	if t.brace ~= "lean" and S.now >= t.next_lurch then
		t.next_lurch = S.now + rand_range(0.7, 1.4)
		if rand() < 0.7 then
			W.lurch(t, cfg.stagger_lurch_force * 0.4, rand_range(250, 450))
		end
	end
	if up and t.snap_until > S.now then
		F.snap(t)
	end
	F.drip_check(t, up)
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
	local up = T.upright(t)
	if up then
		if t.need_task then
			t.need_task = false
			Pn.flee(t)
		end
		W.hands(t)
	end
	if S.now >= t.next_sound then
		t.next_sound = S.now + N.cry_gap(1.0, 2.4)
		N.sound(h, if rand() < 0.8 then "scream" else "plead")
	end
	-- tripping while running hurt
	if up and S.now >= t.next_fall then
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
	local up = T.upright(t)
	if t.kind == "charge" then
		if t.phase == "" and S.now >= t.next_check and S.player ~= nil then
			t.next_check = S.now + 0.3
			if N.dist(h) < 2.6 then
				-- close enough: swinging at you, screaming
				t.phase = "swing"
				t.fought_back = true
				call("PED::SET_BLOCKING_OF_NON_TEMPORARY_EVENTS", "h,b->", h, false)
				N.fight(h, S.player)
				t.end_t = math.min(t.end_t, S.now + rand_range(4, 7))
			elseif up and t.need_task then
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
		if S.now >= t.next_fall then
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
	F.drip_check(t, up)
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
	if not cfg.fall_on or st == "dying" or st == "head" then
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
	t.fall_next = S.now + 0.1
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
		call("PED::SET_PED_MAX_MOVE_BLEND_RATIO", "h,f32->", h, 1.0) -- walking only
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
	call("PED::SET_PED_MAX_MOVE_BLEND_RATIO", "h,f32->", h, 1.0)
	t.leg_next = S.now + rand_range(4.0, 10.0)
	if N.speed(h) < 1.0 or N.is_ragdoll(h) or t.floor_until > S.now then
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
	if not ok then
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
		if t.wound_arm == t.car_arm then
			t.wound_arm = if s > 0 then K.IK_LEFT else K.IK_RIGHT
		end
		call("PED::SET_PED_MAX_MOVE_BLEND_RATIO", "h,f32->", h, 0.0)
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
	if F.wall_ok == false then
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
	local okr, status = call("SHAPETEST::GET_SHAPE_TEST_RESULT", "i32,buf,buf,buf,buf,b->u32", id, F.hit_buf, e, n,
		F.ent_buf, false)
	if okr and status == 2 and buffer.readu8(F.hit_buf, 0) ~= 0 then
		local lx, ly, lz = x2 - x1, y2 - y1, z2 - z1
		local len = math.sqrt(lx * lx + ly * ly + lz * lz)
		for _, s in { 8, 4 } do
			if F.step == 0 or F.step == s then
				local px, py, pz = buffer.readf32(e, 0), buffer.readf32(e, s), buffer.readf32(e, s * 2)
				local ax, ay, az = px - x1, py - y1, pz - z1
				local along = (ax * lx + ay * ly + az * lz) / len
				local cx, cy, cz = ay * lz - az * ly, az * lx - ax * lz, ax * ly - ay * lx
				if along > 0.05 and along <= len + 0.05 and math.sqrt(cx * cx + cy * cy + cz * cz) / len < 0.1 then
					F.step = s
					return true, px, py, pz, buffer.readf32(n, 0), buffer.readf32(n, s), buffer.readf32(n, s * 2)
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
	if F.tries == 0 and vise.storage.get(key) ~= nil then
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
	pcall(vise.storage.set, key, 1)
	local hit, _, _, hz, _, _, nz = F.ray(S.player, x, y, z + 0.5, x, y, z - 4, 19)
	pcall(vise.storage.remove, key)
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
-- The game keeps some people from dying (club and shop staff, people a story needs): they can't be
-- damaged, they are invincible, only some groups (or not yours) may hurt them, or they are proof
-- against bullets, fire, explosions, falls or melee. Kill anyone takes
-- that off everyone the mod watches, again every second because the game can put it back. Some
-- protection lives deeper in the game than a script reaches: then a hit takes no health, and
-- vise.log says so.
Rl.grp = nil :: string? -- your group (people at your side)
Rl.grp_t = -1
Rl.rel = 0 -- your relationship group (a hash; 0: unknown)
Rl.rel_t = -1
Rl.count = 0 -- people whose protection came off
Rl.logged = 0
Rl.sum_t = 0
Rl.sum_n = 0
Rl.still = 0 -- hit, but no health lost: still protected
Rl.allies = 0
Rl.gun_t = 0
Rl.gun_on = 0 -- times the game's weapon choice was switched back on
Rl.gun_log_t = -100
Rl.PROOFS = { { 1, "bullets" }, { 2, "fire" }, { 4, "explosions" }, { 8, "falls" }, { 16, "melee" } }

-- someone at your side (in your group)
function Rl.ally(h: string): boolean
	if S.player == nil then
		return false
	end
	if S.now >= Rl.grp_t then
		Rl.grp_t = S.now + 5
		local ok, g = call("PED::GET_PED_GROUP_INDEX", "h->h", S.player)
		Rl.grp = if ok and valid(g) then g else nil
	end
	if Rl.grp == nil then
		return false
	end
	local ok, m = call("PED::IS_PED_GROUP_MEMBER", "h,h,b->b", h, Rl.grp, false)
	return ok and m == true
end

function Rl.restore(t: { [string]: any })
	local h = t.handle
	if not t.unprot or not N.exists(h) or N.is_dead(h) then
		return
	end
	if t.orig_no_dmg then
		call("ENTITY::SET_ENTITY_CAN_BE_DAMAGED", "h,b->", h, false)
	end
	if (t.orig_proofs or 0) ~= 0 then
		call("ENTITY::SET_ENTITY_PROOFS", "h,i32,b->", h, to_i32(t.orig_proofs), false)
	end
	t.unprot = false
	t.orig_no_dmg = false
	t.orig_proofs = 0
end

-- your relationship group (asked again every 5 s)
function Rl.my_rel(): number
	if S.player ~= nil and S.now >= Rl.rel_t then
		Rl.rel_t = S.now + 5
		local ok, g = call("PED::GET_PED_RELATIONSHIP_GROUP_HASH", "h->u32", S.player)
		Rl.rel = if ok and type(g) == "number" then g else 0
	end
	return Rl.rel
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

-- Takes the game's protection off a watched person (fresh: watched from just now, no hit yet).
function Rl.unprotect(t: { [string]: any }, hp: number, fresh: boolean)
	local h = t.handle
	t.prot_t = S.now + 1
	if not cfg.kill_allies and Rl.ally(h) then
		if not t.prot_ally then
			t.prot_ally = true
			Rl.allies += 1
			if Rl.allies == 1 then
				log("kill anyone: someone at your side stays protected (Allies too changes that)")
			end
		end
		return
	end
	local what = {}
	local okd, can = call("ENTITY::GET_ENTITY_CAN_BE_DAMAGED", "h->b", h)
	if okd and can == false then
		t.orig_no_dmg = true
		call("ENTITY::SET_ENTITY_CAN_BE_DAMAGED", "h,b->", h, true)
		table.insert(what, "could not be damaged")
	end
	local okp, mask = call("ENTITY::GET_ENTITY_PROOFS", "h->u32", h)
	if okp and type(mask) == "number" and mask ~= 0 then
		t.orig_proofs = bit32.bor(t.orig_proofs or 0, mask)
		call("ENTITY::SET_ENTITY_PROOFS", "h,i32,b->", h, 0, false)
		table.insert(what, "proof against " .. Rl.proof_text(mask))
	end
	call("ENTITY::SET_ENTITY_INVINCIBLE", "h,b->", h, false)
	-- only hurt by one group, or not by yours: the game can't tell us, so this is cleared every time
	-- (that also stops fire you started from hurting them)
	local rel = Rl.my_rel()
	if rel ~= 0 then
		call("ENTITY::SET_ENTITY_ONLY_DAMAGED_BY_RELATIONSHIP_GROUP", "h,b,u32->", h, false, rel)
		call("ENTITY::SET_ENTITY_CAN_BE_DAMAGED_BY_RELATIONSHIP_GROUP", "h,b,u32->", h, true, rel)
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
	-- you just fired and they were hit, but lost no health: protected deeper than a script reaches
	if not fresh and S.now - S.shot_t < 1.5 and hp >= t.last_hp then
		local okh, hit = call("ENTITY::HAS_ENTITY_BEEN_DAMAGED_BY_ENTITY", "h,h,b,b->b", h,
			S.player or ZERO_HANDLE, true, true)
		if okh and hit == true then
			call("ENTITY::CLEAR_ENTITY_LAST_DAMAGE_ENTITY", "h->", h)
			Rl.still += 1
			if Rl.still <= 3 then
				log("kill anyone: someone was hit but lost no health: the game still protects them in a way a "
					.. "script can't change")
			end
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
		if hit.takedown then ", takedown" else ""))
end

-- Every death counts once, as your kill only if you did it: people the mod watched (from their
-- wounds) and bodies the finders come across (the game says who killed them, and if it was a
-- headshot). by_player / head nil: ask the game.
function U.count_kill(h: string, by_player: boolean?, head: boolean?)
	if S.counted[h] then
		return
	end
	if S.counted_n >= 300 then
		for k in S.counted do -- forget bodies that are gone
			if not N.exists(k) then
				S.counted[k] = nil
				S.counted_n -= 1
			end
		end
	end
	S.counted[h] = true
	S.counted_n += 1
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
	local perf = (vise :: any).perf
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
	-- killed outright while on their feet: the revive catch may bring them back (experimental)
	if (st == "watch" or st == "stun" or st == "panic" or st == "shock" or st == "rocked" or st == "daze")
		and T.revive(h, t) then
		return
	end
	if t.rag_lock then
		F.unlock(t)
	end
	call("PED::SET_CORPSE_RAGDOLL_FRICTION", "h,f32->", h, cfg.corpse_grip)
	local sn = cfg.sn_on and S.gun == 5 and S.now - S.shot_t < 0.6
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
	if t.heavy or t.bleed_fast + t.bleed_slow > 0.003 or S.weapon_cls == "gun" or S.weapon_cls == "blade" then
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
		elseif lethal then
			W.collapse(t, 0, "died on the ground")
		elseif hit.melee and cfg.ko_on then
			t.punches += 1
			t.last_punch = S.now
			F.ko_points(t, hit)
			if t.ko_frac >= 1 then
				W.start_ko(t, if hit.cls == "blunt" then "bat" else "fist", "beaten unconscious")
			else
				F.ground_hit(t)
			end
		else
			W.flinch(t, hit.raw)
		end
		return
	end
	if zone == "head" then
		S.stats.headshots += 1
		if hit.cls == "gun" and t.hmult then
			T.check_mult(hit.raw)
		end
		if lethal or hit.cls == "gun" then
			if not cfg.head_survive or hit.cls == "blade" or t.buffer <= 0
				or chance(cfg.head_instant * (hit.wm or Wp.ONE).head) then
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
	if cfg.wound_on and t.wounds >= 2 and (hit.cls == "gun" or hit.cls == "blade")
		and T.real(t) < T.real_max(t) * cfg.wound_down_at then
		W.give_out(t, "badly wounded")
		return
	end
	if zone == "arm" and chance(cfg.disarm_chance) then
		call("WEAPON::MAKE_PED_DROP_WEAPON", "h,b,i32,b,b->h", h, false, 0, false, false)
		S.last_event = "disarmed"
	end
	if zone ~= "leg" and chance(cfg.body_drop_chance * (hit.wm or Wp.ONE).down) then
		W.start_downed(t, "drop", bone, false)
		return
	end
	-- shot again and again: the knees buckle, they fight to stay up
	if cfg.buckle_on and hit.cls == "gun" and t.wounds >= 2 and zone ~= "arm"
		and chance(cfg.buckle_chance * (hit.wm or Wp.ONE).down) then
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
	W.flinch(t, hit.raw)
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
	-- a headshot survivor hit again: knocked down, not always killed (a second headshot mostly is)
	if t.kind == "shot" and hit.cls ~= "car" and not hit.takedown
		and not (hit.zone == "head" and chance(0.6)) then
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
	local torso = hit.zone ~= "arm" and hit.zone ~= "leg"
	local finish = if head then math.min(1, cfg.downed_finish * 2.5)
		elseif torso or not cfg.downed_limb_survive then cfg.downed_finish else 0
	if chance(finish) then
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
	if hit.cls == "fist" and cfg.fist_ko and not hit.takedown then
		-- "Fists don't kill": a beating keeps them out longer instead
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
		local finish = if hit.zone == "head" or hit.zone == "neck" then math.min(1, cfg.downed_finish * 2.5)
			elseif torso or hp - t.buffer <= 0 then math.min(1, cfg.downed_finish * 1.5) else 0
		if chance(finish) then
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
		if hit.takedown or (lethal and hit.cls == "blunt") then
			W.collapse(t, 0.5, "concussed: beaten to death")
			return
		end
		F.ko_points(t, hit, 1.6) -- already concussed: goes out sooner
		if (lethal and cfg.ko_on and cfg.fist_ko) or (not lethal and cfg.ko_on and t.ko_frac >= 1) then
			W.start_ko(t, if hit.cls == "blunt" then "bat" else "fist", "concussed: knocked out", t.fatal)
			return
		end
		if lethal then
			W.start_dying(t, hit.bone)
			return
		end
		if chance(cfg.daze_fall * 1.5) then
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

function U.watch_tick(t: { [string]: any })
	local h = t.handle
	if t.rag_lock and S.now >= t.lock_until then
		F.unlock(t)
	end
	if F.watch(t, t.dtw or S.dtw) then
		return
	end
	-- wounds: slower (out of breath too), groaning
	local slow = t.slow_w * (if t.gassed then 0.85 else 1.0)
	if slow < 0.99 then
		call("PED::SET_PED_MOVE_RATE_OVERRIDE", "h,f32->", h, slow)
	end
	if t.wounds > 0 and cfg.wound_on and S.now >= t.next_groan then
		t.next_groan = S.now + N.cry_gap(4, 9) / math.min(3, t.wounds)
		N.voice(t, if rand() < 0.7 then "moan" else "hit", 1.5)
	end
	T.measure(t)
	if t.buf_retry_t > 0 and S.now >= t.buf_retry_t then
		t.buf_retry_t = -1
		T.apply_buffer(t)
	end
	if S.now >= t.next_far then
		t.next_far = S.now + 2
		if N.dist(t.handle) > (if t.handle == Scan.far_h and S.now - Scan.far_t < 5 then 700 else 150) then
			T.forget(t, true)
			return
		end
	end
	-- wounded, bleeding or coming back for more: watched longer
	local keep = (cfg.bleed_on and (t.bleed_fast + t.bleed_slow) > 0) or t.wounds > 0 or t.round2_t > 0
		or t.floor_until > S.now
	if (not keep and S.now - t.seen_t > K.FORGET_AFTER_S) or S.now - t.seen_t > 180 then
		T.forget(t, true)
	end
end

function U.stun_tick(t: { [string]: any })
	local h = t.handle
	local up = T.upright(t)
	if S.now >= t.phase_end then
		if t.phase == "touch" then
			t.phase = if t.look_hand then "look" else "stare"
			t.phase_end = S.now + rand_range(1.2, 2.2)
			if t.phase == "look" then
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
	local rag = N.is_ragdoll(h)
	local up = not rag and not N.getting_up(h)
	-- shock: the hand on the wound, then up in front of the face, then a stare
	if t.style == "shock" and S.now >= t.phase_end then
		if t.phase == "touch" then
			t.phase = if t.look_hand then "look" else "stare"
			t.phase_end = S.now + rand_range(1.2, 2.0)
		elseif t.phase == "look" then
			t.phase = "stare"
			t.phase_end = t.dying_end
		end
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
		if t.switch_at > 0 and S.now >= t.switch_at then
			t.switch_at = -1
			W.stagger_away(t)
		end
	elseif t.style == "stagger" then
		if t.need_task and up then
			t.need_task = false
			W.stagger_away(t)
		end
		if S.now >= t.next_lurch then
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
		if S.now >= t.next_lurch then
			W.lurch(t, cfg.lurch_force, cfg.lurch_pulse_ms * rand_range(0.8, 1.3))
			t.next_lurch = S.now + cfg.lurch_gap_s * rand_range(0.7, 1.4)
		end
	elseif t.style == "car" and t.phase == "approach" then
		local okp, px, py = N.coords(h)
		local dist = if okp then math.sqrt((t.car_x - px) ^ 2 + (t.car_y - py) ^ 2) else 99
		local elapsed = S.now - t.phase_t
		if dist < 0.9 or (elapsed > 1.0 and N.speed(h) < 0.25 and not rag) or elapsed > 4.0 then
			W.start_lean(t)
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
	if T.upright(t) then
		if t.need_task then
			t.need_task = false
			if t.kind == "shot" then
				W.face_player(t, t.end_t - S.now)
			else
				W.stand(t, t.end_t - S.now)
			end
		end
		W.hands(t)
		if t.kind == "shot" then
			W.look(t)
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
	if cfg.head_stumble and t.kind == "shot" and S.now >= t.next_lurch then
		t.next_lurch = S.now + rand_range(1.8, 3.5)
		if rand() < 0.55 then
			W.lurch(t, cfg.stagger_lurch_force * 0.6, cfg.lurch_pulse_ms * 0.6)
		end
	end
end

function U.downed_tick(t: { [string]: any })
	local h = t.handle
	local name = K.DOWNED_NAMES[t.kind] or "down"
	W.keep_down(t)
	-- crawling away from you (experimental)
	if t.crawl and t.fx == "" and S.now >= t.crawl_next and S.now < t.end_t - 1.5 then
		t.crawl_next = S.now + rand_range(0.9, 1.4)
		if N.dist(h) < 45 and t.crawl_n < 40 then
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
	local h = t.handle
	W.keep_down(t)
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
		else
			W.wake(t)
		end
	end
end

function U.daze_tick(t: { [string]: any })
	local h = t.handle
	local rag = N.is_ragdoll(h)
	local up = not rag and not N.getting_up(h)
	if S.now >= t.end_t then
		if t.fatal then
			W.collapse(t, 0.2, "brain injury: collapsed")
		elseif t.ko_frac >= 0.9 and chance(0.4) then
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
		-- hand to the head for a while, then let go, then again
		if S.now >= t.phase_end then
			t.phase = if t.phase == "hold" then "" else "hold"
			t.phase_end = S.now + (if t.phase == "hold" then rand_range(2.0, 4.0) else rand_range(2.5, 5.0))
		end
		if t.phase == "hold" and N.speed(h) < 1.2 then
			W.hands(t) -- staggering or running: the arm drops
		end
		-- falls: the legs give way
		if S.now >= t.next_fall then
			t.next_fall = S.now + rand_range(3.0, 7.0)
			if chance(cfg.daze_fall) then
				W.fall(t, rand_range(900, 1700), cfg.lurch_force * 0.4)
				N.voice(t, "hit", 0.5)
			end
		elseif S.now >= t.next_lurch then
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
	F.drip_check(t, up)
end

-- revived: lying there a moment, then back on their feet, then the standing reaction
function U.rise_tick(t: { [string]: any })
	local h = t.handle
	if t.phase == "lie" then
		W.keep_down(t)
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
			t.fatal = chance(cfg.head_fatal_chance)
			t.live = not t.fatal
		else
			W.start_head(t, t.wound_tag, "shot")
		end
		S.last_event = "back on their feet (" .. after .. ")"
		return
	end
	if t.phase == "up" and S.now >= t.phase_end then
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
	if t.need_task and T.upright(t) then
		t.need_task = false
		W.buckle_walk(t)
	end
	if S.now >= t.next_lurch then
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

function U.ped(t: { [string]: any })
	local h = t.handle
	local hp = N.health(h)
	if hp == nil then
		if not N.exists(h) then
			T.forget(t, false)
		end
		return
	end
	if hp <= 0 then
		U.died(t)
		return
	end
	local st = t.state
	if S.now >= t.next_dead_check then
		t.next_dead_check = S.now + (if st == "watch" then 0.5 else 0.25)
		if N.is_dead(h) then
			U.died(t)
			return
		end
	end
	if cfg.kill_anyone and S.now >= t.prot_t then
		Rl.unprotect(t, hp, false)
	end
	local drop = t.last_hp - hp
	-- a fall: the landing's own damage is the fall's, not a hit (Fl decides what it does)
	if Fl.watch(t, st) then
		st = t.state
		if S.now - S.shot_t > 0.6 then
			drop = 0
		end
	end
	if st ~= "car" and drop > (if st == "watch" then 0 elseif st == "downed" or st == "ko" then 2 else 1) and S.now >= t.grace_until then
		local hit = H.read(t, drop)
		-- people on the ground or out cold: bleeding moves health a little, only real hits count
		local counts = true
		if st == "downed" or st == "ko" then
			counts = drop > 2 and (hit.by_player or hit.melee or hit.cls == "car" or drop >= 20)
		end
		if counts then
			if hit.by_player then
				t.by_player = true
				if hit.zone == "head" and hit.cls == "gun" then
					t.head_kill = true -- if they die of it, a head kill
				end
			end
			hp = H.scale(t, hit, hp)
			t.last_hp = hp
			t.seen_t = S.now
			if cfg.log_hits then
				U.log_hit(t, hit, hp)
			end
			if hit.sn and cfg.sn_nofly then
				t.sn_cap = S.now + 2.5
			end
			local f = U.HIT[st]
			if f ~= nil then
				f(t, hit, hp)
			end
			if S.now < t.sn_cap then
				P.queue(h, 0, 0, 0, 0.7, 0.05, 2.0)
			end
			if hit.zone == "head" and hit.cls == "gun" and not hit.sn then
				Rx.maybe(t, S.tracked[h] ~= t) -- the hands snap to the head, the knees jerk
			end
			if S.tracked[h] ~= t then
				return
			end
		else
			t.last_hp = hp
		end
	else
		t.last_hp = hp
	end
	-- a shot through the heart
	if t.heart_t > 0 and S.now >= t.heart_t and t.state ~= "dying" and t.state ~= "car" then
		t.heart_t = -1
		W.collapse(t, 0.1, "heart shot", nil, nil, t.state == "ko")
		return
	end
	local tick = U.TICK[t.state]
	if tick ~= nil then
		tick(t)
	end
	if S.tracked[h] == t then
		B.bleed(t, t.dtw or S.dtw)
	end
end

-------------------------------------------------------------------------------------------------
-- Finding people: along the crosshair, within arm's reach, around you, in front of your car
-------------------------------------------------------------------------------------------------
Scan.buf = buffer.create(16)
-- overlapping points along the crosshair (radius: max(1.5 m, 12% of the distance)), 2 an update
Scan.RAYS = { 3, 6, 9, 12, 15, 19, 24, 30, 38, 48, 60 }
Scan.step = 0
Scan.ring = 0
Scan.road_i = 0
Scan.near_i = 0
Scan.NEAR_R = { 4, 8, 13, 19, 26 }
Scan.abuf = buffer.create(32)
Scan.pid = nil :: any
Scan.next_pid = 0.0
Scan.AIM = { "PLAYER::GET_ENTITY_PLAYER_IS_FREE_AIMING_AT", "PLAYER::GET_PLAYER_TARGET_ENTITY" }

-- the camera position and the direction it looks
function Scan.cam_ray(): (boolean, number, number, number, number, number, number)
	local ok_c, cx, cy, cz = call("CAMERA::GET_GAMEPLAY_CAM_COORD", "->v3")
	local ok_r, rx, _ry, rz = call("CAMERA::GET_GAMEPLAY_CAM_ROT", "i32->v3", 2)
	if not ok_c or not ok_r or type(cx) ~= "number" or type(cy) ~= "number" or type(cz) ~= "number"
		or type(rx) ~= "number" or type(rz) ~= "number" then
		return false, 0, 0, 0, 0, 0, 0
	end
	-- 1.0.2.1 gives the camera rotation in radians
	local pitch, yaw = rx, rz
	return true, cx, cy, cz, -math.sin(yaw) * math.cos(pitch), math.cos(yaw) * math.cos(pitch), math.sin(pitch)
end

function Scan.closest(x: number, y: number, z: number, radius: number): string?
	buffer.fill(Scan.buf, 0, 0)
	local ok, found = call("PED::GET_CLOSEST_PED", "v3,f32,b,b,buf,b,b,b,b->b", x, y, z, radius, true, true,
		Scan.buf, false, false, false, false)
	if ok and found == true then
		local h = buffer.readstring(Scan.buf, 0, 16)
		if valid(h) and h ~= S.player then
			return h
		end
	end
	return nil
end

-- The person you aim at (free aim or lock-on), every update: watched (with the hidden health)
-- before the shot lands.
function Scan.aim()
	if S.real >= Scan.next_pid then
		Scan.next_pid = S.real + 2
		local ok, id = call("PLAYER::PLAYER_ID", "->u64")
		Scan.pid = if ok then id else nil
	end
	local pid = Scan.pid
	if pid == nil then
		return
	end
	for _, name in Scan.AIM do
		buffer.fill(Scan.abuf, 0, 0)
		local ok, got = call(name, "u64,buf->b", pid, Scan.abuf)
		if ok and got == true then
			local h = buffer.readstring(Scan.abuf, 0, 16)
			if valid(h) and h ~= S.player then
				T.track(h)
				if S.tracked[h] ~= nil then
					log_once("aim", "aim: the person you aim at is watched before you shoot")
				end
				return
			end
		end
	end
end

function Scan.crosshair()
	local ok, cx, cy, cz, fx, fy, fz = Scan.cam_ray()
	if not ok then
		return
	end
	for _ = 1, (if S.weapon_cls == "gun" then 3 else 2) do
		Scan.step = Scan.step % #Scan.RAYS + 1
		local d = Scan.RAYS[Scan.step]
		local h = Scan.closest(cx + fx * d, cy + fy * d, cz + fz * d, math.max(1.5, d * 0.12))
		if h ~= nil then
			T.track(h)
		end
	end
end

-- The person in your sights at any range (a scope reaches far past the crosshair points): a ray
-- from the camera to what it hits (people too), and the person there. Watched before the shot
-- lands, so the hidden health and the sniper rules work far away too. Snipers every update,
-- other guns every other one; nothing when rays don't work here.
Scan.far_h = nil :: string?
Scan.far_t = -10.0
Scan.sn_h = nil :: string? -- the person in a sniper's sights (P.catch), near or far
Scan.sn_t = -10.0
function Scan.far()
	if F.wall_ok ~= true or S.weapon_cls ~= "gun" or S.in_vehicle or (S.gun ~= 5 and S.wtick % 2 == 1) then
		return
	end
	local ok, cx, cy, cz, fx, fy, fz = Scan.cam_ray()
	if not ok then
		return
	end
	local r = if S.gun == 5 then 600 else 250
	local hit, px, py, pz = F.ray(S.player, cx + fx, cy + fy, cz + fz, cx + fx * r, cy + fy * r, cz + fz * r, 31)
	if not hit then
		return
	end
	local d = math.sqrt((px - cx) ^ 2 + (py - cy) ^ 2 + (pz - cz) ^ 2)
	if d < 40 and S.gun ~= 5 then
		return -- the crosshair points have it
	end
	local h = Scan.closest(px, py, pz, math.clamp(d * 0.015, 1.5, 6))
	if h == nil then
		return
	end
	if S.gun == 5 then
		Scan.sn_h, Scan.sn_t = h, S.now
	end
	T.track(h)
	if S.tracked[h] ~= nil and d >= 40 then
		Scan.far_h, Scan.far_t = h, S.now
		log_once("far", string.format("aim: the person in your sights is watched far away too (%.0f m)", d))
	end
end

-- the person you fight, and anyone within arm's reach while your hands (or a bat) are out
function Scan.melee()
	local p = S.player
	if p == nil or S.in_vehicle then
		return
	end
	local ok_t, target = call("PED::GET_MELEE_TARGET_FOR_PED", "h->h", p)
	if ok_t and valid(target) and target ~= p then
		T.track(target)
	end
	if S.weapon_cls == "gun" then
		return
	end
	local fx, fy = N.forward(p)
	Scan.ring = Scan.ring % 4 + 1
	local dx, dy = rotate(fx, fy, (Scan.ring - 1) * math.pi / 2)
	local h = Scan.closest(S.px + dx * 1.4, S.py + dy * 1.4, S.pz, 1.3)
	if h ~= nil then
		T.track(h)
	end
end

-- people around you (so they have their hidden health before the first shot), one point an update
function Scan.near()
	if S.in_vehicle or S.count >= K.MAX_TRACKED - 8 then
		return
	end
	Scan.near_i = Scan.near_i % 40 + 1
	local r = Scan.NEAR_R[(Scan.near_i - 1) % 5 + 1]
	local ang = (Scan.near_i - 1) * 2.4
	local h = Scan.closest(S.px + math.cos(ang) * r, S.py + math.sin(ang) * r, S.pz, 3.5)
	if h ~= nil then
		T.track(h)
	end
end

-- Everyone around you at once, from the game's own list, so they all have their hidden health
-- before the first shot (and bodies there count as your kills). The list's layout is read only once
-- it is proven: two of its entries must be people the mod already watches. Until then (or if it
-- never is), the finder above runs.
Scan.nb = buffer.create(2048)
Scan.NB_LAYOUTS = { { 16, 16, 16 }, { 8, 16, 16 }, { 8, 8, 8 } } -- first entry, step, handle bytes
Scan.nb_layout = nil :: { number }?
Scan.nb_tries = 0
Scan.nb_next = 0.0
Scan.nb_off = false
Scan.PAD8 = string.rep("\0", 8)

function Scan.nb_list(lay: { number }): { string }
	local out = {}
	local off, step, size = lay[1], lay[2], lay[3]
	for i = 0, 29 do
		local o = off + i * step
		if o + size > 2048 then
			break
		end
		local h = if size == 16 then buffer.readstring(Scan.nb, o, 16) else buffer.readstring(Scan.nb, o, 8) .. Scan.PAD8
		if h == ZERO_HANDLE then
			break
		end
		table.insert(out, h)
	end
	return out
end

function Scan.nearby(): boolean
	if not cfg.nearby_on or Scan.nb_off or S.in_vehicle then
		return false
	end
	if S.real < Scan.nb_next then
		return Scan.nb_layout ~= nil
	end
	Scan.nb_next = S.real + (if S.weapon_cls == "gun" then 0.5 else 1.5)
	if Scan.nb_layout == nil and S.count < 2 then
		return false -- the proof needs two people already watched
	end
	buffer.fill(Scan.nb, 0, 0)
	buffer.writei32(Scan.nb, 0, 30)
	if not call("PED::GET_PED_NEARBY_PEDS", "h,buf,i32->", S.player, Scan.nb, -1) then
		Scan.nb_off = true
		log("finding people: the game's list of people nearby can't be used; the old finder stays")
		return false
	end
	local lay = Scan.nb_layout
	if lay == nil then
		for i, l in Scan.NB_LAYOUTS do
			local known = 0
			for _, h in Scan.nb_list(l) do
				if S.tracked[h] ~= nil then
					known += 1
				end
			end
			if known >= 2 then
				Scan.nb_layout = l
				lay = l
				log(string.format("finding people: the game's list of people nearby works (layout %d)", i))
				break
			end
		end
		if lay == nil then
			Scan.nb_tries += 1
			if Scan.nb_tries >= 25 then
				Scan.nb_off = true
				log("finding people: the game's list of people nearby can't be read; the old finder stays")
			end
			return false
		end
	end
	for _, h in Scan.nb_list(lay) do
		if S.count >= K.MAX_TRACKED - 6 then
			break
		end
		if S.tracked[h] == nil and valid(h) and h ~= S.player and N.exists(h) and N.dist(h) < 45 then
			T.track(h)
		end
	end
	return true
end

-- people in front of your car, so they are watched before the hit
function Scan.road()
	if not cfg.car_on or not cfg.car_scan or not S.in_vehicle or S.veh_speed < 3 then
		return
	end
	local vx, vy, vz = N.velocity(S.veh or S.player)
	Scan.road_i = Scan.road_i % 2 + 1
	local ahead = if Scan.road_i == 1 then 0.3 else 0.7
	local h = Scan.closest(S.px + vx * ahead, S.py + vy * ahead, S.pz + vz * ahead, 3.5)
	if h ~= nil then
		T.track(h)
	end
end

-- The person at the crosshair right now (nearest first), for tests.
function Scan.crosshair_ped(): string?
	local ok, cx, cy, cz, fx, fy, fz = Scan.cam_ray()
	if not ok then
		return nil
	end
	for _, d in Scan.RAYS do
		local h = Scan.closest(cx + fx * d, cy + fy * d, cz + fz * d, math.max(1.5, d * 0.12))
		if h ~= nil then
			return h
		end
	end
	return nil
end

-- the player, every world update: where, firing, fighting, what in hand, in a car?
function Scan.player()
	local p = S.player
	local ok, x, y, z = N.coords(p)
	if ok then
		S.px, S.py, S.pz = x, y, z
	end
	if N.flag("PED::IS_PED_SHOOTING", p) then
		S.shot_t = S.now
		if S.gun == 5 and S.now - Scan.sn_t < 0.3 then
			P.sn_c, P.sn_ct = Scan.sn_h, S.now -- killed before the mod watched them: held still too
		end
	end
	if S.real < S.next_weapon then
		if S.veh ~= nil then
			S.veh_speed = N.speed(S.veh)
		end
		return
	end
	S.next_weapon = S.real + 0.25
	if N.flag("PED::IS_PED_IN_MELEE_COMBAT", p) then
		S.melee_t = S.now -- also with a gun in hand (pistol whips)
	end
	local okw, w = call("WEAPON::GET_SELECTED_PED_WEAPON", "h->u32", p)
	w = if okw and type(w) == "number" then w else 0
	local cls = WEAPON_CLASS[w]
	if cls == nil then
		if w == 0 then
			cls = "fist"
		else
			local okm, melee = call("WEAPON::IS_WEAPON_MELEE_WEAPON", "u32->b", w)
			cls = if okm and melee == true then "blunt" else "gun"
			if okm then
				WEAPON_CLASS[w] = cls
			end
		end
	end
	local gun = if cls == "gun" then Wp.type_of(w) else nil
	if w ~= S.weapon and cfg.log_hits then
		log(string.format("your weapon: 0x%08X = %s%s", w, cls, if gun ~= nil then " (" .. GUN_NAMES[gun] .. ")" else ""))
	end
	S.weapon = w
	S.weapon_cls = cls
	S.gun = gun
	local okv, inv = call("PED::IS_PED_IN_ANY_VEHICLE", "h,b,b,b->b", p, false, false, false)
	S.in_vehicle = okv and inv == true
	S.veh = nil
	S.veh_speed = 0
	if S.in_vehicle then
		local okc, veh = call("PED::GET_VEHICLE_PED_IS_USING", "h,b->h", p, false)
		if okc and valid(veh) then
			S.veh = veh
			S.veh_speed = N.speed(veh)
		else
			S.veh_speed = N.speed(p)
		end
	end
end

-------------------------------------------------------------------------------------------------
-- Tests, the sound lab, the blood lab
-------------------------------------------------------------------------------------------------
Lab.TESTS = { "Death", "Head shot", "Spine", "Legs", "Bleed", "Knockout", "Concussion", "Bat fatal", "Neck",
	"Seizure", "Arms up", "Frozen", "Critical", "Panic", "Charge", "Lost", "Rocked", "Out on feet", "Gives up",
	"Wounded", "Head reflex", "Crawl", "Buckle", "Get up", "Fall 5 m", "Fall 8 m", "Fall 12 m", "Fall 25 m",
	"Sniper head", "Sniper body", "Wall slump" }
Lab.later = {} :: { { at: number, t: { [string]: any }, n: number } }

-- the head reflex test: three reflexes, a second apart, on someone lying there
function Lab.tick()
	local i = 1
	while i <= #Lab.later do
		local e = Lab.later[i]
		if S.tracked[e.t.handle] ~= e.t then
			table.remove(Lab.later, i)
		elseif S.now >= e.at then
			Rx.maybe(e.t, false, true)
			e.n -= 1
			e.at = S.now + 1.2
			if e.n <= 0 then
				table.remove(Lab.later, i)
			else
				i += 1
			end
		else
			i += 1
		end
	end
end

function Lab.run_test()
	local k = math.clamp(math.floor(cfg.test_kind), 1, #Lab.TESTS)
	local target = Scan.crosshair_ped()
	if target ~= nil then
		T.track(target)
	end
	local t = if target ~= nil then S.tracked[target] else nil
	if t == nil or t.state ~= "watch" then
		note("Test: aim at a person first")
		return
	end
	T.shot_dir(t)
	if t.buffer <= 0 then
		t.buffer = 1
	end
	local name = Lab.TESTS[k]
	if name == "Head shot" then
		W.head_survivor(t, nil)
	elseif name == "Spine" then
		W.start_downed(t, "spine", nil, true)
	elseif name == "Legs" then
		W.start_downed(t, "leg", nil, false)
	elseif name == "Bleed" then
		t.bleed_fast += 0.04
		t.heavy = true
		W.start_downed(t, "bleed", nil, true)
	elseif name == "Knockout" then
		W.start_ko(t, "fist", "test knockout")
	elseif name == "Concussion" then
		W.start_daze(t, "fist")
	elseif name == "Bat fatal" then
		W.start_head(t, K.HEAD_BONE, "fatal")
	elseif name == "Neck" then
		t.bleed_fast += 0.10
		t.heavy = true
		if cfg.blood_on then
			B.pack(t.handle, cfg.pack_big, cfg.blood_amount)
		end
		W.start_dying(t, K.NECK_BONE, "shock", S.now + 8)
	elseif name == "Seizure" or name == "Arms up" then
		W.start_ko(t, "head", "test " .. string.lower(name))
		t.ko_posture = name == "Arms up"
		t.ko_seize = name == "Seizure"
		t.end_t = math.max(t.end_t, S.now + 20)
	elseif name == "Frozen" then
		t.look_hand = true
		W.start_stun(t, { zone = "belly", bone = nil })
		t.look_hand = true
	elseif name == "Head reflex" then
		W.start_downed(t, "crit", K.HEAD_BONE, true)
		table.insert(Lab.later, { at = S.now + 1.5, t = t, n = 3 })
	elseif name == "Crawl" then
		t.bleed_slow = math.max(t.bleed_slow, 0.015)
		W.start_downed(t, "crit", nil, true)
		t.crawl = true
		t.crawl_next = S.now + 1.0
	elseif name == "Buckle" then
		t.wounds = math.max(t.wounds, 2)
		W.start_buckle(t, { zone = "belly", bone = nil })
	elseif string.sub(name, 1, 5) == "Fall " then
		Fl.test(t, tonumber(string.match(name, "%d+")) or 5)
	elseif name == "Get up" then
		W.start_rise(t, "stand", K.HEAD_BONE)
	elseif name == "Critical" then
		W.start_downed(t, "crit", nil, true)
	elseif name == "Panic" then
		Pn.start_panic(t, { zone = "belly", bone = nil, cls = "gun" })
	elseif name == "Charge" or name == "Lost" then
		Pn.begin(t, string.lower(name))
	elseif name == "Rocked" or name == "Out on feet" then
		F.start_rocked(t, name == "Out on feet")
	elseif name == "Gives up" then
		F.quit(t)
	elseif name == "Wounded" then
		t.wounds = 2
		t.bleed_slow = math.max(t.bleed_slow, 0.02)
		W.worsen(t, { zone = "belly", bone = nil, cls = "gun" })
	elseif name == "Sniper head" or name == "Sniper body" then
		local head = name == "Sniper head"
		t.sn_cap = S.now + 2.5
		W.snipe(t, { zone = if head then "head" else "chest", bone = if head then K.HEAD_BONE else K.CHEST },
			not head)
	elseif name == "Wall slump" then
		local ok, x, y, _, nx, ny = F.near(t, 19, 4)
		if not ok then
			note(if F.wall_ok then "Test: no wall or car beside them" else "Test: rays are off (see vise.log)")
			return
		end
		t.st_x, t.st_y, t.st_nx, t.st_ny = x, y, nx, ny
		W.start_dying(t, nil, "wall")
	else
		W.start_dying(t, nil)
	end
	note("Test: " .. name)
end

function Lab.test_sound(id: number)
	local h = Scan.crosshair_ped()
	if h == nil then
		note("Aim at a person, then open the menu and try again")
		return
	end
	N.pain(h, id)
	note("Played sound id " .. tostring(math.floor(id)))
end

function Lab.sound_on_me(id: number)
	if S.player ~= nil then
		N.pain(S.player, id)
		note("Played sound id " .. tostring(math.floor(id)) .. " on you")
	end
end

function Lab.try_pack()
	local h = Scan.crosshair_ped()
	if h == nil then
		note("Aim at a person, then open the menu and try again")
		return
	end
	local p = PACKS[math.clamp(math.floor(cfg.lab_pack), 1, #PACKS)]
	if p[2] == 0 then
		note("Pick a pack first ('None' does nothing)")
		return
	end
	call("PED::APPLY_PED_DAMAGE_PACK", "h,u32,f32,f32->", h, p[2], 1.0, 1.0)
	local ok, bloody = call("PED::_IS_BLOODY", "h->b", h)
	note(p[1] .. " on the person at your crosshair" .. (if ok and bloody == true then " (bloody now)" else ""))
end

function Lab.try_drop()
	local h = Scan.crosshair_ped()
	if h == nil then
		note("Aim at a person, then open the menu and try again")
		return
	end
	local ok, x, y = N.offset(h, 0.0, 0.4, 0.0)
	local okf, _, _, z = N.feet(h)
	if ok and okf then
		B.drop(x, y, z, cfg.drip_size)
		note("A drop of blood in front of the person at your crosshair")
	end
end

function Lab.clean()
	local h = Scan.crosshair_ped()
	if h == nil then
		note("Aim at a person, then open the menu and try again")
		return
	end
	call("PED::CLEAR_PED_BLOOD_DAMAGE", "h->", h)
	note("Cleaned the person at your crosshair")
end

-------------------------------------------------------------------------------------------------
-- The menu: actions, the menu key
-------------------------------------------------------------------------------------------------
M.actions = {} :: { () -> () }
M.page = nil :: any -- the in-game menu (ui_kit page)
M.sub = nil :: any -- a box opened from the menu (more info, typing a name, a question); the menu waits
M.no_reopen = false
M.key_row = nil :: any
-- the rows the page really shows (the kit copies every row it is given): { spec, row } for rows
-- showing a setting, { id, row } for info rows
M.menu_rows = {} :: { { any } }
M.info_rows = {} :: { { any } }
M.specs = {} :: { { any } } -- each tab's row specs, in the page's order
M.save_tab = 0
-- the longer texts of More info (Space), by setting or "@" .. label
--@MORE@
M.MORE = {
	["@Arm pushes"] = "Seizures, the head reflex and crawling move arms and legs with small pushes. 'working' means the pushes move the limbs here; 'some: shake' means some people tremble instead.",
	["@Brutal"] = "Brutal goes past the defaults: longer fights for life, more seizures, crawling and screaming, and more blood (harder on the PC). Loading a preset changes many settings; save yours first with Save as...",
	["@Defaults"] = "Every setting goes back to the mod's defaults: brutal and long-living, loud, light blood on the ground, heavy bodies. Your menu key, the menu look and your named saves are kept.",
	["@Finder"] = "'game list' means the game's own list of people nearby works. 'old finder' means it couldn't be read here, so the mod looks around you point by point instead (fine too, a bit slower).",
	["@Hidden health"] = "Hidden health keeps people alive while their wound plays out (stumbling, crawling, bleeding). This line says how much people got and if it worked.",
	["@In your hand"] = "The kind of gun you hold right now (pistol, SMG, rifle, shotgun, sniper or other gun). Its sliders below are the ones in use.",
	["@Kills"] = "Everyone you kill counts once, also people the mod wasn't watching. In brackets: how many of them died from a shot in the head.",
	["@Made by"] = "Agii's Euphoria is made by Agnar. Thanks for playing!",
	["@Menu key"] = "F1 opens this menu. To change it: highlight this row, press Enter, then press the key you want. Keys the menu itself uses (arrows, Enter, Space, Q, E, F) can't be picked.",
	["@Menu keys"] = "Up/Down: pick a row. Left/Right: change it. Enter: switch or press. Q/E: change tab. Space: more info (rows that have it). F1 or Backspace: close.",
	sn_on = "New in v7.5. A sniper headshot drops them where they stand, limp and silent. A body hit never throws anyone: it puts them down on the spot, gasping, or into a wall or car close behind them, where they slump and sit dying. A leg hit takes the leg for good, an arm hit drops the gun, a heart shot from far off freezes them a moment before they fold. Off: snipers work like the other guns.",
	sn_kill = "The heavy .50 (Fairview FF-50) always kills. The few who live through the rest are out cold, twitching, and many never wake up.",
	sn_nofly = "The mod gives a sniper hit no push of its own, and for a few seconds the body can't move faster than a slow step, and a killed body can't turn over backwards, whatever the game does. With Log hits on, vise.log says how fast each would have gone.",
	sn_wall = "Within Wall range, the way the shot went: they stumble back into it, hold themselves up a moment (a hand on it, the other on the wound), slide down and sit there dying, legs out. More shots jolt them against it; the third or a headshot ends it. Needs rays: vise.log says once if they work.",
	slump_s = "Give or take a quarter. Brutal sits longer and holds on longer before sliding down; Realistic is shorter. How long they hold themselves up first: Car lean min and max (Deaths tab).",
	["@Sniper"] = "Sniper headshots, and how many people slumped against a wall.",
	["@Reflex/crawl"] = "How many head reflexes have played, and how many people crawled away.",
	["@Save as..."] = "Opens a box to type a name (Enter saves, Esc cancels). Using a name again saves over it. Up to 12 saves. Each save shows below: highlight it, Enter loads it, F deletes it.",
	["@Share saves"] = "To share settings with a friend, close the game and run Share-Settings.bat (it comes with the mod). It writes one of your saves to a file, or adds a friend's file to your saves.",
	["@Test result"] = "What the damage test found: 'works', 'no effect' or 'unclear'. 'testing' means it still needs a few body shots on people.",
	bleed_trails = "Bleeding people leave small drops on the ground while they move: walking, staggering, crawling. Worse wounds drip more often; an artery drips about twice a second.",
	buckle_on = "After a second or later wound the knees can buckle: they dip, catch themselves, stagger to the side and then either go down or keep going. The weaker they are, the more likely they go down.",
	crawl_force = "How far each pull of a crawl drags the body. The mod adjusts it by itself; this slider makes every pull stronger or weaker on top.",
	crawl_on = "Experimental. People lying on the ground drag themselves away from you with their arms, leaving drops of blood behind if they bleed. The mod learns the right strength on the first few.",
	daze_on = "Hard hits to the head can concuss: they get up staggering, hold the side of their head now and then, scream and moan, fall over, and some keep fighting.",
	death_buffer = "Hidden health keeps people alive while their wound plays out: a shot person can stagger, crawl or bleed out instead of dying at once. Off: the game decides who dies. Higher keeps them alive through bigger hits.",
	downed_finish = "How often a body shot finishes off someone already on the ground. Headshots finish them 2.5 times as often; arm and leg shots spare them if Limb hit spares is on.",
	drip_kind = "Small uses the game's small blood marks (experimental). If you don't see any drops, pick Pool: small pools instead.",
	enabled = "Off gives you the normal game back right away; everyone the mod is busy with is let go. Your settings stay. Ctrl+Shift+R works in game too, without the menu.",
	fall_on = "New in v7.3. A fall hurts, the higher the worse: broken bones, crying on the ground until they pass out, or out cold at once. Nobody dies on impact; some wake up screaming and die slowly. Water is safe.",
	fight_on = "Fist fights last longer and every punch gets a reaction: heads snap back, people stagger, get rocked, fall, cough blood, give up or come back for more.",
	fist_ko = "With this on, fists never kill: a beating that would kill knocks them out instead, and they stay out longer the more you hit them.",
	guard_on = "Experimental test. On the first shots the mod tries the game's own damage settings on some people and compares, then writes in vise.log if they work. It changes nothing you would notice.",
	guns_anywhere = "Experimental. Some places, like nightclubs, put your weapons away and won't let you pick one. With this on, the mod switches the game's weapon choice back on whenever the game switches it off, and writes that into vise.log. Some places also stop guns deeper inside the game, where a script can't reach: there this does nothing.",
	guns_on = "Each kind of gun hits in its own way: a pistol is weaker, a sniper rifle much stronger. The sliders below change headshots, body damage, knockdowns and bleeding per gun. 100% is the mod's normal.",
	head_instant = "The chance a headshot kills on the spot. The gun in your hand changes it: a sniper's Headshot slider at 250% makes it 2.5 times as likely, a pistol at 80% a bit less.",
	head_mult_on = "Experimental. Lowers the game's own headshot damage so a burst of bullets doesn't always kill before the mod can react. Leave it off if headshots already behave the way you like.",
	head_reflex = "When a bullet hits the head, the nerves still fire: the hands snap up to protect the head and the knees jerk up, once, then the body goes limp. It also happens on people who just died. 50% is about every other head hit.",
	head_survive = "With this on, a headshot doesn't always kill. Some people live a while: they stand dazed holding their head, stumble off, seize or lie there crying. The Guns tab sets how deadly each gun's headshots are.",
	kill_allies = "People in your group, like a partner who follows you, keep their protection unless this is on too. With it on, they can be hurt and die like anyone else.",
	kill_anyone = "New in v7.3.2. The game keeps some people from dying: staff in clubs and shops, people a story needs. Shots, fists and fire don't hurt them, even when they burn. With this on, the mod takes that protection off everyone it watches near you, and again every second (the game can put it back), so they are hurt and die like anyone else. If someone still loses no health when you shoot them, vise.log says so: the game protects them in a way a script can't change. Careful: a person a mission needs can die, and the mission may fail.",
	ko_fist_min = "A knockout takes between this many and Punches max head punches (body punches count a little). Fewer means short fights; more means long brawls.",
	log_hits = "Writes each hit (body part, damage, what happened) into vise.log in the game folder. Turn it on when something looks wrong and send the log with your report.",
	menu_pause = "The world slows almost to a stop while the menu (or a box from it) is open, so nobody dies or runs off while you change things. It goes back to normal when you close it.",
	nearby_on = "The mod watches everyone near you (up to 45 m) before you shoot, so they already have their hidden health and the very first shot gets a full reaction. Off: only people you aim at or hit are watched.",
	ot_bleed = "Other guns: how much its wounds bleed: higher means faster bleeding, more drops on the ground, and bleeding out sooner.",
	ot_body = "Other guns: how much damage its bullets do to the body, arms and legs, on top of Body shot damage (Shots tab). Higher means fewer shots to bring someone down.",
	ot_down = "Other guns: how likely a hit knocks someone down (body or leg) or makes their knees buckle. Higher means more people drop after a hit.",
	ot_head = "Other guns: how deadly its headshots are. The mod's Instant death chance (Shots tab) is multiplied by this: 200% makes a headshot twice as likely to kill at once, 50% half as likely.",
	overkill_damage = "Hits bigger than this always kill at once, the way a shotgun blast up close or a sniper round would. Lower it for more instant deaths.",
	pad_open = "New in v7.3.3. Hold R1 (RB on an Xbox pad), and L1 (LB) too if you picked R1 + L1 + Up, then press Up on the d-pad: this menu opens. B closes it. Other mods can use R1 + Up too: one opens its own menu on it and keeps the d-pad from the game while that menu is open, so this menu never sees the Up. Then use the key.",
	pi_bleed = "Pistol: how much its wounds bleed: higher means faster bleeding, more drops on the ground, and bleeding out sooner.",
	pi_body = "Pistol: how much damage its bullets do to the body, arms and legs, on top of Body shot damage (Shots tab). Higher means fewer shots to bring someone down.",
	pi_down = "Pistol: how likely a hit knocks someone down (body or leg) or makes their knees buckle. Higher means more people drop after a hit.",
	pi_head = "Pistol: how deadly its headshots are. The mod's Instant death chance (Shots tab) is multiplied by this: 200% makes a headshot twice as likely to kill at once, 50% half as likely.",
	posture_chance = "A badly hurt brain can make an unconscious body stiffen, arms raised in front of the chest. This sets how often that happens before any seizure.",
	reflex_force = "How hard the hands and legs move in a head reflex. The mod learns the right strength on the first few; raise it if you hardly see it, lower it if limbs fly around.",
	revive_on = "Experimental. When the game kills someone outright with your shot, the mod can bring them back a moment later: they lie there, then get back up dazed, holding their head or dying on their feet.",
	ri_bleed = "Rifle: how much its wounds bleed: higher means faster bleeding, more drops on the ground, and bleeding out sooner.",
	ri_body = "Rifle: how much damage its bullets do to the body, arms and legs, on top of Body shot damage (Shots tab). Higher means fewer shots to bring someone down.",
	ri_down = "Rifle: how likely a hit knocks someone down (body or leg) or makes their knees buckle. Higher means more people drop after a hit.",
	ri_head = "Rifle: how deadly its headshots are. The mod's Instant death chance (Shots tab) is multiplied by this: 200% makes a headshot twice as likely to kill at once, 50% half as likely.",
	seizure_chance = "Out cold, they may seize: legs stiff and straight, arms slowly rising and reaching out while they shake, grunting and gasping, then it fades out.",
	sg_bleed = "Shotgun: how much its wounds bleed: higher means faster bleeding, more drops on the ground, and bleeding out sooner.",
	sg_body = "Shotgun: how much damage its bullets do to the body, arms and legs, on top of Body shot damage (Shots tab). Higher means fewer shots to bring someone down.",
	sg_down = "Shotgun: how likely a hit knocks someone down (body or leg) or makes their knees buckle. Higher means more people drop after a hit.",
	sg_head = "Shotgun: how deadly its headshots are. The mod's Instant death chance (Shots tab) is multiplied by this: 200% makes a headshot twice as likely to kill at once, 50% half as likely.",
	sm_bleed = "SMG: how much its wounds bleed: higher means faster bleeding, more drops on the ground, and bleeding out sooner.",
	sm_body = "SMG: how much damage its bullets do to the body, arms and legs, on top of Body shot damage (Shots tab). Higher means fewer shots to bring someone down.",
	sm_down = "SMG: how likely a hit knocks someone down (body or leg) or makes their knees buckle. Higher means more people drop after a hit.",
	sm_head = "SMG: how deadly its headshots are. The mod's Instant death chance (Shots tab) is multiplied by this: 200% makes a headshot twice as likely to kill at once, 50% half as likely.",
	sn_bleed = "Sniper: how much its wounds bleed: higher means faster bleeding, more drops on the ground, and bleeding out sooner.",
	sn_body = "Sniper: how much damage its bullets do to the body, arms and legs, on top of Body shot damage (Shots tab). Higher means fewer shots to bring someone down.",
	spine_chance = "The chance that a shot in the back, on the spine, paralyses the legs. Back shots that miss the spine do it far less often.",
	spine_on = "A bullet in the spine paralyses the legs: they drop at once and can't stand up again while you are near. They can still move their arms, cry and crawl.",
	sucker_chance = "Hit someone in the head who isn't fighting you yet: with this chance that first punch drops them out cold. From behind it is 1.5 times as likely.",
	survive_chance = "A shot that takes all their health: with this chance they go down alive (lying there, crying, maybe crawling) instead of dying at once.",
	test_kind = "Every reaction of the mod can be played on demand. Pick one here, aim at a person and press Run test, or press Ctrl+Shift+T in game without opening the menu.",
	trail_max = "Each bleeding person leaves at most this many drops. Drops never land on top of each other and only so many lie around one place, so the game stays smooth where people bled.",
	vise_menu = "New in v7.3.3, and back from v6: VISE's overlay (VISE's own key opens it: Insert as standard) shows an Agii's Euphoria window with every setting, tab by tab, in sections that fold, with a ? beside each setting for its text. Its own Window tab sets how big it opens. The game keeps running while it is open, so you can change something and watch what it does. Changes save like here, and this menu shows them the next time it opens.",
	w_shock = "Frozen in shock: they stand still, a hand pressed on the wound, staring at it, screaming for help or in pain, until the knees give out.",
	wound_on = "Each wound makes people weaker: they limp, aim and shoot worse, and slow down. Too many wounds and they give out: down on the ground or passed out.",
} :: { [string]: string }
--@END@
M.capturing = false
M.in_kb = false
M.capture_armed = false -- every key let go since the change started
M.capture_until = 0.0
M.key_was_down = false
M.open = false
M.paused = false
M.next_pause = 0.0
M.next_info = 0.0
M.was_enabled = cfg.enabled
M.was_kill_anyone = cfg.kill_anyone
M.announced = false
M.peak = 0
M.pictures_applied = nil :: boolean?
M.orig_texture_set = nil :: any
M.orig_parts = {} :: { [string]: any }
-- never read while picking a key: mouse buttons 1-3, Shift, Ctrl, Alt, Windows keys
M.SKIP_VK = set_of({ 0x01, 0x02, 0x03, 0x04, 0x07, 0x10, 0x11, 0x12, 0x5B, 0x5C, 0x5D, 0xA0, 0xA1, 0xA2, 0xA3,
	0xA4, 0xA5, 0xFF })
-- keys the menu itself uses
M.MENU_VK = set_of({ 0x08, 0x0D, 0x20, 0x25, 0x26, 0x27, 0x28, 0x45, 0x46, 0x51 })

-- Menu actions run on the next tick (natives can only be called there).
function M.queue(fn: () -> ())
	if #M.actions < 8 then
		table.insert(M.actions, fn)
	end
end

function M.run_actions()
	while #M.actions > 0 do
		local fn = table.remove(M.actions, 1)
		local ok, err = pcall(fn)
		if not ok then
			log("menu action failed: " .. tostring(err))
		end
	end
end

function M.first_key_down(): number?
	for vk = 0x05, 0xFE do
		if not M.SKIP_VK[vk] and key_is_down(vk) then
			return vk
		end
	end
	return nil
end

function M.open_page()
	if M.page ~= nil and UI ~= nil then
		M.page:open()
	end
end

function M.close_page()
	if M.page ~= nil and UI ~= nil and UI.is_open(M.page) then
		M.page:close()
	end
end

-- Changing the menu key: the menu closes, the next key pressed is the new one.
function M.start_capture()
	M.close_page()
	M.capturing = true
	M.capture_armed = false
	M.capture_until = S.real + 10
end

function M.update_capture()
	if S.real > M.capture_until then
		M.capturing = false
		note("Menu key unchanged: " .. vk_name(cfg.menu_vk))
		M.open_page()
		return
	end
	local vk = M.first_key_down()
	if not M.capture_armed then
		M.capture_armed = vk == nil
		return
	end
	if vk == nil then
		return
	end
	if vk == 0x1B then
		M.capturing = false
		note("Menu key unchanged: " .. vk_name(cfg.menu_vk))
	elseif M.MENU_VK[vk] then
		M.capture_armed = false -- pick again once it's let go
		note(vk_name(vk) .. " moves around the menu; pick another key")
		return
	else
		M.capturing = false
		cfg.menu_vk = vk
		pending_save = true
		note("Menu key is now " .. vk_name(vk))
	end
	M.key_was_down = true -- this press doesn't also open/close the menu
	if M.key_row ~= nil then
		M.key_row.badge = vk_name(cfg.menu_vk)
	end
	M.open_page()
end

function M.toggle()
	if M.sub ~= nil and UI ~= nil and UI.is_open(M.sub) then
		-- a box from the menu is open: the menu key closes it (and the menu stays closed)
		M.no_reopen = true
		pcall(UI.unfocus, M.sub)
		M.no_reopen = false
		M.sub = nil
		return
	end
	if M.page ~= nil and UI ~= nil then
		UI.toggle_open(M.page)
	else
		note("The menu didn't load; see vise.log")
	end
end

-- More info: a box with the longer text (the menu closes meanwhile: the game draws only so much)
function M.show_more(title: string, body: string)
	if UI == nil then
		return
	end
	M.close_page()
	M.sub = UI.alert({ title = title, body = body, hints = { { "A", "OK" }, { "B", "Back" } },
		on_close = function()
			M.sub = nil
			if not M.no_reopen then
				M.queue(M.open_page)
			end
		end })
end

-- a yes/no question; fn(yes) runs on the next tick, then the menu comes back
function M.ask(title: string, body: string, fn: (boolean) -> ())
	if UI == nil then
		return
	end
	M.close_page()
	M.sub = UI.confirm(title, body, function(yes)
		M.sub = nil
		local reopen = not M.no_reopen
		M.queue(function()
			fn(yes)
			if reopen then
				M.open_page()
			end
		end)
	end)
end

-------------------------------------------------------------------------------------------------
-- The menu rows. Labels stay short: every letter is one of the few hundred pieces the game draws a
-- frame.
-------------------------------------------------------------------------------------------------
function M.info_text(id: string): string
	local st = S.stats
	if id == "watch" then
		return tostring(S.count)
	elseif id == "kills" then
		return string.format("%d (%d head)", st.kills, st.head_kills)
	elseif id == "alive" then
		return string.format("%d hurt, %d up", st.survivors + st.spine + st.crits + st.legs, st.recovered)
	elseif id == "kos" then
		return string.format("%d (%d seizing)", st.kos, st.seizures)
	elseif id == "dazes" then
		return tostring(st.dazes)
	elseif id == "panics" then
		return string.format("%d ran, %d frozen", st.panics, st.frozen)
	elseif id == "fights" then
		return string.format("%d rocked, %d sucker", st.rocked, st.suckers)
	elseif id == "wounded" then
		return string.format("%d gave out, %d buckled", st.wounded, st.buckles)
	elseif id == "falls" then
		return string.format("%d hurt, %d broken", st.falls, st.broke)
	elseif id == "moves" then
		return string.format("%d reflex, %d crawl", st.reflexes, st.crawls)
	elseif id == "snipe" then
		return string.format("%d head, %d wall", st.snipe, st.wall)
	elseif id == "last" then
		return string.sub(S.last_event, 1, 26)
	elseif id == "buffer" then
		return string.sub(S.buffer_note, 1, 22)
	elseif id == "force" then
		return S.force_note
	elseif id == "weapon" then
		return string.format("%s 0x%08X", S.weapon_cls, S.weapon)
	elseif id == "gun" then
		return if S.weapon_cls == "gun" and S.gun ~= nil then GUN_NAMES[S.gun] else "no gun"
	elseif id == "finder" then
		return if not cfg.nearby_on then "off" elseif Scan.nb_layout ~= nil then "game list"
			elseif Scan.nb_off then "old finder" else "testing"
	elseif id == "guard" then
		return if not cfg.guard_on then "off" else Wp.note
	elseif id == "credit" then
		return "Agnar"
	elseif id == "version" then
		return VERSION
	elseif id == "onoff" then
		return "Ctrl+Shift+R"
	elseif id == "testkey" then
		return "Ctrl+Shift+T"
	elseif id == "keys" then
		return "Arrows Enter Q/E"
	elseif id == "file" then
		return "agiis_euphoria.json"
	elseif id == "share" then
		return "Share-Settings.bat"
	end
	return ""
end

function M.export_to_log()
	local s = serialize()
	log("settings (" .. #s .. " chars), file scripts\\.data\\agiis_euphoria.json:")
	local i = 1
	while i <= #s do
		vise.log(TAG .. "  " .. string.sub(s, i, i + 199))
		i += 200
	end
end

function M.after_load(msg: string)
	pending_save = true
	M.sync_rows()
	note(msg)
end

function M.load_defaults()
	local function go()
		apply_values(DEFAULTS)
		M.after_load("Defaults loaded")
	end
	if UI ~= nil and M.page ~= nil and UI.is_open(M.page) then
		M.ask("Load defaults", "Put every setting back to the mod's defaults? Your menu key and your saves stay.",
			function(yes)
				if yes then
					go()
				end
			end)
	else
		go()
	end
end

function M.load_preset(i: number)
	apply_values(DEFAULTS)
	apply_values(PRESETS[i].values)
	M.after_load("Loaded " .. PRESETS[i].name)
end

-------------------------------------------------------------------------------------------------
-- Named saves: "Save as..." asks for a name (type it on the keyboard), each save is a row in the
-- Save tab (Enter loads it, F deletes it). Stored as "save:<name>", the names in "save_names".
-- Share-Settings.bat copies them to and from files, to share with friends.
-------------------------------------------------------------------------------------------------
Sv.names = {} :: { string }

function Sv.read()
	table.clear(Sv.names)
	local s = vise.storage.get("save_names")
	if type(s) == "string" then
		for name in string.gmatch(s, "[^|]+") do
			if #Sv.names < K.MAX_SAVES and Sv.index(name) == nil then
				table.insert(Sv.names, name)
			end
		end
	end
end

function Sv.write()
	vise.storage.set("save_names", table.concat(Sv.names, "|"))
end

-- the name as stored: no characters the file uses, no spaces around it, 20 letters at most
function Sv.clean(name: string): string
	name = string.gsub(name, "[|=;#%c]", "")
	name = string.match(name, "^%s*(.-)%s*$") or ""
	return string.sub(name, 1, 20)
end

function Sv.index(name: string): number?
	local low = string.lower(name)
	for i, n in Sv.names do
		if string.lower(n) == low then
			return i
		end
	end
	return nil
end

function Sv.save(text: string)
	local name = Sv.clean(text)
	if name == "" then
		note("Not saved: the name was empty")
		return
	end
	local i = Sv.index(name)
	if i == nil and #Sv.names >= K.MAX_SAVES then
		note(string.format("Not saved: %d saves at most, delete one first", K.MAX_SAVES))
		return
	end
	if i ~= nil then
		name = Sv.names[i] -- the same name again: saved over it
	end
	local data = serialize()
	local ok = pcall(vise.storage.set, "save:" .. name, data)
	if not ok or vise.storage.get("save:" .. name) ~= data then
		note("Not saved: VISE storage is full or read-only")
		return
	end
	if i == nil then
		table.insert(Sv.names, name)
	end
	Sv.write()
	M.rows_changed()
	note("Saved as \"" .. name .. "\"")
end

function Sv.load(name: string)
	local saved = vise.storage.get("save:" .. name)
	if type(saved) ~= "string" or saved == "" then
		note("\"" .. name .. "\" is empty")
		return
	end
	local n = deserialize(saved)
	M.after_load(string.format("Loaded \"%s\" (%d settings)", name, n))
end

function Sv.delete(name: string)
	local i = Sv.index(name)
	if i == nil then
		return
	end
	table.remove(Sv.names, i)
	pcall(vise.storage.remove, "save:" .. name)
	Sv.write()
	M.rows_changed()
	note("Deleted \"" .. name .. "\"")
end

-- v6's three slots become saves named Slot 1, Slot 2, Slot 3
function Sv.migrate()
	Sv.read()
	local moved = false
	for n = 1, 3 do
		local old = vise.storage.get("slot" .. n)
		if type(old) == "string" and old ~= "" then
			local name = "Slot " .. n
			if Sv.index(name) == nil and #Sv.names < K.MAX_SAVES then
				table.insert(Sv.names, name)
				vise.storage.set("save:" .. name, old)
			end
			moved = true
		end
		if old ~= nil then
			pcall(vise.storage.remove, "slot" .. n)
		end
	end
	if moved then
		Sv.write()
		log("saves: v6's slots are now saves named Slot 1-3")
	end
end
local okm, errm = pcall(Sv.migrate)
if not okm then
	log("saves: reading them failed: " .. tostring(errm))
end

-- "Save as...": the menu closes, a box to type the name opens (Enter saves, Esc cancels)
function M.ask_name()
	if UI == nil or type(UI.keyboard) ~= "function" then
		Sv.save(string.format("Save %d", #Sv.names + 1))
		return
	end
	M.close_page()
	M.in_kb = true
	local kb = UI.keyboard({ title = "Name this save", value = "", max = 20,
		on_done = function(text: string)
			M.in_kb = false
			M.sub = nil
			M.queue(function()
				Sv.save(text)
				M.open_page()
			end)
		end,
		on_cancel = function()
			M.in_kb = false
			M.sub = nil
			if not M.no_reopen then
				M.queue(M.open_page)
			end
		end })
	M.sub = kb
	kb:open()
end

function M.ask_delete(name: string)
	M.ask("Delete save", "Delete \"" .. name .. "\"? This can't be undone.", function(yes)
		if yes then
			Sv.delete(name)
		end
	end)
end

-- row specs: header, info, toggle, slider, percent, choice, action
local function Hd(label: string): { [string]: any }
	return { k = "h", label = label }
end
local function In(id: string, label: string): { [string]: any }
	return { k = "i", id = id, label = label }
end
local function Tg(key: string, label: string, desc: string?): { [string]: any }
	return { k = "t", key = key, label = label, desc = desc }
end
local function Sl(key: string, label: string, lo: number, hi: number, step: number, fmt: string, desc: string?,
	scale: number?): { [string]: any }
	return { k = "s", key = key, label = label, lo = lo, hi = hi, step = step, fmt = fmt, desc = desc, scale = scale or 1 }
end
local function Pc(key: string, label: string, desc: string?): { [string]: any } -- a chance, in percent
	return Sl(key, label, 0, 100, 5, "%.0f%%", desc, 100)
end
local function Wt(key: string, label: string, desc: string?): { [string]: any } -- a weight
	return Sl(key, label, 0, 10, 0.5, "%.1f", desc)
end
local function Sec(key: string, label: string, lo: number, hi: number, step: number, desc: string?): { [string]: any }
	return Sl(key, label, lo, hi, step, if step < 1 then "%.1f s" else "%.0f s", desc)
end
local function Ch(key: string, label: string, options: { string }, values: { number }?, desc: string?): { [string]: any }
	return { k = "c", key = key, label = label, options = options, values = values, desc = desc }
end
local function Ac(label: string, fn: () -> (), desc: string?): { [string]: any }
	return { k = "a", label = label, fn = fn, desc = desc }
end
local function Snd(key: string, label: string, desc: string?): { [string]: any }
	return Sl(key, label, 0, 99, 1, "%.0f", desc)
end

local key_spec = Ac("Menu key", M.start_capture, "The key that opens this menu. Press Enter, then the key you want. Esc keeps the old one.")
key_spec.key_row = true

local TABS: { { any } } = {
	{ "Main", {
		Tg("enabled", "Mod on", "Turns the whole mod on or off. Ctrl+Shift+R does the same.\n**On:** the mod works.\n**Off:** the normal game."),
		key_spec,
		Ch("pad_open", "Pad buttons", { "Off", "R1 + L1 + Up", "R1 + Up" }, nil, "Controller buttons that open this menu. B closes it.\n**R1 + L1 + Up:** hold both, press Up.\n**R1 + Up:** quicker; other mods may use it too."),
		Tg("vise_menu", "In VISE menu", "These settings in VISE's overlay too (Insert): the game runs on behind it.\n**On:** change them as you watch.\n**Off:** only in this menu."),
		Tg("menu_pause", "Pause in menu", "Stops the world while this menu is open.\n**On:** nothing happens behind it.\n**Off:** the game runs on."),
		Tg("menu_pictures", "Game pictures", "Uses the game's own pictures in this menu.\n**On:** the game's look.\n**Off:** simple ones, steadier."),
		Hd("No limits"),
		Tg("kill_anyone", "Kill anyone", "People the game protects can be hurt and die: club staff too.\n**On:** anyone can die.\n**Off:** the game decides."),
		Tg("kill_allies", "Allies too", "Kill anyone also counts people at your side.\n**On:** they can die too.\n**Off:** they stay safe."),
		Tg("guns_anywhere", "Guns anywhere", "A try: keeps your weapon choice on where the game turns it off.\n**On:** it tries.\n**Off:** the game decides."),
		Hd("Test"),
		Ch("test_kind", "Test", Lab.TESTS, nil, "A reaction to try. Pick one, aim at someone, then press Run test (or Ctrl+Shift+T)."),
		Ac("Run test", function()
			M.close_page()
			S.test_requested = true
		end, "Closes the menu and plays the reaction picked above on the person you aim at."),
		Tg("log_hits", "Log hits", "Writes every hit and reaction into vise.log.\n**On:** for bug reports.\n**Off:** a short log."),
		Hd("Stats"),
		In("watch", "Watching"),
		In("kills", "Kills"),
		In("alive", "Survivors"),
		In("kos", "Knockouts"),
		In("dazes", "Concussions"),
		In("panics", "Panic/shock"),
		In("fights", "Fights"),
		In("wounded", "Wounded"),
		In("falls", "Falls"),
		In("moves", "Reflex/crawl"),
		In("snipe", "Sniper"),
		In("last", "Last"),
		In("buffer", "Hidden health"),
		In("force", "Arm pushes"),
		Hd("About"),
		In("credit", "Made by"),
		In("version", "Version"),
		In("onoff", "Mod on/off"),
		In("testkey", "Test key"),
		In("keys", "Menu keys"),
	} },
	{ "Shots", {
		Hd("Head"),
		Tg("head_survive", "Head survivors", "Can people live through a headshot?\n**On:** some live, badly hurt.\n**Off:** headshots kill."),
		Pc("head_instant", "Instant death", "How often a headshot kills on the spot.\n**Left:** most live.\n**Right:** most die at once."),
		Pc("head_fatal_chance", "Dies later", "How often a headshot survivor dies later.\n**Left:** most make it.\n**Right:** most die in the end."),
		Pc("head_reflex", "Head reflex", "Head hit: hands snap up, legs jerk, even on the dead.\n**Left:** never.\n**Right:** every hit."),
		Sl("reflex_force", "Reflex strength", 20, 300, 10, "%.0f%%", "How hard that head reflex is.\n**Left:** a small twitch.\n**Right:** a violent jerk.", 100),
		Wt("w_hs_stand", "Stand dazed", "Headshot survivor: stands dazed, a hand on the head.\n**Left:** never.\n**Right:** more often."),
		Wt("w_hs_seize", "Drop and seize", "Headshot survivor: drops and has a seizure.\n**Left:** never.\n**Right:** more often."),
		Wt("w_hs_stumble", "Stumble off", "Headshot survivor: stumbles away, brain-damaged.\n**Left:** never.\n**Right:** more often."),
		Wt("w_hs_down", "Down, crying", "Headshot survivor: lies on the ground, crying.\n**Left:** never.\n**Right:** more often."),
		Sec("head_min_s", "Hold on min", 1, 30, 0.5, "Shortest time a headshot survivor stays up.\n**Left:** drops sooner.\n**Right:** up longer."),
		Sec("head_max_s", "Hold on max", 1, 30, 0.5, "Longest time a headshot survivor stays up.\n**Left:** drops sooner.\n**Right:** up longer."),
		Tg("head_stumble", "Sway, stumble", "Headshot survivors on their feet sway and stumble.\n**On:** they stagger.\n**Off:** they stand firm."),
		Tg("head_mult_on", "Headshot damage cut", "Experimental. Less head damage: bursts kill less.\n**On:** more live.\n**Off:** game damage."),
		Tg("revive_on", "Revive catch", "Experimental. Some killed outright get back up.\n**On:** more live.\n**Off:** game deaths."),
		Hd("Damage"),
		Pc("gun_damage", "Body shot damage", "Bullet damage to the body. 100% is normal.\n**Left:** more shots to kill.\n**Right:** normal."),
		Pc("limb_damage", "Arm/leg damage", "Bullet damage to arms and legs. 100% is normal.\n**Left:** less.\n**Right:** normal."),
		Pc("survive_chance", "Live on, down", "Deadly body shot: chance they drop alive first.\n**Left:** most die.\n**Right:** most go down."),
		Pc("crit_fatal", "Down: dies later", "How often someone down from a deadly shot dies there.\n**Left:** most live.\n**Right:** most die."),
		Sec("crit_min_s", "Down min", 5, 180, 5, "Shortest time down after a deadly shot.\n**Left:** shorter.\n**Right:** longer."),
		Sec("crit_max_s", "Down max", 5, 180, 5, "Longest time down after a deadly shot.\n**Left:** shorter.\n**Right:** longer."),
		Sl("overkill_damage", "Instant death >", 200, 5000, 100, "%.0f", "A hit over this kills at once (shotgun up close).\n**Left:** more instant kills.\n**Right:** fewer."),
		Hd("Spine"),
		Tg("spine_on", "Spine paralysis", "A bullet in the spine: the legs go dead, they drop and can't stand.\n**On:** yes.\n**Off:** no spine hits."),
		Pc("spine_chance", "From behind", "How often a shot in the back hits the spine.\n**Left:** rarely.\n**Right:** most back shots."),
		Pc("spine_front_chance", "From the front", "How often a shot from the front hits the spine.\n**Left:** never.\n**Right:** often."),
		Sec("spine_min_s", "Alive min", 5, 180, 5, "Shortest time a paralysed person lies there.\n**Left:** shorter.\n**Right:** longer."),
		Sec("spine_max_s", "Alive max", 5, 180, 5, "Longest time a paralysed person lies there.\n**Left:** shorter.\n**Right:** longer."),
		Pc("spine_fatal", "Dies in the end", "How often a paralysed person dies in the end.\n**Left:** most live.\n**Right:** most die."),
		Hd("Badly wounded"),
		Tg("wound_on", "Badly wounded", "Every wound weakens them: they limp, aim worse, slow down.\n**On:** wounds add up.\n**Off:** they don't."),
		Pc("wound_down_at", "Gives out at", "Health left when a badly wounded person gives out.\n**Left:** they fight on.\n**Right:** they drop sooner."),
		Pc("wound_pass_out", "Passes out", "When they give out: how often they pass out.\n**Left:** awake on the ground.\n**Right:** out cold."),
		Pc("wound_fatal", "Dies of it", "How often someone who gave out dies of the wounds.\n**Left:** most live.\n**Right:** most die."),
		Sl("exert", "Running bleeds", 100, 300, 10, "%.0f%%", "Running and fighting make wounds bleed faster.\n**Left:** no faster.\n**Right:** 3 times faster.", 100),
		Tg("buckle_on", "Knees buckle", "Shot again and again: the knees buckle, they stagger, then fall or go on.\n**On:** yes.\n**Off:** no."),
		Pc("buckle_chance", "Buckle chance", "How often a second or later wound makes the knees buckle.\n**Left:** never.\n**Right:** often."),
		Hd("Legs"),
		Tg("leg_on", "Leg wounds", "Leg shots can bring people down.\n**On:** they drop or limp.\n**Off:** like a body shot."),
		Pc("leg_drop_chance", "Light wound drops", "How often a light leg wound drops them for a while.\n**Left:** they stay up.\n**Right:** most drop."),
		Tg("leg_stumble", "Runners trip", "Someone running when shot in the leg trips and falls.\n**On:** they trip.\n**Off:** they run on."),
		Sec("leg_live_min_s", "Fatal min", 2, 60, 1, "Deadly leg wound: shortest time alive on the ground.\n**Left:** die sooner.\n**Right:** live longer."),
		Sec("leg_live_max_s", "Fatal max", 2, 60, 1, "Deadly leg wound: longest time alive on the ground.\n**Left:** die sooner.\n**Right:** live longer."),
		Sec("leg_down_min_s", "Light min", 2, 60, 1, "Light leg wound: shortest time on the ground.\n**Left:** shorter.\n**Right:** longer."),
		Sec("leg_down_max_s", "Light max", 2, 60, 1, "Light leg wound: longest time on the ground.\n**Left:** shorter.\n**Right:** longer."),
		Pc("recover_chance", "Light: gets up", "How often someone down from a light wound gets up.\n**Left:** most die there.\n**Right:** most get up."),
		Hd("Arms, body"),
		Pc("disarm_chance", "Arm hit disarms", "How often a shot in the arm makes them drop their gun.\n**Left:** they hold on.\n**Right:** most drop it."),
		Pc("body_drop_chance", "Body hit drops", "How often a body shot that won't kill drops them a while.\n**Left:** they stay up.\n**Right:** most drop."),
		Hd("On the ground"),
		Tg("downed_writhe", "Struggle", "People on the ground twitch and struggle.\n**On:** they writhe.\n**Off:** they lie still."),
		Pc("reach_chance", "Reach out", "How often someone on the ground reaches out to you.\n**Left:** never.\n**Right:** often."),
		Tg("crawl_on", "Crawl away", "Experimental. People on the ground drag themselves away from you.\n**On:** they crawl.\n**Off:** they don't."),
		Pc("crawl_chance", "Crawl chance", "How many people on the ground try to crawl away.\n**Left:** nobody.\n**Right:** most of them."),
		Sl("crawl_force", "Crawl strength", 20, 300, 10, "%.0f%%", "How far each pull drags them.\n**Left:** short, slow pulls.\n**Right:** long, fast pulls.", 100),
		Tg("downed_drop_gun", "Drop the gun", "People who go down drop their gun.\n**On:** it falls.\n**Off:** they keep it."),
		Tg("downed_limb_survive", "Limb hit spares", "An arm or leg shot won't finish someone on the ground.\n**On:** spared.\n**Off:** it can kill."),
		Pc("downed_finish", "Shot again: dies", "How often a body shot finishes someone on the ground.\n**Left:** they hang on.\n**Right:** it kills."),
		Tg("look_at_player", "Look at you", "Hurt people turn their head to look at you.\n**On:** they watch you.\n**Off:** they don't."),
		Pc("beg_chance", "Beg after", "How often someone who gets back up begs, hands up.\n**Left:** never.\n**Right:** most beg."),
	} },
	{ "Guns", {
		Tg("guns_on", "Gun settings", "Each kind of gun hits in its own way, set below.\n**On:** per gun.\n**Off:** all guns the same."),
		In("gun", "In your hand"),
		Hd("Pistol"),
		Sl("pi_head", "Headshot", 0, 300, 10, "%.0f%%", "Pistol: how deadly a headshot is. 100% is normal.\n**Left:** more live.\n**Right:** more die.", 100),
		Sl("pi_body", "Body damage", 0, 300, 10, "%.0f%%", "Pistol: bullet damage to the body. 100% is normal.\n**Left:** more shots.\n**Right:** fewer shots.", 100),
		Sl("pi_down", "Knockdown", 0, 300, 10, "%.0f%%", "Pistol: how often a hit knocks them down.\n**Left:** they stay up.\n**Right:** they drop.", 100),
		Sl("pi_bleed", "Bleeding", 0, 300, 10, "%.0f%%", "Pistol: how much its wounds bleed.\n**Left:** less.\n**Right:** more.", 100),
		Hd("SMG"),
		Sl("sm_head", "Headshot", 0, 300, 10, "%.0f%%", "SMG: how deadly a headshot is. 100% is normal.\n**Left:** more live.\n**Right:** more die.", 100),
		Sl("sm_body", "Body damage", 0, 300, 10, "%.0f%%", "SMG: bullet damage to the body. 100% is normal.\n**Left:** more shots.\n**Right:** fewer shots.", 100),
		Sl("sm_down", "Knockdown", 0, 300, 10, "%.0f%%", "SMG: how often a hit knocks them down.\n**Left:** they stay up.\n**Right:** they drop.", 100),
		Sl("sm_bleed", "Bleeding", 0, 300, 10, "%.0f%%", "SMG: how much its wounds bleed.\n**Left:** less.\n**Right:** more.", 100),
		Hd("Rifle"),
		Sl("ri_head", "Headshot", 0, 300, 10, "%.0f%%", "Rifle: how deadly a headshot is. 100% is normal.\n**Left:** more live.\n**Right:** more die.", 100),
		Sl("ri_body", "Body damage", 0, 300, 10, "%.0f%%", "Rifle: bullet damage to the body. 100% is normal.\n**Left:** more shots.\n**Right:** fewer shots.", 100),
		Sl("ri_down", "Knockdown", 0, 300, 10, "%.0f%%", "Rifle: how often a hit knocks them down.\n**Left:** they stay up.\n**Right:** they drop.", 100),
		Sl("ri_bleed", "Bleeding", 0, 300, 10, "%.0f%%", "Rifle: how much its wounds bleed.\n**Left:** less.\n**Right:** more.", 100),
		Hd("Shotgun"),
		Sl("sg_head", "Headshot", 0, 300, 10, "%.0f%%", "Shotgun: how deadly a headshot is. 100% is normal.\n**Left:** more live.\n**Right:** more die.", 100),
		Sl("sg_body", "Body damage", 0, 300, 10, "%.0f%%", "Shotgun: bullet damage to the body. 100% is normal.\n**Left:** more shots.\n**Right:** fewer shots.", 100),
		Sl("sg_down", "Knockdown", 0, 300, 10, "%.0f%%", "Shotgun: how often a hit knocks them down.\n**Left:** they stay up.\n**Right:** they drop.", 100),
		Sl("sg_bleed", "Bleeding", 0, 300, 10, "%.0f%%", "Shotgun: how much its wounds bleed.\n**Left:** less.\n**Right:** more.", 100),
		Hd("Sniper"),
		Tg("sn_on", "Sniper wounds", "Snipers wound and kill their own way.\n**On:** sniper wounds.\n**Off:** like the other guns."),
		Pc("sn_kill", "Headshot kills", "How often a sniper headshot kills on the spot.\n**Left:** some live, out cold.\n**Right:** all drop dead."),
		Tg("sn_nofly", "No flying", "Sniper hits never throw people.\n**On:** they drop where they stand.\n**Off:** the game's own push."),
		Sl("sn_body", "Body damage", 0, 300, 10, "%.0f%%", "Sniper: bullet damage to the body. 100% is normal.\n**Left:** more shots.\n**Right:** fewer shots.", 100),
		Sl("sn_bleed", "Bleeding", 0, 300, 10, "%.0f%%", "Sniper: how much its wounds bleed.\n**Left:** less.\n**Right:** more.", 100),
		Pc("sn_wall", "Wall slump", "A body hit with a wall or car close behind: they slump against it.\n**Left:** never.\n**Right:** always."),
		Sl("sn_wall_r", "Wall range", 1, 4, 0.5, "%.1f m", "How close behind them the wall or car must be.\n**Left:** right behind.\n**Right:** up to 4 m."),
		Ch("sn_wall_all", "Slump from", { "Snipers", "All guns" }, nil, "Which guns make people slump against a wall.\n**All guns:** deadly hits from any gun too."),
		Sec("slump_s", "Sitting time", 10, 180, 5, "How long they sit against the wall dying.\n**Left:** short.\n**Right:** long."),
		Hd("Other guns"),
		Sl("ot_head", "Headshot", 0, 300, 10, "%.0f%%", "Other guns: how deadly a headshot is. 100% is normal.\n**Left:** more live.\n**Right:** more die.", 100),
		Sl("ot_body", "Body damage", 0, 300, 10, "%.0f%%", "Other guns: bullet damage to the body. 100% is normal.\n**Left:** more shots.\n**Right:** fewer shots.", 100),
		Sl("ot_down", "Knockdown", 0, 300, 10, "%.0f%%", "Other guns: how often a hit knocks them down.\n**Left:** they stay up.\n**Right:** they drop.", 100),
		Sl("ot_bleed", "Bleeding", 0, 300, 10, "%.0f%%", "Other guns: how much its wounds bleed.\n**Left:** less.\n**Right:** more.", 100),
		Hd("Finding people"),
		Tg("nearby_on", "Find everyone", "Watches everyone near you before you shoot.\n**On:** first shots react right.\n**Off:** only who you aim at."),
		In("finder", "Finder"),
		Hd("Game protection"),
		Tg("guard_on", "Damage test", "Experimental. Tests the game's own damage settings, writes it to vise.log.\n**On:** test.\n**Off:** no test."),
		In("guard", "Test result"),
	} },
	{ "Deaths", {
		Hd("Deadly body shot"),
		Wt("w_shock", "Shock", "A dying person freezes, a hand on the wound, staring at it.\n**Left:** never.\n**Right:** more often."),
		Wt("w_stagger", "Stagger", "A dying person staggers off slowly.\n**Left:** never.\n**Right:** more often."),
		Wt("w_reel", "Reel", "A dying person reels in a violent stumble.\n**Left:** never.\n**Right:** more often."),
		Wt("w_drop", "Drop", "A dying person drops straight down.\n**Left:** never.\n**Right:** more often."),
		Wt("w_down", "Down", "A dying person goes down alive, then dies.\n**Left:** never.\n**Right:** more often."),
		Pc("look_hand_chance", "Look at the blood", "How often a shot person looks at the blood on their hand.\n**Left:** never.\n**Right:** most do."),
		Hd("Car grab"),
		Pc("car_grab_chance", "Grab a car", "How often a dying person staggers to a car and leans on it.\n**Left:** never.\n**Right:** when one is near."),
		Sl("car_range", "Car range", 1.5, 8, 0.5, "%.1f m", "How close a car must be for a dying person to grab it.\n**Left:** right beside them.\n**Right:** up to 8 m."),
		Hd("Seconds"),
		Sec("shock_min_s", "Shock min", 0.5, 12, 0.25, "Shortest time a dying person stands frozen.\n**Left:** falls sooner.\n**Right:** stands longer."),
		Sec("shock_max_s", "Shock max", 0.5, 12, 0.25, "Longest time a dying person stands frozen.\n**Left:** falls sooner.\n**Right:** stands longer."),
		Pc("shock_steps_chance", "Shock: steps", "How often someone frozen takes a few steps first.\n**Left:** never.\n**Right:** most do."),
		Sec("stagger_min_s", "Stagger min", 0.5, 14, 0.25, "Shortest time a dying person staggers.\n**Left:** falls sooner.\n**Right:** staggers longer."),
		Sec("stagger_max_s", "Stagger max", 0.5, 14, 0.25, "Longest time a dying person staggers.\n**Left:** falls sooner.\n**Right:** staggers longer."),
		Sl("stagger_speed", "Stagger speed", 0.2, 1.2, 0.05, "%.2f", "How fast the dying and the rocked stagger.\n**Left:** a slow shuffle.\n**Right:** nearly a walk."),
		Sec("reel_min_s", "Reel min", 0.5, 10, 0.25, "Shortest time a dying person reels.\n**Left:** falls sooner.\n**Right:** reels longer."),
		Sec("reel_max_s", "Reel max", 0.5, 10, 0.25, "Longest time a dying person reels.\n**Left:** falls sooner.\n**Right:** reels longer."),
		Sec("lean_min_s", "Car lean min", 0.5, 10, 0.25, "Shortest time a dying person leans on a car or wall.\n**Left:** falls sooner.\n**Right:** leans longer."),
		Sec("lean_max_s", "Car lean max", 0.5, 10, 0.25, "Longest time a dying person leans on a car or wall.\n**Left:** falls sooner.\n**Right:** leans longer."),
	} },
	{ "Fights", {
		Tg("fight_on", "Better fist fights", "Longer fist fights; every punch gets a reaction.\n**On:** rough fights.\n**Off:** the game's."),
		Pc("fist_damage", "Punch damage", "Punch damage. 100% is normal.\n**Left:** longer fights.\n**Right:** shorter fights."),
		Sl("fist_head", "Head punches", 50, 300, 10, "%.0f%%", "Extra damage for punches to the head.\n**Left:** half.\n**Right:** 3 times.", 100),
		Pc("fist_body", "Body punches", "Damage of punches to the body.\n**Left:** none.\n**Right:** full."),
		Sl("body_hits_min", "Gut: punches min", 5, 120, 1, "%.0f", "Fewest body punches before they fold up, coughing blood.\n**Left:** sooner.\n**Right:** later."),
		Sl("body_hits_max", "Gut: punches max", 5, 120, 1, "%.0f", "Most body punches before they fold up, coughing blood.\n**Left:** sooner.\n**Right:** later."),
		Pc("blunt_damage", "Bat damage", "Bat, pipe and club damage. 100% is normal.\n**Left:** less.\n**Right:** normal."),
		Sl("blade_damage", "Knife damage", 20, 300, 10, "%.0f%%", "Knife damage. 100% is normal.\n**Left:** less.\n**Right:** 3 times.", 100),
		Tg("fight_stand", "Harder to floor", "Punches don't knock people over so easily.\n**On:** they stay up.\n**Off:** they fall a lot."),
		Pc("knockdown_chance", "Knockdown", "How often a punch knocks them down for a moment.\n**Left:** rarely.\n**Right:** often."),
		Pc("fight_back", "Fight back", "How often a hurt person gets up and fights you.\n**Left:** never.\n**Right:** the brave do."),
		In("weapon", "Weapon"),
		Hd("Fighters"),
		Tg("fight_types", "Fighter types", "People fight their own way: boxer, coward, drunk, hothead.\n**On:** they differ.\n**Off:** all alike."),
		Tg("stamina_on", "Stamina", "Punches wear them out: slower, they drop sooner.\n**On:** they tire.\n**Off:** no tiring."),
		Tg("punch_feel", "Feel the punch", "The head snaps back from a punch; big ones jolt the body.\n**On:** hits land hard.\n**Off:** the game's."),
		Tg("rocked_on", "Rocked", "A big punch can leave them on jelly legs, staggering.\n**On:** wobbly.\n**Off:** never."),
		Pc("rocked_chance", "Rocked chance", "How often a head punch rocks them.\n**Left:** rarely.\n**Right:** often."),
		Pc("grab_chance", "Grab car or wall", "How often a rocked person grabs a car or wall to stay up.\n**Left:** never.\n**Right:** most do."),
		Tg("ground_fight", "Ground fight", "Punched on the ground, they cover their face, may not get up.\n**On:** yes.\n**Off:** no."),
		Pc("give_up", "Gives up", "How often a beaten fighter gives up: begs, backs off or limps away.\n**Left:** fights on.\n**Right:** quits early."),
		Pc("round_two", "Round two", "How often someone who gave up comes back for more.\n**Left:** never.\n**Right:** often."),
		Pc("escalate", "Pulls a weapon", "How often a losing hothead pulls a weapon on you.\n**Left:** never.\n**Right:** often."),
		Pc("punch_disarm", "Punch disarms", "How often a punch knocks their weapon away.\n**Left:** never.\n**Right:** often."),
		Pc("aftermath", "Aftermath", "After a beating: they stagger, lie there, call for help or limp off.\n**Left:** rarely.\n**Right:** always."),
		Hd("Knockouts"),
		Tg("ko_on", "Knockouts", "Enough hits to the head knock people out cold.\n**On:** knockouts.\n**Off:** none."),
		Tg("fist_ko", "Fists don't kill", "A beating knocks people out instead of killing them.\n**On:** fists never kill.\n**Off:** they can."),
		Sl("ko_fist_min", "Punches min", 1, 60, 1, "%.0f", "Fewest punches to the head to knock someone out.\n**Left:** glass jaws.\n**Right:** takes a lot."),
		Sl("ko_fist_max", "Punches max", 1, 60, 1, "%.0f", "Most punches to the head to knock someone out.\n**Left:** quick knockouts.\n**Right:** long fights."),
		Sl("ko_bat_min", "Bat hits min", 1, 40, 1, "%.0f", "Fewest bat hits to the head to knock someone out.\n**Left:** fewer.\n**Right:** more."),
		Sl("ko_bat_max", "Bat hits max", 1, 40, 1, "%.0f", "Most bat hits to the head to knock someone out.\n**Left:** fewer.\n**Right:** more."),
		Pc("ko_body", "Body punch counts", "How much a body punch counts toward a knockout.\n**Left:** not at all.\n**Right:** like a head punch."),
		Sl("ko_lucky", "One-punch KO", 0, 10, 0.5, "%.1f%%", "How often any head punch knocks them out at once.\n**Left:** never.\n**Right:** 10%.", 100),
		Pc("sucker_chance", "Sucker punch", "Your first punch to the head of someone not fighting you: out cold.\n**Left:** never.\n**Right:** often."),
		Sec("ko_min_s", "Out cold min", 3, 180, 1, "Shortest time out cold.\n**Left:** wakes sooner.\n**Right:** out longer."),
		Sec("ko_max_s", "Out cold max", 3, 180, 1, "Longest time out cold.\n**Left:** wakes sooner.\n**Right:** out longer."),
		Pc("wake_chance", "Wakes up soon", "How often they wake on time; the rest stay out twice as long.\n**Left:** long KOs.\n**Right:** on time."),
		Pc("ko_delay", "Delayed KO", "How often a knockout punch leaves them out on their feet first.\n**Left:** drop at once.\n**Right:** often."),
		Tg("hard_fall", "Hard falls", "Out cold from the front: they fall back, the head hits the ground.\n**On:** harder.\n**Off:** normal falls."),
		Tg("ko_shake", "Camera shake", "Experimental. The camera shakes on a knockout punch.\n**On:** shake.\n**Off:** none."),
		Tg("ko_slowmo", "KO slow motion", "A knockout punch plays in slow motion for a moment.\n**On:** slow-mo.\n**Off:** none."),
		Hd("Brain damage"),
		Tg("daze_on", "Concussions", "Hard head hits can concuss: up, staggering, holding the head.\n**On:** concussions.\n**Off:** none."),
		Pc("daze_at", "Dazed from", "How close to a knockout before a concussion can happen.\n**Left:** after a few hits.\n**Right:** near a KO."),
		Pc("daze_chance", "Daze chance", "How often a concussion happens once past Dazed from.\n**Left:** never.\n**Right:** always."),
		Sec("daze_min_s", "Dazed min", 5, 180, 5, "Shortest time concussed.\n**Left:** shorter.\n**Right:** longer."),
		Sec("daze_max_s", "Dazed max", 5, 180, 5, "Longest time concussed.\n**Left:** shorter.\n**Right:** longer."),
		Pc("daze_fight", "Keep fighting", "How often a concussed person keeps fighting you.\n**Left:** they flee or wander.\n**Right:** they fight."),
		Pc("daze_fall", "Falls", "How often a concussed person falls over.\n**Left:** rarely.\n**Right:** often."),
		Tg("wake_daze", "Wake up dazed", "People coming round from a knockout are concussed.\n**On:** dazed a while.\n**Off:** up and away."),
		Pc("posture_chance", "KO: arms up", "Out cold: how often they stiffen, arms up (brain injury).\n**Left:** never.\n**Right:** most."),
		Sl("posture_force", "Arms up strength", 20, 300, 10, "%.0f%%", "How strongly the arms lift when out cold.\n**Left:** barely.\n**Right:** 3 times.", 100),
		Pc("seizure_chance", "KO: seizure", "Out cold: how often they have a seizure.\n**Left:** never.\n**Right:** most."),
		Sl("seizure_force", "Seizure strength", 20, 300, 10, "%.0f%%", "How violent seizures are.\n**Left:** faint shaking.\n**Right:** 3 times.", 100),
		Sec("seizure_min_s", "Seizure min", 1, 40, 1, "Shortest seizure.\n**Left:** shorter.\n**Right:** longer."),
		Sec("seizure_max_s", "Seizure max", 1, 40, 1, "Longest seizure.\n**Left:** shorter.\n**Right:** longer."),
		Hd("Bat to the head"),
		Tg("bat_trauma", "Head trauma", "Bat hits to the head can concuss or kill.\n**On:** head trauma.\n**Off:** like other hits."),
		Pc("bat_daze_chance", "Concussed", "How often a bat to the head concusses them.\n**Left:** never.\n**Right:** often."),
		Pc("bat_fatal_chance", "Fatal", "How often a bat to the head is deadly: they stagger, then die.\n**Left:** never.\n**Right:** often."),
		Pc("bat_ko_fatal", "KO: never wakes", "How often someone knocked out by a bat never wakes.\n**Left:** all wake.\n**Right:** most die."),
	} },
	{ "Blood", {
		Tg("blood_on", "Better blood", "Blood wounds by body part, sized to the hit.\n**On:** the mod's blood.\n**Off:** the game's only."),
		Sl("blood_amount", "Blood amount", 25, 300, 25, "%.0f%%", "How much blood wounds show.\n**Left:** a little.\n**Right:** 3 times.", 100),
		Tg("face_blood", "Bloody faces", "Punches to the face leave blood on it.\n**On:** bloody faces.\n**Off:** clean faces."),
		Pc("face_max", "Face: most", "The most blood punches can put on a face.\n**Left:** a little.\n**Right:** covered."),
		Sl("face_from", "Face bleeds from", 1, 30, 1, "%.0f", "Face punches before blood shows.\n**Left:** from the first.\n**Right:** after many."),
		Tg("face_drips", "Face drips", "A badly beaten face drips small drops on the floor.\n**On:** drips.\n**Off:** none."),
		Sl("drip_hits", "Drips from", 2, 60, 1, "%.0f", "Face punches before it starts to drip.\n**Left:** sooner.\n**Right:** later."),
		Sl("drip_max", "Drops each", 1, 40, 1, "%.0f", "The most drops one face leaves.\n**Left:** a few.\n**Right:** 40."),
		Ch("drip_kind", "Drop type", { "Small", "Pool" }, nil, "How drops look.\n**Small:** small drops (experimental).\n**Pool:** small pools, if Small shows nothing."),
		Sl("drip_size", "Drop size", 0.02, 0.5, 0.02, "%.2f", "Size of each small drop.\n**Left:** tiny.\n**Right:** big."),
		Ac("Try a drop", Lab.try_drop, "Puts one drop in front of the person you aim at, to see what it looks like."),
		Tg("blood_pools", "Blood pools", "Pools of blood under the badly hurt and the dead.\n**On:** pools.\n**Off:** none."),
		Sl("pool_limit", "Pools a minute", 0, 30, 1, "%.0f", "Most new pools a minute, for everyone together.\n**Left:** none.\n**Right:** many."),
		Hd("Bleeding"),
		Tg("bleed_on", "Bleed out", "Wounds bleed, and people can bleed to death.\n**On:** bleeding.\n**Off:** none."),
		Sl("bleed_speed", "Bleed speed", 25, 300, 25, "%.0f%%", "How fast wounds bleed.\n**Left:** slow, they last.\n**Right:** 3 times faster.", 100),
		Tg("bleed_clot", "Light wounds clot", "Light wounds slowly stop bleeding.\n**On:** they clot.\n**Off:** they bleed on."),
		Tg("bleed_trails", "Blood drops", "Bleeding people drip small drops as they walk, stagger or crawl.\n**On:** drops.\n**Off:** none."),
		Sl("trail_max", "Trail drops each", 0, 60, 5, "%.0f", "The most drops one bleeding person leaves.\n**Left:** none.\n**Right:** 60."),
		Pc("neck_artery", "Neck: artery", "How often a neck wound cuts an artery: fast bleeding, death.\n**Left:** rarely.\n**Right:** most."),
		Pc("artery_chance", "Arm/leg: artery", "How often an arm or leg wound cuts an artery: heavy bleeding.\n**Left:** rarely.\n**Right:** often."),
		Pc("heart_chance", "Chest: heart", "How often a chest shot hits the heart: they drop in seconds.\n**Left:** rarely.\n**Right:** often."),
		Sec("heart_min_s", "Heart min", 1, 20, 0.5, "Heart shot: shortest time until they drop.\n**Left:** sooner.\n**Right:** later."),
		Sec("heart_max_s", "Heart max", 1, 20, 0.5, "Heart shot: longest time until they drop.\n**Left:** sooner.\n**Right:** later."),
		Hd("Hit spots"),
		Tg("spot_bleed", "Hit-spot bleeding", "The same spot hit again opens up and bleeds.\n**On:** yes.\n**Off:** no."),
		Sl("spot_hits", "Hits to open", 1, 10, 1, "%.0f", "Hits on one spot before it opens up.\n**Left:** 1.\n**Right:** 10."),
		Tg("corpse_bleed", "Bodies bleed", "Bodies bleed: shots into them, pools under them.\n**On:** they bleed.\n**Off:** they don't."),
		Hd("Blood lab"),
		Ch("lab_pack", "Pack", PACK_NAMES, nil, "A blood look to try. Pick one, then press Try on target."),
		Ac("Try on target", Lab.try_pack, "Puts the blood look picked above on the person you aim at."),
		Ac("Clean target", Lab.clean, "Washes the blood off the person you aim at."),
		Ch("pack_face", "Head pack", PACK_NAMES, nil, "The blood look head and face wounds use. Try them with Pack above."),
		Ch("pack_body", "Body pack", PACK_NAMES, nil, "The blood look body wounds use. Try them with Pack above."),
		Ch("pack_big", "Big wound pack", PACK_NAMES, nil, "The blood look big wounds use (neck, arteries). Try them with Pack above."),
		Ch("pack_hands", "Hands pack", PACK_NAMES, nil, "The blood look bloody hands use. Try them with Pack above."),
	} },
	{ "World", {
		Hd("Cars"),
		Tg("car_on", "Real car hits", "The car's speed decides what a hit does: hurt, out cold or dead.\n**On:** the mod.\n**Off:** the game."),
		Tg("car_scan", "Watch the road", "While you drive, people ahead are watched so hits count.\n**On:** catches hits.\n**Off:** misses some."),
		Sl("car_hurt_kmh", "Injured above", 5, 120, 5, "%.0f km/h", "A car hit faster than this hurts.\n**Left:** bumps hurt.\n**Right:** only fast hits."),
		Sl("car_fatal_kmh", "Deadly above", 10, 200, 5, "%.0f km/h", "A car hit faster than this kills.\n**Left:** slow hits kill.\n**Right:** only very fast."),
		Pc("car_seizure", "Head trauma", "How often a car hit hurts the head: out cold, seizing.\n**Left:** never.\n**Right:** often."),
		Hd("Falls"),
		Tg("fall_on", "Fall damage", "Falls from a height hurt: broken bones, out cold, slow deaths.\n**On:** the mod.\n**Off:** the game."),
		Sl("fall_hurt_m", "Hurt from", 1, 15, 0.5, "%.1f m", "A fall higher than this breaks bones.\n**Left:** small falls hurt.\n**Right:** only high ones."),
		Sl("fall_severe_m", "Severe from", 2, 25, 0.5, "%.1f m", "Higher: they lie there crying, then pass out.\n**Left:** lower.\n**Right:** higher."),
		Sl("fall_ko_m", "Out cold from", 3, 40, 0.5, "%.1f m", "Higher than this knocks them out at once.\n**Left:** lower.\n**Right:** higher."),
		Sl("fall_deadly_m", "Deadly height", 5, 60, 1, "%.0f m", "From this high most die slowly, out cold.\n**Left:** lower.\n**Right:** higher."),
		Pc("fall_break", "Broken bones", "How often a fall that hurts breaks a leg or an arm.\n**Left:** never.\n**Right:** always."),
		Pc("fall_stay_down", "Never get up", "Broken bones: how many stay down while you are near.\n**Left:** none.\n**Right:** all."),
		Pc("fall_relapse", "Wake screaming", "Out cold from a fall: how many wake up screaming, then die.\n**Left:** none.\n**Right:** all."),
		Hd("Panic & shock"),
		Tg("panic_on", "Panic & shock", "People you wound may panic or go into shock.\n**On:** yes.\n**Off:** no, they act normal."),
		Pc("panic_chance", "Panic: run", "How often someone you wound runs off screaming.\n**Left:** never.\n**Right:** most, cowards first."),
		Sec("panic_min_s", "Panic min", 3, 40, 1, "Shortest time they run screaming.\n**Left:** shorter.\n**Right:** longer."),
		Sec("panic_max_s", "Panic max", 3, 40, 1, "Longest time they run screaming.\n**Left:** shorter.\n**Right:** longer."),
		Pc("panic_trip", "Trip", "How often a panicking runner trips and falls.\n**Left:** never.\n**Right:** often."),
		Pc("shock_chance", "Shock", "How often someone you wound goes into shock.\n**Left:** never.\n**Right:** often."),
		Pc("shock_drop", "Drop the gun", "How often someone in shock drops their gun.\n**Left:** they keep it.\n**Right:** most drop it."),
		Wt("w_charge", "Charge at you", "Shock makes them charge at you, screaming.\n**Left:** never.\n**Right:** more often."),
		Wt("w_lost", "Wander lost", "Shock makes them wander lost, crying for help.\n**Left:** never.\n**Right:** more often."),
		Wt("w_freeze", "Freeze", "Shock makes them freeze, a hand on the wound.\n**Left:** never.\n**Right:** more often."),
		Sec("lost_min_s", "Lost min", 3, 60, 1, "Shortest time wandering lost.\n**Left:** shorter.\n**Right:** longer."),
		Sec("lost_max_s", "Lost max", 3, 60, 1, "Longest time wandering lost.\n**Left:** shorter.\n**Right:** longer."),
		Hd("Health"),
		Tg("tough_on", "Tough people", "Some people get more health.\n**On:** some are tough.\n**Off:** all normal."),
		Pc("tough_chance", "Tough chance", "How many people are tough.\n**Left:** nobody.\n**Right:** everyone."),
		Sl("tough_min", "Least health", 1.0, 4.0, 0.1, "%.1fx", "A tough person's health, at least.\n**Left:** normal.\n**Right:** 4 times."),
		Sl("tough_max", "Most health", 1.0, 4.0, 0.1, "%.1fx", "A tough person's health, at most.\n**Left:** normal.\n**Right:** 4 times."),
		Ch("death_buffer", "Hidden health", K.BUFFER_NAMES, K.BUFFER_VALUES, "Hidden health that keeps people alive while wounds play out.\n**Off:** game deaths.\n**Higher:** safer from big hits."),
		Hd("Weight"),
		Sl("body_weight", "Body weight", 0, 1, 0.05, "%.2f", "How heavy bodies feel when hit or falling.\n**Left:** light, they fly.\n**Right:** heavy, no launches."),
		Sl("corpse_grip", "Corpse grip", 0.3, 3, 0.1, "%.1f", "How much dead bodies grip the ground.\n**Left:** they slide.\n**Right:** they stay put."),
		Sl("death_force", "Death push", 0, 15, 0.5, "%.1f", "Push in the shot's direction when someone dies.\n**Left:** they just drop.\n**Right:** thrown back."),
		Sl("lurch_force", "Reel push", 0, 10, 0.25, "%.2f", "Push of a violent reel or a fall.\n**Left:** gentle.\n**Right:** strong."),
		Sl("stagger_lurch_force", "Stagger push", 0, 8, 0.25, "%.2f", "Push of each stumble while staggering.\n**Left:** gentle.\n**Right:** strong."),
		Sl("lurch_pulse_ms", "Lurch", 150, 1500, 50, "%.0f ms", "How long each stumble lasts.\n**Left:** quick.\n**Right:** long."),
		Sec("lurch_gap_s", "Lurch gap", 0.3, 3, 0.1, "Time between stumbles.\n**Left:** often.\n**Right:** rarely."),
		Tg("anti_launch", "Anti-launch", "Stops people flying off when hit.\n**On:** speed capped.\n**Off:** no cap."),
		Sl("max_fling", "Max speed", 1, 15, 0.5, "%.1f m/s", "The fastest a push may move a person.\n**Left:** barely moves.\n**Right:** flies."),
		Hd("Effects"),
		Tg("hand_on_wound", "Hand on wound", "Hurt people press a hand on the wound.\n**On:** hand on it.\n**Off:** no."),
		Tg("wounded_walk", "Wounded walk", "Hurt people limp.\n**On:** limping.\n**Off:** normal walk."),
		Tg("hit_flinch", "Flinch", "People flinch when hit.\n**On:** they flinch.\n**Off:** they don't."),
		Pc("hit_flinch_chance", "Flinch chance", "How often a hit makes them flinch.\n**Left:** never.\n**Right:** every hit."),
		Tg("slowmo_kills", "Slow-mo kills", "A kill plays in slow motion for a moment.\n**On:** slow-mo.\n**Off:** none."),
		Sl("slowmo_scale", "Slow-mo speed", 0.1, 0.9, 0.05, "%.2f", "How slow the slow motion is.\n**Left:** very slow.\n**Right:** almost normal."),
		Sec("slowmo_s", "Slow-mo", 0.2, 3, 0.1, "How long slow motion lasts.\n**Left:** short.\n**Right:** long."),
	} },
	{ "Sound", {
		Tg("pain_sounds", "Pain sounds", "Hurt people scream, moan and plead.\n**On:** sounds.\n**Off:** quiet."),
		Tg("downed_sounds", "Cries on ground", "People on the ground cry out now and then.\n**On:** cries.\n**Off:** quiet."),
		Sec("sound_gap_s", "Cry gap", 1.5, 10, 0.5, "How often hurt people cry out.\n**Left:** often.\n**Right:** rarely."),
		Hd("Sound ids (0 = none)"),
		Snd("snd_hit", "Hit", "The game's sound when someone is hit. Left/Right picks another; 0 = none. Try ids below."),
		Snd("snd_hit2", "Hit 2", "A second hit sound, picked at random with the first. 0 = none."),
		Snd("snd_scream", "Scream", "The game's sound for a scream. Left/Right picks another; 0 = none. Try ids below."),
		Snd("snd_scream2", "Scream 2", "A second scream, picked at random with the first. 0 = none."),
		Snd("snd_moan", "Moan", "The game's sound for a moan. Left/Right picks another; 0 = none. Try ids below."),
		Snd("snd_moan2", "Moan 2", "A second moan, picked at random with the first. 0 = none."),
		Snd("snd_plead", "Plead", "The game's sound for pleading. Left/Right picks another; 0 = none. Try ids below."),
		Snd("snd_plead2", "Plead 2", "A second plea, picked at random with the first. 0 = none."),
		Snd("snd_gasp", "Gasp", "The game's sound for a gasp. Left/Right picks another; 0 = none. Try ids below."),
		Snd("snd_death", "Death", "The game's sound when someone dies. Left/Right picks another; 0 = none."),
		Hd("Try any id"),
		Snd("lab_id", "Sound id", "A sound to try with the two rows below.\n**Left:** lower numbers.\n**Right:** higher numbers."),
		Ac("Play on target", function()
			Lab.test_sound(cfg.lab_id)
		end, "Plays that sound on the person you aim at."),
		Ac("Play on me", function()
			Lab.sound_on_me(cfg.lab_id)
		end, "Plays that sound on you."),
	} },
	{ "Save", {
		In("file", "File"),
		Ac("Save now", function()
			save_settings()
			note("Settings saved")
		end, "Saves your settings now. They also save by themselves."),
		Ac("Write to vise.log", function()
			M.export_to_log()
			note("Settings written to vise.log")
		end, "Writes all your settings into vise.log, handy for bug reports."),
		Hd("Your saves"),
		Ac("Save as...", M.ask_name, "Saves all your settings under a name you type. Your saves show below."),
		Hd("Presets"),
		Ac("Realistic", function()
			M.load_preset(1)
		end, "Loads Realistic: more deaths, heavy bodies, faster bleeding."),
		Ac("Cinematic", function()
			M.load_preset(2)
		end, "Loads Cinematic: slow motion, big falls, long staggers."),
		Ac("Brutal", function()
			M.load_preset(3)
		end, "Loads Brutal: even longer, more gruesome, more blood."),
		Ac("Defaults", M.load_defaults, "Puts every setting back to the mod's defaults. It asks first; your key and saves stay."),
		Hd("Sharing"),
		In("share", "Share saves"),
	} },
}
for _, tab in TABS do
	for _, sp in tab[2] :: { any } do
		if type(sp) == "table" and type(sp.key) == "string" then
			local lo, hi
			if sp.k == "s" then
				lo, hi = math.min(sp.lo, sp.hi) / sp.scale, math.max(sp.lo, sp.hi) / sp.scale
			elseif sp.k == "c" then
				lo, hi = 1, #sp.options
				if sp.values ~= nil then
					lo, hi = math.huge, -math.huge
					for _, x in sp.values do
						lo, hi = math.min(lo, x), math.max(hi, x)
					end
				end
			end
			if lo ~= nil and lo <= hi then
				local r = RANGE[sp.key]
				RANGE[sp.key] = if r ~= nil then { math.min(r[1], lo), math.max(r[2], hi) } else { lo, hi }
			end
		end
	end
end

-- a setting as the menu shows it (sliders: on the slider's steps)
function M.ui_value(spec: { [string]: any }): number
	local v = (tonumber(cfg[spec.key]) or 0) * spec.scale
	v = math.floor((v - spec.lo) / spec.step + 0.5) * spec.step + spec.lo
	return math.clamp(v, spec.lo, spec.hi)
end

function M.choice_index(spec: { [string]: any }): number
	local v = tonumber(cfg[spec.key]) or 1
	local values = spec.values
	if values == nil then
		return math.clamp(math.floor(v), 1, #spec.options)
	end
	local best, best_d = 1, math.huge
	for i, x in values do
		local d = math.abs(x - v)
		if d < best_d then
			best, best_d = i, d
		end
	end
	return best
end

function M.set_from_ui(spec: { [string]: any }, v: any)
	if spec.k == "s" then
		cfg[spec.key] = v / spec.scale
	elseif spec.k == "c" then
		cfg[spec.key] = if spec.values ~= nil then spec.values[v] else v
	else
		cfg[spec.key] = v
	end
	pending_save = true
end

function M.make_row(spec: { [string]: any }): any
	local k = spec.k
	if k == "h" then
		return UI.header(spec.label)
	elseif k == "i" then
		return UI.info(spec.label, M.info_text(spec.id))
	elseif k == "a" then
		return UI.action(spec.label, function()
			M.queue(spec.fn)
		end, { desc = spec.desc })
	elseif k == "t" then
		return UI.toggle(spec.label, cfg[spec.key] == true, function(v)
			M.set_from_ui(spec, v == true)
		end, { desc = spec.desc })
	elseif k == "s" then
		return UI.slider(spec.label, { min = spec.lo, max = spec.hi, step = spec.step, value = M.ui_value(spec),
			format = spec.fmt, desc = spec.desc }, function(v)
			M.set_from_ui(spec, v)
		end)
	end
	return UI.choice(spec.label, spec.options, M.choice_index(spec), function(_, i)
		M.set_from_ui(spec, i)
	end, { desc = spec.desc })
end

function M.make_rows(specs: { any }): { any }
	local rows = {}
	for _, spec in specs do
		table.insert(rows, M.make_row(spec))
	end
	return rows
end

-- The page shows copies of the rows it was given (v6 updated the originals: its stats stayed at
-- 0 and loaded settings didn't show). Every row the page shows is found here, by position.
function M.bind_all()
	table.clear(M.menu_rows)
	table.clear(M.info_rows)
	M.key_row = nil
	for i, tab in M.page.tabs do
		local list = tab.list
		local specs = M.specs[i]
		if list ~= nil and specs ~= nil then
			for j, r in list.rows do
				local spec = specs[j]
				if spec ~= nil then
					local k = spec.k
					r.more = M.MORE[spec.key or ("@" .. spec.label)]
					r.save_name = spec.save_name
					if k == "i" then
						table.insert(M.info_rows, { spec.id, r })
					elseif k == "a" then
						if spec.key_row then
							M.key_row = r
							r.badge = vk_name(cfg.menu_vk)
						end
					elseif k ~= "h" then
						table.insert(M.menu_rows, { spec, r })
					end
				end
			end
		end
	end
end

-- the Save tab: its rows, with a row for each save after "Save as..."
function M.save_specs(): { any }
	local out = {}
	for _, spec in TABS[M.save_tab][2] do
		table.insert(out, spec)
		if spec.k == "a" and spec.label == "Save as..." then
			if #Sv.names == 0 then
				table.insert(out, In("none", "No saves yet"))
			end
			for _, name in Sv.names do
				local a = Ac(name, function()
					Sv.load(name)
				end, "Your saved settings. Enter loads them. F deletes this save (it asks first).")
				a.save_name = name
				table.insert(out, a)
			end
		end
	end
	return out
end

-- a save added or deleted: the Save tab's rows again
function M.rows_changed()
	if M.save_tab == 0 then
		return
	end
	local specs = M.save_specs()
	M.specs[M.save_tab] = specs
	if M.page ~= nil then
		local list = M.page.tabs[M.save_tab].list
		if list ~= nil then
			list:set_rows(M.make_rows(specs))
		end
		M.bind_all()
	end
end

function M.sync_rows()
	for _, e in M.menu_rows do
		local spec, r = e[1], e[2]
		if spec.k == "t" then
			r.value = cfg[spec.key] == true
		elseif spec.k == "s" then
			r.value = M.ui_value(spec)
		else
			r.index = M.choice_index(spec)
		end
	end
	if M.key_row ~= nil then
		M.key_row.badge = vk_name(cfg.menu_vk)
	end
end

function M.refresh_info()
	for _, e in M.info_rows do
		e[2].text = M.info_text(e[1])
	end
end

-- the extra button hints of the highlighted row: More info (Space), Delete (F) on a save
M.HINT_MORE = { { "alt", "Info" } }
M.HINT_SAVE = { { "extra", "Delete" } }
function M.update_hints()
	if M.page == nil then
		return
	end
	local list = M.page:list()
	local r = if list ~= nil then list.rows[list.selected] else nil
	M.page.extra_hints = if r == nil then nil elseif r.save_name ~= nil then M.HINT_SAVE
		elseif r.more ~= nil then M.HINT_MORE else nil
end

-- Lighter drawing for this menu. The game shows a few hundred pieces a frame (every letter is one)
-- for every script together: v4's menu needed so many that it showed only 4 rows. Tabs are flat
-- words, no lines between rows, a switch is a bar and a knob (no On/Off word), a slider shows its
-- bar only on the highlighted row (the others just the number), a choice has no "2 / 5" counter,
-- no row counter, the button hints have no dark edge (each edge is 4 more copies of the word), the
-- detail is just its text. The page then fits 14 rows and the letters saved go to the descriptions.
function M.patch_parts()
	if UI == nil then
		return
	end
	local parts, look, draw = UI.parts, UI.look, UI.draw
	if type(parts) ~= "table" or type(look) ~= "table" or type(draw) ~= "table" then
		return
	end
	local G, C = look.page, look.colors
	if type(G) ~= "table" or type(C) ~= "table" or type(draw.rect) ~= "function" or type(draw.text) ~= "function"
		or type(draw.measure) ~= "function" or type(draw.cap_size) ~= "function" or type(draw.icon) ~= "function" then
		return
	end
	local function guard(name: string, light: any)
		local orig = parts[name]
		if type(orig) ~= "function" then
			return
		end
		if M.orig_parts[name] == nil then
			M.orig_parts[name] = orig
		end
		local broken = false
		parts[name] = function(...)
			if not broken then
				local res = table.pack(pcall(light, ...))
				if res[1] then
					return table.unpack(res, 2, res.n)
				end
				broken = true
				log("light menu part '" .. name .. "' failed, using the kit's own: " .. tostring(res[2]))
			end
			return orig(...)
		end
	end
	local function plain(text: string, x: number, mid: number, color: any, align: string?): number
		local size = draw.cap_size(G.text_cap, "plain")
		draw.text(text, x, mid - G.text_cap / 2, { size = size, face = "plain", color = color, align = align,
			capline = true, tracking = G.text_tracking })
		return draw.measure(text, size, "plain", G.text_tracking)
	end
	guard("page_line", function(_x: number, _w: number, _y: number, _fade: number?) end)
	local kit_hints = parts.hints
	if type(kit_hints) == "function" and C.outline ~= nil then
		guard("hints", function(...)
			-- the kit's own hints, minus the 4 dark copies under each word
			local text = draw.text
			draw.text = function(t: any, x: number, y: number, o: any, ...): any
				if type(o) == "table" and o.color == C.outline then
					return 0
				end
				return text(t, x, y, o, ...)
			end
			local res = table.pack(pcall(kit_hints, ...))
			draw.text = text
			if not res[1] then
				error(res[2], 0)
			end
			return table.unpack(res, 2, res.n)
		end)
	end
	guard("page_counter", function(i: number, n: number): string
		return tostring(i) .. " / " .. tostring(n)
	end)
	guard("thumb", function(x: number, top: number, bottom: number, first: number, shown: number, total: number,
		c: any): number?
		if total <= shown or total <= 0 then
			return nil
		end
		local h = bottom - top
		local len = math.max(G.thumb_w * 3, h * shown / total)
		local at = top + (h - len) * math.clamp(first / math.max(1, total - shown), 0, 1)
		draw.rect(x, at, G.thumb_w, len, c or C.thumb)
		return at
	end)
	guard("tabs", function(names: { string }, chosen: number, scroll: number): number
		local size = draw.cap_size(G.tab_cap, "condensed")
		local xs, ws = {}, {}
		local x = 0
		for i, name in names do
			local w = draw.measure(string.upper(name), size, "condensed", G.tab_tracking) + G.tab_pad
			xs[i], ws[i] = x, w
			x += w + G.tab_gap
		end
		local room = G.tabs_right - G.tabs_left
		local total = x - G.tab_gap
		if xs[chosen] ~= nil then
			if xs[chosen] - scroll < 0 then
				scroll = xs[chosen]
			elseif xs[chosen] + ws[chosen] - scroll > room then
				scroll = xs[chosen] + ws[chosen] - room
			end
		end
		scroll = math.clamp(scroll, 0, math.max(0, total - room))
		if #names > 1 then
			draw.icon("btn_lb", G.lb_x, G.pill_y, G.pill_w, G.pill_h)
			draw.icon("btn_rb", G.rb_x, G.pill_y, G.pill_w, G.pill_h)
		end
		local clip = draw.clip
		if type(clip) == "function" then
			clip({ G.tabs_left - G.tab_skew, G.tab_y, room + G.tab_skew, G.tab_h })
		end
		for i, name in names do
			local bx = G.tabs_left + xs[i] - scroll
			if bx + ws[i] > G.tabs_left - 1 and bx < G.tabs_right + 1 then
				local on = i == chosen
				if on then
					draw.rect(bx, G.tab_y, ws[i], G.tab_h, C.text)
				end
				draw.text(string.upper(name), bx + G.tab_text_x, G.tab_cap_top, { size = size, face = "condensed",
					color = if on then C.ink else C.text, capline = true, tracking = G.tab_tracking })
			end
		end
		if type(clip) == "function" then
			clip(nil)
		end
		draw.rect(G.tabs_left, G.tab_y + G.tab_h, room, G.line_h, C.tab_edge)
		return scroll
	end)
	guard("page_value", function(row: any, right: number, mid: number, color: any): number
		local kind = row.kind
		if kind == "toggle" then
			local on = row.value == true
			local x = right - G.switch_w
			draw.rect(x, mid - G.switch_h / 2, G.switch_w, G.switch_h, if on then C.pink else C.switch_off)
			local kx = if on then right - G.switch_knob_on else x + G.switch_knob_off
			draw.rect(kx - G.knob / 2, mid - G.knob / 2, G.knob, G.knob, C.text)
			return x - G.switch_gap
		elseif kind == "choice" then
			local a = G.arrow
			draw.icon("arrow_right", right - G.arrow_right, mid - a / 2, a, a, color)
			draw.icon("arrow_left", right - G.arrow_left, mid - a / 2, a, a, color)
			local wx = right - G.arrow_left - G.choice_gap * 0.4
			local word = tostring((row.options or {})[row.index or 1] or "")
			return wx - plain(word, wx, mid, color, "right")
		elseif kind == "slider" then
			local x = right - G.slider_x_right
			local lo, hi = row.min or 0, row.max or 1
			local f = if hi > lo then math.clamp(((row.value or lo) - lo) / (hi - lo), 0, 1) else 0
			if color == C.ink then -- the highlighted row (the kit inks its words)
				draw.rect(x, mid - G.slider_h / 2, G.slider_w, G.slider_h, C.part_edge)
				draw.rect(x, mid - G.slider_h / 2, G.slider_w * f, G.slider_h, C.pink)
			end
			local fmt = row.format or (if (row.step or 1) % 1 == 0 then "%d" else "%.1f")
			plain(string.format(fmt, row.value or 0), right - G.slider_val_right, mid, color, "right")
			return x
		elseif kind == "info" and row.text ~= nil then
			local t = tostring(row.text)
			return right - plain(t, right, mid, color, "right")
		elseif row.badge ~= nil then
			local t = tostring(row.badge)
			return right - plain(t, right, mid, color, "right")
		end
		return right
	end)
	if type(parts.body) == "function" then
		guard("page_detail", function(d: any, x: number)
			if d.body ~= nil then
				draw.rect(x, G.rule_y, G.rule_solid, G.rule_h, C.pink)
				parts.body(tostring(d.body), x, G.body_cap_top, math.min(G.detail_w, draw.width() - G.body_right - x))
			end
		end)
	end
end

-- The page's look: game pictures or drawn stand-ins. (Always game sprites: VISE's overlay drew
-- the page as a white screen, so the Overlay choice was removed in v7.3.1.)
function M.apply_look()
	if UI == nil then
		return
	end
	local draw = UI.draw
	local want = cfg.menu_pictures == true
	if want ~= M.pictures_applied and type(draw) == "table" and type(draw.hooks) == "table" then
		if M.pictures_applied == nil then
			M.orig_texture_set = draw.hooks.texture_set
		end
		M.pictures_applied = want
		if want then
			draw.hooks.texture_set = M.orig_texture_set
		else
			draw.hooks.texture_set = function(_set: string): (any, any)
				return nil, "off in Agii's Euphoria settings"
			end
		end
	end
end

function M.apply_density()
	if UI == nil or type(UI.set_density) ~= "function" then
		return
	end
	-- the kit's dense layout for 1440p and 4K screens: 14 rows instead of 10
	pcall(UI.set_density, "compact")
end

-- The world waits while the menu is open (1% speed: 0.0 would lock the game's time scale).
function M.update_pause()
	local want = cfg.menu_pause and M.open
	if want then
		if not M.paused or S.real >= M.next_pause then
			call("MISC::SET_TIME_SCALE", "f32->", K.PAUSE_SCALE)
			M.next_pause = S.real + 0.5
		end
		if not M.paused then
			M.paused = true
			S.slowmo_until = -1
		end
	elseif M.paused then
		M.paused = false
		call("MISC::SET_TIME_SCALE", "f32->", 1.0)
	end
end

for i, tab in TABS do
	if tab[1] == "Save" then
		M.save_tab = i
	end
end
for i, tab in TABS do
	M.specs[i] = if i == M.save_tab then M.save_specs() else tab[2]
end

if UI ~= nil then
	M.patch_parts()
	M.apply_density()
	M.apply_look()
	local ok, err = pcall(function()
		local tabs = {}
		for i, tab in TABS do
			table.insert(tabs, { name = tab[1], rows = M.make_rows(M.specs[i]) })
		end
		M.page = UI.page({
			title = "Euphoria",
			tabs = tabs,
			on_open = function()
				M.sync_rows()
				M.refresh_info()
				M.peak = 0
			end,
			on_close = function()
				if cfg.log_hits then
					log(string.format("menu closed: most pieces in a frame %d", M.peak))
				end
			end,
			on_key = function(_page: any, action: string, r: any)
				if r == nil then
					return
				end
				if action == "alt" and r.more ~= nil then
					local title, body = r.label, r.more
					M.queue(function()
						M.show_more(title, body)
					end)
				elseif action == "extra" and r.save_name ~= nil then
					local name = r.save_name
					M.queue(function()
						M.ask_delete(name)
					end)
				end
			end,
		})
		M.bind_all()
	end)
	if not ok then
		M.page = nil
		log("the menu failed to build: " .. tostring(err))
	end
end
-------------------------------------------------------------------------------------------------
-- The controller (Main > Pad buttons) and the second menu (Main > In VISE menu)
-------------------------------------------------------------------------------------------------
-- Pad buttons: held together, they open the menu (B closes it). Read through the menu kit, so any
-- pad the game reads works, PlayStation pads too.
Pd.COMBOS = { { "RB", "LB", "DPAD_UP" }, { "RB", "DPAD_UP" } } -- pad_open 2 and 3 (1: off)

Pd.told = false

-- once a session, into vise.log: what VISE's own pad read sees of the controller
function Pd.tell()
	Pd.told = true
	local vi = vise.input
	local function ask(f: any): string
		if f == nil then
			return "-"
		end
		local ok, v = pcall(f)
		return if ok then tostring(v) else "-"
	end
	log("VISE's own pad read: backend " .. ask(vi.pad_backend) .. ", connected " .. ask(vi.pad_connected)
		.. ", type " .. ask(vi.pad_type) .. ", name " .. ask(vi.pad_name))
end

function Pd.tick()
	if not Pd.told then
		Pd.tell()
	end
	local combo = Pd.COMBOS[cfg.pad_open - 1]
	local inp = UI ~= nil and UI.input
	if combo == nil or not inp or M.capturing or M.page == nil then
		return
	end
	local ok, hit = pcall(inp.combo, "ae_pad" .. cfg.pad_open, nil, combo)
	if ok and hit and not UI.is_open(M.page) then
		M.toggle()
	end
end

-- What the controller sent while the menu was open, written into vise.log when it closes: which of
-- the game's menu controls fired (the menu reads these), and what VISE's own pad read saw. A d-pad
-- that never shows up here never reached the game.
Pd.FAM = {
	{ "up", 0x911CB09E, 0x0DC15ADD, 0x6319DB71 },
	{ "down", 0x4403F97F, 0xB1DA5574, 0x05CA7C52 },
	{ "left", 0xAD7FCC5B, 0x1AF81D9E, 0xA65EBAB4 },
	{ "right", 0x65F9EC5B, 0x82A9B758, 0xDEB34313 },
	{ "A", 0x43DBF61F, 0x37933367, 0xC7B5340A },
	{ "B", 0x308588E6, 0x22A3B800, 0x156F7119 },
	{ "LB", 0xCBD5B26E, 0xE624C062, 0xE885EF16 },
	{ "RB", 0x110AD1D2, 0x91E9231C, 0x17BEC168 },
}
Pd.WAY = { "menu", "pad", "front" }
Pd.XIN = { "DPAD_UP", "DPAD_DOWN", "A", "B" }
Pd.got = {} :: { [string]: number }
Pd.was = false
Pd.open_t = 0

function Pd.watch()
	for _, f in Pd.FAM do
		for j = 2, 4 do
			local ok, on = call("PAD::IS_CONTROL_PRESSED", "i32,u32->b", 0, f[j])
			if ok and on == true then
				local k = f[1] .. "/" .. Pd.WAY[j - 1]
				Pd.got[k] = (Pd.got[k] or 0) + 1
			end
		end
	end
	local pin = vise.input.pad_is_down
	if pin ~= nil then
		for _, b in Pd.XIN do
			local ok, on = pcall(pin, b)
			if ok and on == true then
				local k = "xinput " .. b
				Pd.got[k] = (Pd.got[k] or 0) + 1
			end
		end
	end
end

function Pd.report()
	local parts = {}
	for k, n in Pd.got do
		table.insert(parts, k .. " " .. n)
	end
	table.sort(parts)
	log(string.format("controller in the menu (%.0f s, ticks held; the keyboard counts too): %s", S.real - Pd.open_t,
		if #parts > 0 then table.concat(parts, ", ") else "nothing came through"))
	table.clear(Pd.got)
end

-- once a tick, after the menu's own tick (only with Log hits on)
function Pd.menu(open: boolean)
	if open and cfg.log_hits then
		if not Pd.was then
			Pd.open_t = S.real
			Pd.was = true
		end
		Pd.watch()
	elseif Pd.was then
		Pd.was = false
		Pd.report()
	end
end

-------------------------------------------------------------------------------------------------
-- The same settings in VISE's overlay (VISE's own key opens it: Insert as standard). The game runs
-- on behind it, so a change shows at once. VISE draws it outside the game's script tick, so nothing
-- here calls the game: changes go into the settings, the menu's actions wait for the next tick.
-- Labels end in "##id", which isn't shown: VISE's ImGui tells widgets apart by their whole label.
-------------------------------------------------------------------------------------------------
Pd.tab = 1
Pd.fold = {} :: { [string]: boolean } -- sections folded or opened by hand, this session
Pd.FOLDED = { Stats = true, About = true } -- these start folded
Pd.more = {} :: { [string]: boolean } -- descriptions opened with "?"
Pd.SIZES = { { 560, 520 }, { 660, 760 }, { 800, 1040 } } -- Window > Size: width, height
Pd.opts = nil :: { [string]: number }?
Pd.opts_for = 0

-- splits a text into lines of at most 72 characters (VISE's text doesn't wrap); "**" marks go
function Pd.lines(s: string, out: { string })
	for para in string.gmatch((string.gsub(s, "%*%*", "")), "[^\n]+") do
		local line = ""
		for word in string.gmatch(para, "%S+") do
			if #line > 0 and #line + 1 + #word > 72 then
				table.insert(out, line)
				line = word
			elseif #line > 0 then
				line = line .. " " .. word
			else
				line = word
			end
		end
		if #line > 0 then
			table.insert(out, line)
		end
	end
end

function Pd.grey(lines: { string })
	local grey = pcall(vise.ui.push_color, "text", 0.62, 0.62, 0.68, 1.0)
	for _, l in lines do
		vise.ui.text("    " .. l)
	end
	if grey then
		pcall(vise.ui.pop_color, 1)
	end
end

-- "<" and ">" through n choices, then the text: the new choice, or nil
function Pd.step(id: string, i: number, n: number, text: string): number?
	local v: number? = nil
	if vise.ui.button("<##" .. id) == true then
		v = if i <= 1 then n else i - 1
	end
	vise.ui.same_line()
	if vise.ui.button(">##" .. id) == true then
		v = if i >= n then 1 else i + 1
	end
	vise.ui.same_line()
	vise.ui.text(text)
	return v
end

function Pd.row(spec: { [string]: any }, id: string)
	local k, label = spec.k, spec.label
	if k == "x" then
		Pd.grey(spec.lines)
		return
	elseif k == "i" then
		vise.ui.text(label .. ": " .. M.info_text(spec.id))
	elseif k == "a" then
		if spec.fn == M.start_capture then
			vise.ui.text(label .. ": " .. vk_name(cfg.menu_vk) .. " (change it in the F1 menu)")
		elseif vise.ui.button(label .. "##" .. id) == true then
			if spec.now then
				spec.fn()
			else
				M.queue(spec.fn)
			end
		end
	elseif k == "t" then
		local old = cfg[spec.key] == true
		local v = vise.ui.checkbox(label .. "##" .. id, old)
		if type(v) == "boolean" and v ~= old then
			M.set_from_ui(spec, v)
		end
	elseif k == "s" then
		local old = M.ui_value(spec)
		local whole = spec.step % 1 == 0 and spec.lo % 1 == 0 and spec.hi % 1 == 0
		local v = if whole then vise.ui.slider_int(label .. "##" .. id, math.floor(old + 0.5), spec.lo, spec.hi)
			else vise.ui.slider_float(label .. "##" .. id, old, spec.lo, spec.hi)
		if type(v) == "number" then
			-- the same steps as the F1 menu's slider (counted from its lowest value)
			v = math.clamp(math.floor((v - spec.lo) / spec.step + 0.5) * spec.step + spec.lo, spec.lo, spec.hi)
			if math.abs(v - old) > 1e-6 then
				M.set_from_ui(spec, v)
			end
		end
	else
		local i = M.choice_index(spec)
		local v = Pd.step(id, i, #spec.options, label .. ": " .. spec.options[i])
		if v ~= nil then
			M.set_from_ui(spec, v)
		end
	end
	-- the description: hidden, behind "?" (with the longer text too), or always (the short one)
	local desc = spec.desc
	local more = M.MORE[spec.key or ("@" .. label)]
	local mode = math.clamp(math.floor(tonumber(cfg.vw_desc) or 2), 1, 3)
	if mode == 1 or (desc == nil and (more == nil or mode == 3)) then
		return
	end
	if mode == 2 then
		vise.ui.same_line()
		if vise.ui.button("?##" .. id) == true then
			Pd.more[id] = not Pd.more[id]
		end
		if not Pd.more[id] then
			return
		end
	end
	local lines = {}
	if desc ~= nil then
		Pd.lines(desc, lines)
	end
	if more ~= nil and mode == 2 then
		Pd.lines(more, lines)
	end
	Pd.grey(lines)
end

-- the window's own tab (after the menu's tabs)
function Pd.fold_all(folded: boolean)
	for t = 1, #TABS + 1 do
		local specs = if t > #TABS then Pd.OWN else (M.specs[t] or TABS[t][2])
		for _, spec in specs do
			if spec.k == "h" then
				Pd.fold[t .. ":" .. spec.label] = folded
			end
		end
	end
end

Pd.OWN = {
	{ k = "h", label = "This window" },
	{ k = "c", key = "vw_size", label = "Size", options = { "Small", "Medium", "Large" },
		desc = "How big the window opens (never taller than the screen).\n"
			.. "Drag its lower right corner to make it any size." },
	{ k = "c", key = "vw_desc", label = "Descriptions", options = { "Hidden", "On click (?)", "Always" },
		desc = "The text that explains each setting.\n**Hidden:** settings only.\n"
			.. "**On click (?):** press ? beside a setting.\n**Always:** under every setting." },
	{ k = "a", label = "Open all sections", now = true, fn = function()
		Pd.fold_all(false)
	end },
	{ k = "a", label = "Fold all sections", now = true, fn = function()
		Pd.fold_all(true)
	end },
	{ k = "t", key = "vise_menu", label = "Show this window",
		desc = "Off: VISE's overlay shows no Agii's Euphoria window.\nThe F1 menu brings it back: Main > In VISE menu." },
	{ k = "h", label = "Opening it" },
	{ k = "x", lines = { "VISE's overlay holds this window, so VISE's own key opens and closes it:",
		"Insert as standard. That key belongs to VISE, so this script can't change it.",
		"The F1 menu has every setting too, and its key can be changed: Main > Menu key." } },
	{ k = "h", label = "About" },
	{ k = "i", id = "version", label = "Version" },
	{ k = "i", id = "credit", label = "Made by" },
}

-- the screen's height as VISE gives it (nil when it doesn't)
function Pd.screen_h(): number?
	local f = vise.ui.viewport_size
	if f == nil then
		return nil
	end
	local ok, a, b = pcall(f)
	if not ok then
		return nil
	elseif type(a) == "number" and type(b) == "number" then
		return b
	elseif type(a) == "table" then
		return tonumber(a.h or a.height or a.y or a[2])
	end
	return nil
end

-- the size the window opens at: VISE sets it when the window first shows (after that it's yours to
-- drag). Each size is a window of its own ("###" names it), so a new size shows at once.
function Pd.size(): (number, { [string]: number })
	local n = math.clamp(math.floor(tonumber(cfg.vw_size) or 2), 1, #Pd.SIZES)
	if Pd.opts == nil or Pd.opts_for ~= n then
		local w, h = Pd.SIZES[n][1], Pd.SIZES[n][2]
		local sh = Pd.screen_h()
		if sh ~= nil and sh > 300 then
			h = math.min(h, sh - 80)
		end
		Pd.opts = { w = w, h = h }
		Pd.opts_for = n
	end
	return n, Pd.opts :: { [string]: number }
end

function Pd.window()
	local n = #TABS + 1
	for t = 1, n do
		local name = if t == n then "Window" else TABS[t][1]
		if vise.ui.button((if t == Pd.tab then "[" .. name .. "]" else name) .. "##tab" .. t) == true then
			Pd.tab = t
		end
		if t < n and t ~= 5 then
			vise.ui.same_line()
		end
	end
	vise.ui.separator()
	local specs = if Pd.tab > #TABS then Pd.OWN else (M.specs[Pd.tab] or TABS[Pd.tab][2])
	local hide = false
	for i, spec in specs do
		if spec.k == "h" then
			local key = Pd.tab .. ":" .. spec.label
			local folded = Pd.fold[key]
			if folded == nil then
				folded = Pd.FOLDED[spec.label] == true
			end
			if i > 1 then
				vise.ui.separator()
			end
			if vise.ui.button((if folded then "[+] " else "[-] ") .. spec.label .. "##h" .. i) == true then
				Pd.fold[key] = not folded
			end
			hide = folded
		elseif not hide then
			Pd.row(spec, tostring(spec.key or spec.id or spec.label) .. "_" .. i)
		end
	end
end

if vise.ui.on_menu ~= nil then
	vise.ui.on_menu(function()
		if cfg.vise_menu then
			local ok0, n, opts = pcall(Pd.size)
			local title = "Agii's Euphoria###agiis_euphoria_" .. (if ok0 then n else 0)
			local function body()
				local ok, err = pcall(Pd.window)
				if not ok then
					log_once("vise_menu", "VISE menu window failed: " .. tostring(err))
				end
			end
			if ok0 then
				vise.ui.window(title, body, opts)
			else
				vise.ui.window(title, body)
			end
		end
	end)
end
-------------------------------------------------------------------------------------------------
-- Main loop. The menu is drawn every tick; people are updated at most WORLD_HZ times a second, so
-- a higher tick_hz in vise.ini (for a menu that never flickers) costs nothing extra.
-------------------------------------------------------------------------------------------------
if not vise.native.available() then
	log("natives unavailable; the mod stays idle")
end

local function release_all()
	for _, t in S.tracked do
		T.forget(t, true)
	end
	table.clear(S.pushes)
	table.clear(S.corpses)
	table.clear(S.corpse_set)
	table.clear(S.reject)
	table.clear(S.reflexes)
	table.clear(Lab.later)
	if S.slowmo_until > 0 then
		S.slowmo_until = -1
		if not M.paused then
			call("MISC::SET_TIME_SCALE", "f32->", 1.0)
		end
	end
end

-- one update of the people in the world
local function world_update()
	S.wtick += 1
	Scan.player()
	if M.paused then
		return -- the world waits, and so do the people in it
	end
	local okg, errg = pcall(Rl.guns)
	if not okg then
		log_once("guns_anywhere", "guns anywhere failed: " .. tostring(errg))
	end
	-- the person you aim at first, then along the crosshair, within reach and around you (every
	-- update with a gun out or right after shooting: watched before the shot lands)
	Scan.aim()
	Scan.crosshair()
	Scan.far()
	Scan.melee()
	local okn, listed = pcall(Scan.nearby)
	if not okn then
		log_once("nearby", "finding people nearby failed: " .. tostring(listed))
		Scan.nb_off = true
	end
	if not (okn and listed) and (S.weapon_cls == "gun" or S.now - S.shot_t < 10 or S.wtick % 2 == 0) then
		Scan.near()
	end
	Scan.road()

	if S.test_requested then
		S.test_requested = false
		Lab.run_test()
	end
	local okl, errl = pcall(Lab.tick)
	if not okl then
		log_once("labtick", "test failed: " .. tostring(errl))
		table.clear(Lab.later)
	end

	-- copy the keys first: an update can remove entries
	local list = {}
	for h, _ in S.tracked do
		table.insert(list, h)
	end
	local odd = S.wtick % 2
	for _, h in list do
		local t = S.tracked[h]
		-- quiet people every other update, everyone else every update (falling: every update)
		if t ~= nil and (t.state ~= "watch" or t.slot == odd or t.bleed_fast + t.bleed_slow > 0 or t.fall_air
			or t.broken == "arm" or h == Scan.far_h) then
			t.dtw = S.now - t.last_upd
			t.last_upd = S.now
			local ok, err = pcall(U.ped, t)
			if not ok then
				log_once("ped_" .. tostring(t.state), "update failed (" .. tostring(t.state) .. "): " .. tostring(err))
				if S.tracked[h] == t then
					pcall(T.forget, t, true)
				end
			end
		end
	end
	B.update_corpses()
	local okr, errr = pcall(Rx.update)
	if not okr then
		log_once("reflex", "head reflex failed: " .. tostring(errr))
		table.clear(S.reflexes)
	end
	P.update()

	if S.real >= S.perf_next then
		S.perf_next = S.real + 10
		pcall(U.perf_check)
	end
	if S.now >= S.next_reject_sweep then
		S.next_reject_sweep = S.now + 30
		for h, until_t in S.reject do
			if S.now >= until_t then
				S.reject[h] = nil
			end
		end
	end
end

vise.on_tick(function(dt)
	local step = if type(dt) == "number" and dt > 0 then math.min(dt, 0.5) else (1 / 60)
	S.real += step
	rng_state = bit32.bxor(rng_state, math.floor(S.real * 1000) % 65536 + 1)
	local natives = vise.native.available()

	-- the world clock: the game's own (slows with slow motion, nearly stops while paused)
	local dtw = step * (if M.paused then K.PAUSE_SCALE else 1)
	if natives then
		local ok, gt = call("MISC::GET_GAME_TIMER", "->i32")
		if ok and type(gt) == "number" then
			local last = S.gt_last
			S.gt_last = gt
			if last ~= nil then
				local d = (gt - last) / 1000
				if d >= 0 and d <= 1.0 then
					dtw = d
				end
			end
		end
	end
	S.now += dtw

	-- the menu key (or picking a new one: then the key has to be let go before it works)
	if M.capturing then
		M.update_capture()
		M.key_was_down = true
	elseif M.in_kb then
		M.key_was_down = cfg.menu_vk > 0 and key_is_down(cfg.menu_vk)
	else
		local key_down = cfg.menu_vk > 0 and key_is_down(cfg.menu_vk)
		if key_down and not M.key_was_down then
			M.toggle()
		end
		M.key_was_down = key_down
	end
	local okpd, errpd = pcall(Pd.tick)
	if not okpd then
		log_once("pad_open", "pad buttons failed: " .. tostring(errpd))
	end

	if not M.capturing and not M.in_kb then
		if vise.input.just_pressed("R") and vise.input.is_down("CTRL") and vise.input.is_down("SHIFT") then
			cfg.enabled = not cfg.enabled
			pending_save = true
			note(if cfg.enabled then "Agii's Euphoria on" else "Agii's Euphoria off")
		end
		if vise.input.just_pressed("T") and vise.input.is_down("CTRL") and vise.input.is_down("SHIFT") then
			S.test_requested = true
		end
	end

	if natives then
		local ok_p, ped = call("PLAYER::PLAYER_PED_ID", "->h")
		S.player = if ok_p and valid(ped) then ped else nil
	end
	M.run_actions()

	if UI ~= nil then
		M.apply_look()
		if M.page ~= nil and UI.is_open(M.page) then
			local okh, errh = pcall(M.update_hints)
			if not okh then
				log_once("hints", "menu hints failed: " .. tostring(errh))
			end
		end
		local ok, err = pcall(UI.tick, step)
		if not ok then
			log_once("ui", "menu error: " .. tostring(err))
		end
		-- open: the menu, or a box opened from it (the world keeps waiting)
		M.open = (M.page ~= nil and UI.is_open(M.page)) or (M.sub ~= nil and UI.is_open(M.sub))
		pcall(Pd.menu, M.open)
		if M.open then
			S.menu_seen = true
			local okc, n = pcall(UI.draw.count)
			if okc and type(n) == "number" then
				M.peak = math.max(M.peak, n)
			end
			if S.real >= M.next_info then
				M.next_info = S.real + 0.5
				M.refresh_info()
			end
		end
	end
	if natives then
		M.update_pause()
	end

	if pending_save then
		pending_save = false
		save_settings()
	end

	if not natives then
		return
	end

	if S.slowmo_until > 0 and S.real >= S.slowmo_until then
		S.slowmo_until = -1
		if not M.paused then
			call("MISC::SET_TIME_SCALE", "f32->", 1.0)
		end
	end

	if M.was_kill_anyone and not cfg.kill_anyone then
		for _, t in S.tracked do
			Rl.restore(t)
		end
	end
	M.was_kill_anyone = cfg.kill_anyone
	if M.was_enabled and not cfg.enabled then
		release_all()
	end
	M.was_enabled = cfg.enabled
	if not cfg.enabled or S.player == nil then
		S.test_requested = false
		return
	end

	if not M.announced then
		M.announced = true
		log(string.format("Agii's Euphoria v%s by Agnar ready (menu: %s, Ctrl+Shift+R on/off, Ctrl+Shift+T test)", VERSION,
			vk_name(cfg.menu_vk)))
		if upgraded then
			log(string.format("settings updated to v%s: %d of yours kept, %d old defaults renewed", VERSION,
				kept_settings, renewed_settings))
		end
	end

	-- once: do rays work here? (walls and cars for wall slumps and leans)
	if F.wall_ok == nil and S.real >= F.next_ray then
		local okr, errr = pcall(F.selftest)
		if not okr then
			F.wall_ok = false
			pcall(vise.storage.remove, "ray_try")
			log("rays: the test failed: " .. tostring(errr))
		end
	end

	-- people: at most WORLD_HZ updates a second, whatever the tick rate
	S.world_acc += step
	if S.world_acc < 0.75 / K.WORLD_HZ then
		return
	end
	S.world_acc = 0
	world_update()
end)

vise.on_unload(function()
	pcall(release_all)
	if M.paused then
		M.paused = false
		call("MISC::SET_TIME_SCALE", "f32->", 1.0)
	end
	if UI ~= nil then
		if M.sub ~= nil then
			M.no_reopen = true
			pcall(UI.unfocus, M.sub)
			M.no_reopen = false
			M.sub = nil
		end
		if M.page ~= nil then
			pcall(UI.unfocus, M.page)
		end
		if type(UI.parts) == "table" then
			for name, orig in M.orig_parts do
				UI.parts[name] = orig
			end
		end
		if M.pictures_applied ~= nil and type(UI.draw) == "table" and type(UI.draw.hooks) == "table" then
			UI.draw.hooks.texture_set = M.orig_texture_set
		end
	end
	if pending_save then
		save_settings()
	end
end)

-------------------------------------------------------------------------------------------------
-- On screen: picking the menu key, and short messages
-------------------------------------------------------------------------------------------------
vise.ui.on_hud(function()
	local text: string? = nil
	if M.capturing then
		text = "Agii's Euphoria: press the key you want for the menu (Esc keeps " .. vk_name(cfg.menu_vk) .. ")"
		if S.real < S.note_until and S.note_text ~= "" then
			text = text .. "   -   " .. S.note_text
		end
	elseif S.real < S.note_until and S.note_text ~= "" then
		text = S.note_text
	end
	if text == nil then
		return
	end
	local okv, va, vb = pcall(vise.ui.viewport_size)
	if not okv then
		return
	end
	local vw: number?, vh: number? = nil, nil
	if type(va) == "number" and type(vb) == "number" then
		vw, vh = va, vb
	elseif type(va) == "table" then
		vw = tonumber(va.w or va.width or va.x or va[1])
		vh = tonumber(va.h or va.height or va.y or va[2])
	end
	if type(vw) ~= "number" or type(vh) ~= "number" then
		return
	end
	local okm, tw, th = pcall(vise.ui.measure_text, text)
	tw = if okm and type(tw) == "number" then tw else #text * 7
	th = if okm and type(th) == "number" then th else 16
	local x = (vw - tw) / 2
	local y = vh * 0.18
	vise.ui.draw_rect(x - 18, y - 10, tw + 36, th + 20, 0.04, 0.04, 0.07, 0.88, 6.0)
	vise.ui.draw_rect(x - 18, y - 10, 4, th + 20, 0.86, 0.18, 0.42, 0.95, 2.0)
	vise.ui.draw_text(x, y, text, 1.0, 1.0, 1.0, 1.0)
end)
