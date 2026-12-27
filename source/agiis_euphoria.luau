-- Agii's Euphoria v7.8.0 for GTA VI 1.0.2.1 under VISE
-- Install scripts/ and plugins/ together. The VISE detector is plugins/AgiisCompatibility.asi.
-- Made by Agnar, with some help from Claude.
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
-- v7.8.0: bodies can lose limbs for as long as they lie there, a blade stabs whoever lies on the
--         ground, and everyone near you is watched.
--         CHANGELOG.md has every version.
--
-- Keys:   F1 opens the menu, on a controller hold R1 and press D-pad Up (change them on the menu's
--         first tab). In the menu: arrows move, Enter
--         picks, Left/Right change a value, Q / E change tab, Space shows more info on rows that
--         have it, Backspace closes (pad: D-pad, A, X, B, LB/RB).
--         Ctrl+Shift+R  mod on/off
--         Ctrl+Shift+T  test on the person at your crosshair (pick the test on the menu's first tab)
-- Settings file: scripts\.data\agiis_euphoria.json (in the game folder).   Log: vise.log, "agiis_euphoria:".
-- Menu flicker: VISE ticks scripts at most tick_hz times a second (vise.ini). Above that frame
-- rate some frames get no menu: tick_hz = 240 fixes it.

local TAG = "agiis_euphoria: "
local LIB_VERSION = "7.8.0"
local VERSION = LIB_VERSION
local function log(msg: string)
	vise.log(string.sub(TAG .. msg, 1, 250))
end

-- Load all parts before registering callbacks or changing settings. The script name
-- stays the same so VISE keeps the existing storage and presets.
local function part(name: string, ok: boolean, lib: any): any
	if ok and type(lib) == "table" and lib.version == LIB_VERSION and type(lib.install) == "function" then
		return lib
	end
	-- On the screen too: without it nothing of the mod runs, and F1 does nothing.
	local what = string.format("Agii's Euphoria can't start: scripts/lib/%s.luau is %s.", name,
		if ok then "from another version" else "missing or damaged")
	local fix = "Close the game and copy both folders from the zip, scripts and plugins, into the game folder again."
	log(what .. " " .. fix)
	if not ok then
		log(tostring(lib))
	end
	local frames = 12000
	vise.ui.on_hud(function()
		if frames > 0 and vise.native.available() then
			frames -= 1
			pcall(function()
				vise.ui.draw_rect(40, 40, 860, 72, 0.12, 0.08, 0.05, 0.96, 6)
				vise.ui.draw_text(58, 52, what, 1, 0.8, 0.45, 1)
				vise.ui.draw_text(58, 78, fix, 1, 1, 1, 1)
			end)
		end
	end)
	return nil
end
local reactions = part("agiis_euphoria_reactions", pcall(require, "agiis_euphoria_reactions"))
local compat = reactions and part("agiis_euphoria_compat", pcall(require, "agiis_euphoria_compat"))
if not compat then
	return
end
local C: {[string]: any} = {}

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
	PLAIN = 0x1D381118, -- a plain ragdoll, when that one won't take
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
	MAX_TRACKED = 80,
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
		beaten = "beaten", fall = "fall injury", wall = "against the wall", disabled = "disabled",
	},
	-- how fast a wound bleeds: the part of a person's health lost per second (more wounds add up,
	-- each a little less, never past BLEED_CAP)
	BLEED_RATE = { head = 0.004, neck = 0.02, chest = 0.01, belly = 0.008, body = 0.008, arm = 0.003, leg = 0.004 },
	BLEED_CAP = 0.03,
	-- Small drops (beaten faces, blood trails) are the game's blood pools: each one stays and costs
	-- the game something to draw. Dozens on one spot made it slow to look there, so they are spaced
	-- and capped: never two within DROP_GAP metres, at most DROPS_NEAR within DROPS_NEAR_R metres,
	-- DROPS_A_MINUTE a minute for everyone together (a drop counts for DROP_KEEP_S seconds).
	DROPS_A_MINUTE = 55,
	DROP_GAP = 0.45,
	FACE_GAP = 0.22, -- drops from a dripping face are small: they may lie closer
	DROPS_NEAR = 45,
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

-------------------------------------------------------------------------------------------------
-- Settings (saved between game sessions in scripts\.data\agiis_euphoria.json)
-------------------------------------------------------------------------------------------------
local DEFAULTS = {
	enabled = true,
	missions = 1, -- while a story mission runs: 1 the mod rests, 2 it leaves the story's people alone, 3 it stays on
	menu_vk = 0x70, -- F1 (a Windows virtual-key code)
	menu_pause = true, -- the world stops while the menu is open
	menu_draw = 1, -- not used since v7.3.1 (the menu always uses game sprites); kept so older settings load
	menu_pictures = false, -- the game's own pictures (palms, row bar); off: drawn ones, steadier
	-- the controller: hold (1 off, 2 R1 + L1, 3 R1, 4 L1, 5 L2, 6 R2, 7 L2 + R2) and press (1 D-pad Up,
	-- 2 Down, 3 Left, 4 Right) to open the menu
	pad_open = 3,
	pad_press = 1,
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
	head_instant = 0.5, -- a headshot kills on the spot (times the gun's Headshot)
	head_fatal_chance = 0.6, -- a survivor dies in the end
	head_min_s = 6.0,
	head_max_s = 15.0,
	head_stumble = true,
	head_max = 2, -- nobody lives through more shots to the head than this
	hs_again = 0.9, -- dying of it: how often they keep getting up first
	hs_ups_min = 1, -- this many times
	hs_ups_max = 3,
	hs_out_min_s = 4.0, -- out cold in between
	hs_out_max_s = 8.0,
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
	gun_damage = 0.46, -- body shots do this much of the game's damage
	limb_damage = 0.38, -- arm and leg shots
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
	game_down = 0.5, -- the badly hurt go to the game's own disabled state (with a vest nearly all of them)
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
	guard_on = true, -- the game's critical hits (one hit and they drop) are switched off for watched people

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
	hit_flinch_chance = 1.0,
	hurt_s = 90.0, -- shot and alive: this long they stay slow, limping, a hand on the wound or the head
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
	stab_down = true, -- a blade stabs whoever lies on the ground (the game stomps on them)
	fight_stand = true, -- harder to knock over in a fist fight
	knockdown_chance = 0.04,
	fight_types = true, -- brawlers, boxers, cowards, drunks, hotheads
	stamina_on = true,
	punch_feel = true, -- the head snaps away, a big punch jolts the body
	rocked_on = true, -- jelly legs after a big punch
	rocked_chance = 0.06,
	grab_chance = 0.5, -- rocked: staggers to a car or a wall and holds on
	ground_fight = true, -- on the ground: covers the face, fails to get up
	mount_fatal = 0.10, -- one roll on the last connected punch of a mounted finish
	give_up = 0.25,
	round_two = 0.35, -- some come back for more
	escalate = 0.25, -- hotheads pull whatever they carry
	punch_disarm = 0.15, -- a punch knocks the weapon out of their hand
	aftermath = 0.65, -- after a beating: stagger off, lie there groaning, call for help, limp off
	ko_on = true,
	fist_ko = true, -- a beating with fists knocks out instead of killing
	ko_fist_min = 10, -- head punches it takes to knock someone out (Brutal: 15 to 22)
	ko_fist_max = 15,
	ko_bat_min = 5, -- head hits with a bat
	ko_bat_max = 12,
	ko_body = 0.5, -- a body punch counts as this much of a head punch
	ko_lucky = 0.005, -- a one-punch knockout (rare)
	sucker_chance = 0.05, -- the first punch to the head of someone not fighting you: out cold
	ko_min_s = 20.0,
	ko_max_s = 50.0,
	ko_delay = 0.3, -- out on their feet for a moment, then down
	hard_fall = true, -- knocked out falling backwards: worse (arms up, seizures, concussion)
	ko_shake = true, -- experimental: the camera shakes on a knockout punch
	ko_slowmo = true,
	body_hits_min = 9, -- body punches before the body is hurt inside
	body_hits_max = 14,
	bat_trauma = true,
	bat_daze_chance = 0.4, -- a bat to the head: concussed
	bat_fatal_chance = 0.15, -- screams, staggers, seizes and dies
	bat_ko_fatal = 0.1, -- a bat knockout they never wake from

	-- brain damage
	daze_on = true,
	daze_at = 0.8, -- concussed from this much of a knockout on
	daze_chance = 0.7,
	daze_min_s = 30.0,
	daze_max_s = 75.0,
	daze_fight = 0.6, -- the brave keep fighting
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
	face_from = 3, -- face punches before any blood shows
	face_drips = true, -- a badly beaten face drips on the floor
	drip_hits = 5, -- face punches before it drips
	drip_every = 2.0, -- seconds between two drops
	drip_for = 60.0, -- it goes on this long after the last punch to the head
	drip_max = 40, -- drops from one person
	drip_kind = 1, -- 1: small drops (experimental), 2: the game's blood pool
	drip_size = 0.1,
	blood_pools = true,
	pool_limit = 4, -- blood pools a minute, at most
	bleed_on = true,
	bleed_speed = 0.75,
	bleed_clot = true,
	bleed_trails = true, -- small drops under bleeding people as they move
	trail_max = 20, -- drops one person leaves
	neck_artery = 0.85, -- a neck wound cuts an artery
	artery_chance = 0.2, -- an arm or leg wound cuts an artery
	heart_chance = 0.2, -- a chest wound goes through the heart
	heart_min_s = 4.0,
	heart_max_s = 10.0,
	spot_bleed = true, -- bats, knives and guns: the same spot hit again opens up
	spot_hits = 3,
	corpse_bleed = true,
	late_limbs = true, -- bodies can lose limbs for as long as they lie there (the game: 10 seconds)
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
	-- v7.6 the game's rubber bullets
	rub_on = true, -- they hurt and knock out, but don't kill
	rub_min = 3, -- hits to the body (a pistol's) until they're out cold
	rub_max = 6,
	rub_head = 0.75, -- one to the head knocks them out at once
}
-- each gun type: head (how deadly a headshot is), body (damage), down (knockdown), bleed; 1 = normal
local GUN_DEFAULTS = {
	pi = { 1.1, 0.85, 0.8, 0.9 }, sm = { 1.1, 0.8, 0.7, 0.9 }, ri = { 1.5, 1.1, 1.1, 1.2 },
	sg = { 2.4, 1.6, 2.0, 1.4 }, sn = { 2.5, 2.0, 1.8, 1.5 }, ot = { 1.2, 1.0, 1.0, 1.0 },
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
-- which changes of the standards the settings have seen (Compat.renew)
local REV = 6
-- settings older versions left in the file
local STALE_KEYS = { "corpse_slide", "stagger_force", "stagger_gap_s", "stagger_pulse_ms", "stumble_chance",
	"stumble_max_s", "stumble_min_s", "head_survive_chance", "headshot_instant", "headshot_mult", "downed_native",
	"ko_native", "brain_min_s", "brain_max_s", "brain_death_chance", "panic_radius", "panic_max", "panic_scream",
	"game_menu", "head_mult_on", "head_mult" }
-- never changed by presets, defaults or slots
local KEEP_KEYS = { enabled = true, menu_vk = true, menu_draw = true, menu_pictures = true, kill_anyone = true,
	kill_allies = true, guns_anywhere = true, pad_open = true, pad_press = true, vise_menu = true, vw_desc = true,
	vw_size = true, log_hits = true, missions = true }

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
-- VISE stores the payload and its index under different keys. Take a snapshot
-- before changing either. A thrown error, explicit false or silent short write
-- is a failed transaction. Restore in reverse order to free new keys first.
local Store = { undo = {}, blocked = false }

function Store.read(key: string)
	return pcall(vise.storage.get, key)
end

function Store.matches(key: string, expected: any): boolean
	local ok, value = Store.read(key)
	return ok and value == expected
end

function Store.write(key: string, value: any): boolean
	local ok, result
	if value == nil then
		ok, result = pcall(vise.storage.remove, key)
	else
		ok, result = pcall(vise.storage.set, key, value)
	end
	return ok and result ~= false and Store.matches(key, value)
end

function Store.rollback(): boolean
	for i = #Store.undo, 1, -1 do
		local old = Store.undo[i]
		if Store.matches(old[1], old[2]) or Store.write(old[1], old[2]) then
			table.remove(Store.undo, i)
		end
	end
	if #Store.undo > 0 then
		log("storage rollback incomplete, keeping previous values in memory for retry")
		return false
	end
	return true
end

function Store.commit(changes): boolean
	if Store.blocked or not Store.rollback() then
		return false
	end
	local before = {}
	for i, change in changes do
		local ok, old = Store.read(change[1])
		if not ok then
			return false
		end
		before[i] = {change[1], old}
	end
	for i, change in changes do
		if before[i][2] ~= change[2] then
			table.insert(Store.undo, before[i])
			if not Store.write(change[1], change[2]) then
				Store.rollback()
				return false
			end
		end
	end
	-- Recheck both keys together, including an unchanged index on overwrite.
	for _, change in changes do
		if not Store.matches(change[1], change[2]) then
			Store.rollback()
			return false
		end
	end
	table.clear(Store.undo)
	return true
end

-- Parse the whole payload before changing a setting. Old presets have fewer
-- keys, and may include retired keys or a final semicolon. The second result says
-- whether a configuration is all there: _n is how many settings were saved with it
-- (files from before 7.5.5 don't have it, and hold 268 or more).
function Store.decode(raw: any, preset: boolean?)
	if type(raw) ~= "string" or #raw == 0 or #raw > 20000 then
		return nil
	end
	if string.sub(raw, -1) == ";" then
		raw = string.sub(raw, 1, -2)
	end
	local values, seen, count, total = {}, {}, 0, 0
	for _, pair in string.split(raw, ";") do
		local k, v = string.match(pair, "^([%w_]+)=([^=]+)$")
		if not k or seen[k] then
			return nil
		end
		seen[k] = v
		total += 1
		local value
		if v == "true" or v == "false" then
			value = v == "true"
		else
			value = tonumber(v)
			if value == nil or value ~= value or math.abs(value) >= 1e9 then
				return nil
			end
		end
		if DEFAULTS[k] ~= nil then
			if type(value) ~= type(DEFAULTS[k]) then
				return nil
			end
			values[k] = value
			if not preset or not KEEP_KEYS[k] then
				count += 1
			end
		end
	end
	if count == 0 then
		return nil
	end
	return values, if seen._n then tonumber(seen._n) == total - 1 else total >= 268, tonumber(seen._r) or 0
end

local okVersion, saved_version = Store.read("cfg_version")
local okConfig, original = Store.read("cfg")
local stored, whole, seen_rev = Store.decode(original)
-- A cut-off file is left alone. A setting it doesn't know yet, because this version
-- added it, starts at its default. Named presets can be partial.
if saved_version == CFG_VERSION and not whole then
	stored = nil
end
if not okConfig or not okVersion or (original ~= nil and stored == nil)
	or (saved_version ~= nil and (type(saved_version) ~= "number" or saved_version < 0
		or saved_version % 1 ~= 0 or saved_version > CFG_VERSION)) then
	Store.blocked = true
	stored = nil
	saved_version = CFG_VERSION
end
local upgraded = saved_version ~= CFG_VERSION
local fresh = false -- no settings anywhere: a first start, or VISE's folder was deleted
local kept_settings = 0
local renewed_settings = 0
local legacy = {}
local function stored_value(k: string, d: any): any
	if stored ~= nil then
		return stored[k]
	end
	if Store.blocked then
		return nil
	end
	local ok, value = Store.read(k)
	if not ok or (value ~= nil and type(value) ~= type(d))
		or (type(value) == "number" and not (math.abs(value) < 1e9)) then
		Store.blocked = true
		return nil
	end
	if value ~= nil then
		table.insert(legacy, k)
	end
	return value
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
if Store.blocked then
	-- A read can fail halfway through a legacy file. Discard the partial set.
	for k, v in DEFAULTS do
		cfg[k] = v
	end
	upgraded = false
end
fresh = not Store.blocked and original == nil and saved_version == nil and kept_settings == 0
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
if upgraded and not Store.blocked then
	cfg.enabled = true
end

local renewed = if Store.blocked then 0 else compat.renew(cfg, seen_rev, true, DEFAULTS)
if renewed > 0 then
	log(string.format("settings: %d still on an old standard moved to the new one", renewed))
end
local pending_save = not Store.blocked and (upgraded or stored == nil or renewed > 0)
local retry_save_at = 0
local save_failed = false

-- Count known entries only after a failed first save. Entries that VISE
-- cannot read are never candidates for removal. Mixed files also hold saves.
function Store.legacy_keys_needed(): number
	local keys = { "cfg_version", "save_names", "slot1", "slot2", "slot3", "ray_try", "spin_try" }
	local ok, names = Store.read("save_names")
	if not ok then
		return 0
	end
	if type(names) == "string" and #names <= K.MAX_SAVES * 21 - 1 then
		for _, name in string.split(names, "|") do
			if name ~= "" then
				table.insert(keys, "save:" .. name)
			end
		end
	end
	local seen, count = {}, 0
	for _, group in {legacy, STALE_KEYS, keys} do
		for _, key in group do
			if not seen[key] then
				local read, value = Store.read(key)
				if not read then
					return 0
				end
				seen[key] = true
				if value ~= nil then
					count += 1
				end
			end
		end
	end
	return count + (if saved_version == nil then 2 else 1) - 256
end

local function save_settings(): boolean
	if Store.blocked or not Store.rollback() then
		return false
	end
	local parts = table.create(#KEY_ORDER)
	for _, k in KEY_ORDER do
		table.insert(parts, k .. "=" .. tostring(cfg[k]))
	end
	table.insert(parts, "_r=" .. REV)
	local payload = table.concat(parts, ";") .. ";_n=" .. #parts
	local valid, complete = Store.decode(payload)
	if not valid or not complete then
		return false
	end
	local changes = {{"cfg", payload}, {"cfg_version", CFG_VERSION}}
	local first = original == nil
	if not Store.matches("cfg", original) or not Store.matches("cfg_version", saved_version) then
		return false -- a second writer changed the configuration
	end
	local saved = Store.commit(changes)
	-- Older VISE stores can have all 256 slots full. Only make room when
	-- storage is genuinely full, and include those old values in rollback.
	if not saved and first and #legacy > 0 and #Store.undo == 0 then
		local needed = Store.legacy_keys_needed()
		if needed > 0 and needed <= #legacy then
			for i = 1, needed do
				table.insert(changes, 1, {legacy[i], nil})
			end
			saved = Store.commit(changes)
		end
	end
	if not saved then
		return false
	end
	-- Clean up the remaining old keys only after BOTH writes are verified.
	if first or saved_version ~= CFG_VERSION then
		for _, keys in {legacy, STALE_KEYS} do
			for _, key in keys do
				local readable, value = Store.read(key)
				if not readable or (value ~= nil and not Store.write(key, nil)) then
					log("settings: old key retained: " .. key)
				end
			end
		end
	end
	original, saved_version = payload, CFG_VERSION
	table.clear(legacy)
	C.files.changed()
	return true
end

-- "key=value;key=value" (for saves, the files and the log export)
local function serialize(): string
	local parts = {}
	for _, k in KEY_ORDER do
		local v = cfg[k]
		if type(v) == "number" then
			table.insert(parts, k .. "=" .. (string.gsub(string.format("%.3f", v), "%.?0+$", "")))
		else
			table.insert(parts, k .. "=" .. tostring(v))
		end
	end
	table.insert(parts, "_r=" .. REV)
	return table.concat(parts, ";")
end

-- what a loaded save may set (from the menu's sliders): a file from someone else can't push past them
local RANGE: { [string]: { number } } = {}

local function deserialize(s: string, mine: boolean?): number
	local values, _, rev = Store.decode(s, true)
	if not values then
		return 0
	end
	compat.renew(values, rev, false, DEFAULTS)
	local n = 0
	for k, v in values do
		if mine or not KEEP_KEYS[k] then
			local r = RANGE[k]
			cfg[k] = if r and type(v) == "number" then math.clamp(v, r[1], r[2]) else v
			n += 1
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

-- Presets leave the general shot damage alone and change what each gun does (the Guns tab). Their numbers for
-- shots to the head are in the compat file (Compat.HEADS), and so is all of Brutal's (Compat.BRUTAL).
local PRESETS = {
	{
		name = "Realistic",
		values = {
			w_shock = 5.0, w_stagger = 3.5, w_reel = 0.5, w_drop = 3.0, w_down = 3.0, w_freeze = 1.0,
			car_grab_chance = 0.7, shock_min_s = 1.5, shock_max_s = 4.0, stagger_min_s = 2.0, stagger_max_s = 5.0,
			reel_min_s = 1.5, reel_max_s = 3.0, lean_min_s = 1.5, lean_max_s = 3.5, death_force = 1.5,
			lurch_force = 1.75, slowmo_kills = false, ko_slowmo = false,
			head_min_s = 4.0, head_max_s = 10.0, head_reflex = 0.4, spine_chance = 0.75, spine_min_s = 40.0,
			spine_max_s = 120.0, spine_fatal = 0.4, leg_drop_chance = 0.75, recover_chance = 0.5,
			body_drop_chance = 0.25, tough_chance = 0.3, survive_chance = 0.35,
			crit_fatal = 0.7, crit_min_s = 20.0, crit_max_s = 60.0, downed_finish = 0.3, wound_fatal = 0.5,
			wound_pass_out = 0.4, bleed_speed = 1.25, blood_amount = 1.0, heart_chance = 0.3, artery_chance = 0.3,
			seizure_chance = 0.5, posture_chance = 0.6, daze_fight = 0.3, daze_min_s = 20.0, daze_max_s = 60.0,
			beg_chance = 0.3, reach_chance = 0.5, crawl_chance = 0.5, look_hand_chance = 0.5, panic_chance = 0.35,
			shock_chance = 0.2, rocked_chance = 0.05, buckle_chance = 0.4, sound_gap_s = 3.5,
			fall_hurt_m = 2.5, fall_severe_m = 5.0, fall_ko_m = 8.0, fall_deadly_m = 18.0, fall_break = 0.8,
			fall_relapse = 0.3, slump_s = 20.0, sn_kill = 1.0, hurt_s = 60.0, ko_fist_min = 7, ko_fist_max = 11,
			rub_max = 5, rub_head = 0.9,
			pi_body = 1.4, sm_body = 1.3, ri_body = 1.9, sn_body = 3.0, ot_body = 1.7,
		},
	},
	{
		name = "Cinematic",
		values = {
			pi_body = 0.9, sm_body = 0.9, ri_body = 1.2, sn_body = 2.2, ot_body = 1.1,
			w_shock = 3.0, w_stagger = 3.0, w_reel = 3.0, w_drop = 0.5, w_down = 2.0, car_grab_chance = 0.9,
			stagger_speed = 0.45, death_force = 4.0, lurch_force = 3.5, stagger_lurch_force = 2.0,
			slowmo_kills = true, slowmo_scale = 0.35, slowmo_s = 0.9,
			tough_chance = 0.5, blood_amount = 1.0, look_hand_chance = 0.8, posture_chance = 0.8,
			seizure_chance = 0.7, panic_chance = 0.3, shock_chance = 0.3, w_charge = 1.5, rocked_chance = 0.15,
			ko_delay = 0.45, grab_chance = 0.6, buckle_chance = 0.6, crawl_chance = 0.6, sound_gap_s = 3.0,
			fall_hurt_m = 4.0, fall_severe_m = 8.0, fall_ko_m = 13.0, fall_deadly_m = 30.0, fall_break = 0.6,
			fall_stay_down = 0.2, slump_s = 45.0, sn_wall = 0.9, ko_fist_min = 12, ko_fist_max = 18,
			rub_min = 4, rub_max = 7, rub_head = 0.6,
		},
	},
	{
		name = "Brutal",
		values = {
			w_shock = 3.5, w_stagger = 4.0, w_down = 5.0, w_freeze = 2.0, head_min_s = 8.0,
			head_max_s = 20.0, w_hs_seize = 4.5, w_hs_down = 4.0, survive_chance = 0.8, crit_min_s = 60.0,
			crit_max_s = 150.0, spine_chance = 0.9, spine_min_s = 80.0, spine_max_s = 180.0, spine_fatal = 0.25,
			hurt_s = 150.0, tough_chance = 0.55, wound_fatal = 0.2, wound_pass_out = 0.25,
			downed_finish = 0.1, buckle_chance = 0.65, beg_chance = 0.6, reach_chance = 0.8, crawl_chance = 0.85,
			look_hand_chance = 0.85, posture_chance = 0.9, seizure_chance = 0.95, seizure_max_s = 24.0,
			daze_fall = 0.5, car_seizure = 0.5, panic_chance = 0.35, shock_chance = 0.4, head_reflex = 0.7,
			bleed_speed = 0.5, blood_amount = 1.25, drip_for = 120.0, drip_max = 60, trail_max = 30, pool_limit = 6, sound_gap_s = 1.5,
			fall_ko_m = 9.0, fall_deadly_m = 22.0, fall_break = 0.85, fall_stay_down = 0.5, fall_relapse = 0.55,
			slump_s = 75.0, lean_min_s = 3.0, lean_max_s = 6.5, sn_wall = 0.85, ko_fist_min = 15, ko_fist_max = 22,
			rub_min = 5, rub_max = 9, rub_head = 0.5,
		},
	},
}
for _, p in PRESETS do
	for k, v in compat.HEADS[p.values.slump_s] do
		p.values[k] = v
	end
	p.values.sg_body = compat.SHOTGUN[p.values.slump_s]
end
for k, v in compat.BRUTAL do
	PRESETS[3].values[k] = v
end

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

-- Native v3 fields are floats. A finite Luau number can still overflow there.
local function finite(v: any): boolean
	return type(v) == "number" and math.abs(v) <= 3.4028234663852886e38
end

local function vector_ok(x: number, y: number, z: number): boolean
	return finite(x) and finite(y) and finite(z)
end

local function call(name: string, sig: string, ...: any): (boolean, ...any)
	if C.mode and not C.allowed(name) then return false end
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
	if not finite(x) or not finite(y) then
		return 0, 1
	end
	local len = math.sqrt(x * x + y * y)
	if len < 0.001 then
		return 0, 1
	end
	return x / len, y / len
end

local function norm3(x: number, y: number, z: number): (number, number, number)
	if not vector_ok(x, y, z) then
		return 0, 0, 1
	end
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
	shot_nl = nil :: string?, -- what that shot was (the same words as nl)
	nl = nil :: string?, -- the gun in your hand: "rubber" (that ammo is in it) or "taser"
	melee_t = -99.0, -- the player was last in a fight
	melee_target = nil :: string?,
	stats = {
		kills = 0, headshots = 0, ground = 0, shock = 0, stagger = 0, reel = 0, car = 0, drop = 0, down = 0,
		head = 0, spine = 0, legs = 0, drops = 0, recovered = 0, tough = 0, caught = 0, kos = 0, dazes = 0,
		bat_kills = 0, bled = 0, car_hits = 0, cuts = 0, survivors = 0, seizures = 0, panics = 0, crits = 0,
		stuns = 0, shocks = 0, rocked = 0, gaveup = 0, revived = 0, wounded = 0, head_kills = 0, head_hits = 0,
		reflexes = 0, crawls = 0, buckles = 0, suckers = 0, risen = 0, frozen = 0, falls = 0, broke = 0,
		wall = 0, snipe = 0, stilled = 0,
	},
	gun = nil :: number?, -- the gun type in your hand (1 pistol ... 6 other), nil for no gun
	counted = {}, -- handle -> true: a death already counted (every kill counts once)
	counted_list = {}, -- compact sweep order, separate from the lifetime kill stats
	counted_i = 1,
	next_counted = 0,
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
-- Fl falls, Rl the No limits rules, Nl rubber bullets, Pd the controller and the VISE menu window
local N, P, T, H, Car, Scan, Lab, Sv, Wp = {}, {}, {}, {}, {}, {}, {}, {}, {}
-- The reaction library installs methods on these shared tables. Menu
-- callbacks refer to later rows. The build verifies the cross-file calls.
type Methods = { [string]: any }
local W: Methods, B: Methods, F: Methods, U: Methods, Fx: Methods = {}, {}, {}, {}, {}
local Pn: Methods, M: Methods, Rx: Methods, Fl: Methods, Rl: Methods, Nl: Methods, Pd: Methods = {}, {}, {}, {}, {}, {}, {}

-- a short message on screen (and in the log)
local function note(msg: string, tone: string?, quiet: boolean?)
	S.note_text = msg
	S.note_tone = tone
	S.note_until = S.real + (if quiet then 2.3 else 3.5)
	if not quiet then log(msg) end
end

local function flush_settings(manual: boolean)
	local ok = save_settings()
	pending_save = not ok and not Store.blocked
	if ok then
		retry_save_at = 0
		if manual or save_failed then
			note("Settings saved")
		end
	else
		retry_save_at = S.real + 5
		if manual or not save_failed then
			if Store.blocked then
				note("Settings not saved. Check agiis_euphoria.json and reload.")
			else
				note("Settings not saved. Retrying in 5 seconds.")
			end
		end
	end
	save_failed = not ok
	return ok
end
if Store.blocked then
	note("Cannot read settings. Using defaults without overwriting your file.")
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
	if not ok or not vector_ok(x, y, z) then
		return false, 0, 0, 0
	end
	return true, x, y, z
end

-- The compatibility check and the finder run in the same callback.
-- Reuse a successful player position only for that callback and handle.
function N.player_position(): (boolean, number, number, number)
	if S.player and S.pos_time == S.real and S.pos_handle == S.player then
		return true, S.px, S.py, S.pz
	end
	local ok, x, y, z = N.coords(S.player)
	if ok then
		S.px, S.py, S.pz = x, y, z
		S.pos_time, S.pos_handle = S.real, S.player
	end
	return ok, x, y, z
end

function N.forward(h: string): (number, number)
	local ok, fx, fy = call("ENTITY::GET_ENTITY_FORWARD_VECTOR", "h->v3", h)
	if ok and finite(fx) and finite(fy) then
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

-- What the game says it holds can be a point off what it was told: it rounds.
function N.near(a: number?, b: number): boolean
	return a ~= nil and math.abs(a - b) <= 3
end

function N.set_health(h: string, hp: number)
	call("ENTITY::SET_ENTITY_HEALTH", "h,i32,h,b,b->", h, math.floor(hp), ZERO_HANDLE, false, false)
end

-- both kinds of max health: some people only take the ped one
function N.set_max_health(h: string, hp: number, previous: number?)
	call("ENTITY::SET_ENTITY_MAX_HEALTH", "h,i32->", h, math.floor(hp))
	if previous ~= nil then
		-- The entity setter and ped setter run separately. Stop if somebody
		-- assigned a different maximum between them.
		local seen = N.max_health(h)
		if seen ~= previous and not N.near(seen, hp) then return end
	end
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
	if ok and finite(s) and s >= 0 then
		return s
	end
	return 0
end

function N.velocity(h: string): (number, number, number)
	local ok, vx, vy, vz = call("ENTITY::GET_ENTITY_VELOCITY", "h,i32->v3", h, -1)
	if ok and vector_ok(vx, vy, vz) then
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
	if C.blocked(h) then return false end
	local t = S.tracked[h]
	if t ~= nil then
		-- you have hold of them: only a knockout or a death may break that
		if not t.let_go and t.state ~= "ko" and t.state ~= "downed" and not (t.state == "fade" and t.phase == "lie")
			and F.clinched(t) then return false end
		if t.rag_lock then F.unlock(t) end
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
	if not vector_ok(fx, fy, fz) then
		return
	end
	call("ENTITY::APPLY_FORCE_TO_ENTITY_CENTER_OF_MASS", "h,i32,v3,u64,b,b,b->", h, 1, fx, fy, fz, ZERO_U64, false,
		true, false)
end

-- A push on one bone (an index from N.bone_index), in world directions.
function N.push_bone(h: string, index: number, fx: number, fy: number, fz: number): boolean
	if not vector_ok(fx, fy, fz) then
		return false
	end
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
	if ok and vector_ok(x, y, z) and (x ~= 0 or y ~= 0) then
		return true, x, y, z
	end
	return false, 0, 0, 0
end

function N.offset(h: string, ox: number, oy: number, oz: number): (boolean, number, number, number)
	local ok, x, y, z = call("ENTITY::GET_OFFSET_FROM_ENTITY_IN_WORLD_COORDS", "h,v3->v3", h, ox, oy, oz)
	if ok and vector_ok(x, y, z) then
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
		if N.exists(h) then
			call("AUDIO::SET_PED_IS_DRUNK", "h,b->", h, true)
		end
	else
		call("PED::_RESET_PED_DRUNKNESS", "h->", h)
		call("PED::_SET_PED_DRUNKNESS", "h,b,f32->", h, false, 0.0)
		if N.exists(h) then
			call("AUDIO::SET_PED_IS_DRUNK", "h,b->", h, false)
		end
	end
end

function N.injured_walk(h: string, on: boolean, amount: number)
	local t = S.tracked[h]
	if call("PED::_FAKE_SET_PED_LOCO_INJURED", "h,b,f32->", h, on, amount) and t then
		t.walk_override = on
	end
end

function N.move_rate(h: string, rate: number)
	local t = S.tracked[h]
	if call("PED::SET_PED_MOVE_RATE_OVERRIDE", "h,f32->", h, rate) and t then
		t.rate_override = rate ~= 1.0
	end
end

function N.move_limit(h: string, limit: number)
	local t = S.tracked[h]
	if call("PED::SET_PED_MAX_MOVE_BLEND_RATIO", "h,f32->", h, limit) and t then
		t.limit_override = limit ~= 3.0
	end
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
	if N.exists(h) then
		call("AUDIO::PLAY_PAIN", "h,i32,f32,b->", h, math.floor(id), 0.0, false)
	end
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
	if C.blocked(h) then return end
	if thrown(h) or not vector_ok(fx, fy, fz) or not vector_ok(max_h, max_up, clamp_s) or clamp_s < 0 then
		return
	end
	max_h, max_up = math.max(0, max_h), math.max(0, max_up)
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

-- A push still waiting is dropped (its speed cap stays): they died, or lie still.
function P.cut(h: string)
	for _, p in S.pushes do
		if p.handle == h then
			p.fx, p.fy, p.fz, p.pushed = 0, 0, 0, true
		end
	end
end

function P.clamp(p: { [string]: any })
	if not finite(p.max_h) or not finite(p.max_up) then
		return
	end
	local vx, vy, vz = N.velocity(p.handle)
	if not vector_ok(vx, vy, vz) then
		return
	end
	local hs = math.sqrt(vx * vx + vy * vy)
	if p.sn then
		p.pk = math.max(p.pk or 0, hs) -- for the log: how fast it would have gone
	end
	local cap_h, cap_up = math.max(0, p.max_h), math.max(0, p.max_up)
	if hs <= cap_h and vz <= cap_up then
		return
	end
	local nvx, nvy, nvz = vx, vy, vz
	if hs > 0 and hs > cap_h then
		local s = cap_h / hs
		nvx, nvy = vx * s, vy * s
	end
	if nvz > cap_up then
		nvz = cap_up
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
local spinRead, spinFlag = Store.read("spin_try")
if not spinRead then
	P.spin_ok = false
	log("bodies: could not read the turn safety flag, keeping turns off")
elseif spinFlag ~= nil then
	P.spin_ok = false -- the game stopped while a turn was held: never again
	log("bodies: the game stopped while a body's turn was held; only the speed cap holds them now")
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
		log(if P.spin_ok then "bodies: a body's turn can be held here (no backflips, no spinning)"
			else "bodies: the game won't hold a body's turn; only the speed cap holds them")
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
	if T.holds[h] or T.cleanup[h] or S.now - P.sn_ct > 0.8 or not (cfg.sn_on and cfg.sn_nofly) or C.blocked(h) then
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
function T.release(t: { [string]: any }, handoff: boolean?)
	local h = t.handle
	-- A new controller may already have given the ped a task or movement style.
	-- Don't reset the game's movement, get-up or task flags on untouched passersby.
	local untouched = t.state == "watch" and t.wounds == 0 and t.limp == 0 and not t.took_control
		and not t.walk_override and not t.rate_override and not t.limit_override and t.rag_until <= S.now
	if not handoff and not untouched then
		if t.limp > 0 and cfg.wounded_walk then
			N.injured_walk(h, true, t.limp)
		else
			N.injured_walk(h, false, 0.0)
		end
		N.move_rate(h, 1.0)
		N.move_limit(h, 3.0)
		W.let_up(t)
	elseif t.rag_until > S.now or t.mount_ko then
		call("PED::_UNBLOCK_PED_GETUP", "h->", h)
	end
	if t.took_control or (not handoff and not untouched) then
		call("PED::SET_BLOCKING_OF_NON_TEMPORARY_EVENTS", "h,b->", h, false)
		call("PED::SET_PED_KEEP_TASK", "h,b->", h, false)
		t.took_control = false
	end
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

-- Never reacquire an NPC while a different health system is controlling it.
-- A normal switch-off protects the released crowd until we leave the area.
-- After a conflict they get four more tries, once their health has settled.
T.holds = {} :: { [string]: { external: boolean, base: number?, at: number, hp: number?, mx: number? } }
T.hold_list = {} :: { string }
T.tries = {} :: { [string]: number } -- how often a person on hold was given another try
T.hold_i = 1
T.cleanup = {} :: { [string]: any }
T.next_cleanup = 0
T.next_sweep = 0

function T.clear_pending(h: string)
	P.release(h)
	if P.sn_c == h then P.sn_c = nil end
	if Scan.sn_h == h then Scan.sn_h = nil end
	if Scan.far_h == h then Scan.far_h = nil end
	for i = #S.reflexes, 1, -1 do
		if S.reflexes[i].h == h then
			table.remove(S.reflexes, i)
		end
	end
	for i = #Lab.later, 1, -1 do
		if Lab.later[i].t.handle == h then
			table.remove(Lab.later, i)
		end
	end
end

function T.hold(h: string, external: boolean)
	local hold = T.holds[h]
	if not hold then
		local t = S.tracked[h]
		T.holds[h] = {external = external, base = if t then t.base_max else nil, at = S.real}
		table.insert(T.hold_list, h)
	elseif external then
		hold.external, hold.at, hold.hp = true, S.real, nil
	end
	T.cleanup[h] = nil
	T.clear_pending(h)
end

-- Remove a finished entry by swapping the tail into the cursor. A failed
-- existence query must not release an NPC still owned by another mod.
function T.remove_at(list: {string}, i: number)
	list[i] = list[#list]
	list[#list] = nil
end

function T.sweep_holds()
	if S.real < T.next_sweep or #T.hold_list == 0 then return end
	local i = T.hold_i
	for _ = 1, 4 do
		local h = T.hold_list[i]
		if not h then break end
		local hold = T.holds[h]
		local ok, exists = call("ENTITY::DOES_ENTITY_EXIST", "h->b", h)
		local done = ok and exists == false
		if ok and exists == true and not hold.external then
			local mx = N.max_health(h)
			if finite(mx) and mx > 0 then
				if hold.base and mx ~= hold.base then
					hold.external, hold.at = true, S.real
				else
					done = S.real - hold.at > 3 -- their own health again: nothing of ours is left on them
				end
			end
		elseif ok and exists == true and S.real - hold.at > math.min(8, 2 * 2 ^ (T.tries[h] or 0))
			and not C.blocked(h) then
			-- Their health changed in a way we didn't expect. Two looks in a row at the same, ordinary
			-- health (or less: they're being shot), and they are watched again (after 2, 4 and then 8 s each
			-- time; from the third time on without hidden health). Someone nobody watches doesn't react.
			local hp, mx = N.health(h), N.max_health(h)
			if finite(hp) and finite(mx) and hp > 0 then hp, mx = T.unhide(h, hp, mx) end
			if finite(hp) and finite(mx) and hp > 0 and hp <= mx and mx <= 1000 then
				done = hold.hp ~= nil and hp <= hold.hp + 3 and N.near(mx, hold.mx)
				hold.hp, hold.mx = hp, mx
				if done then T.tries[h] = (T.tries[h] or 0) + 1 end
			end
		end
		if done then
			T.holds[h] = nil
			T.remove_at(T.hold_list, i)
		else
			i += 1
		end
	end
	T.hold_i = if i > #T.hold_list then 1 else i
	T.next_sweep = S.real + (if i > #T.hold_list then 1 else 0.1)
end

-- Keep one count per body while it exists. Never scan the entire death
-- history on the kill path, even in a large shootout.
function T.sweep_counted()
	local list = S.counted_list
	if S.real < S.next_counted or #list == 0 then return end
	local i = S.counted_i
	for _ = 1, 4 do
		local h = list[i]
		if not h then break end
		local ok, exists = call("ENTITY::DOES_ENTITY_EXIST", "h->b", h)
		if ok and exists == false then
			S.counted[h] = nil
			T.remove_at(list, i)
		else
			i += 1
		end
	end
	S.counted_i = if i > #list then 1 else i
	S.next_counted = S.real + (if i > #list then 5 else 0.2)
end

function T.check_despawn(t)
	local ok, exists = call("ENTITY::DOES_ENTITY_EXIST", "h->b", t.handle)
	if ok and exists == false then T.forget(t, false, "gone") end
end

function T.due(h: string, t, slot: number): boolean
	return t.state ~= "watch" or t.slot == slot or t.mount ~= nil or h == S.melee_target
		or t.bleed_fast + t.bleed_slow > 0 or t.fall_air or t.broken == "arm" or h == Scan.far_h
		or (t.sore or 0) > 0 or t.unko_until ~= nil or (t.drip_until or 0) > S.now
		or (S.nl ~= nil and h == Scan.on_h) or t.nl_low == true
end

-- Keep the actual maximum we installed separate from damage calculations.
-- A jump from buffered HP back into ordinary HP can be a reset even when
-- the other script has not assigned its maximum yet.
function T.health_changed(t, hp: number, mx: number): boolean
	if not N.near(mx, t.owned_max) then
		return true
	end
	t.owned_max = mx
	-- A hit just below the 1,000 HP buffer is ordinary lethal damage.
	-- Only treat a fall deep into the buffer as an HP-only reset.
	-- (A third of the maximum: that's the game's own critical hit. H.read sees to it.)
	local low = math.min(t.buffer * 0.5, math.max(1000, t.base_max + t.extra))
	return t.buffer >= 1000 and hp > 0 and hp <= low and not N.near(hp, math.floor(mx / 3))
end

-- reading: U.ped, which reads a hit next and is the only one that acts on a change (T.keep). For the others false
-- means: not now.
function T.check_health(t, hp: number, reading: boolean?): boolean
	if not cfg.enabled or S.tracked[t.handle] ~= t or not finite(hp) then
		return false
	end
	if C.blocked(t.handle) then
		T.forget(t, true, "zone")
		return false
	end
	if reading then
		t.struck = nil
		-- a passer-by with the health they had: their maximum is looked at four times a second
		if hp == t.last_hp and t.state == "watch" and S.now < (t.mx_next or 0) then return true end
		t.mx_next = S.now + 0.25
	end
	local mx = N.max_health(t.handle)
	if not finite(mx) or mx <= 0 then
		T.check_despawn(t)
		return false -- no hit processing, cleanup or revival from an unreadable snapshot
	end
	return not T.health_changed(t, hp, mx) or T.keep(t, hp, mx, reading)
end

-- Only undo a maximum we can still identify. A refused reset may be retried
-- while enabled, but a change to either health value cancels that retry.
function T.reset_max(t): boolean
	local h = t.handle
	local before = N.max_health(h)
	if not finite(before) or before <= 0 then return false end
	t.max_pending = false
	if not N.near(before, t.base_max) then
		if not N.near(before, t.owned_max) then return false end
		N.set_max_health(h, t.base_max, before)
		local after = N.max_health(h)
		if not N.near(after, t.base_max) then
			t.max_pending = N.near(after, before) -- it didn't take
			return t.max_pending
		end
		before = after
	end
	t.base_max, t.owned_max = before, before
	return true
end

function T.retry_cleanup(force: boolean)
	if not cfg.enabled or C.mode or (not force and S.real < T.next_cleanup) then
		return
	end
	T.next_cleanup = S.real + 1
	for h, t in T.cleanup do
		if not N.exists(h) or N.is_dead(h) then
			T.cleanup[h] = nil
			continue
		end
		if S.tracked[h] or C.blocked(h) or N.max_health(h) ~= t.pending_mx or N.health(h) ~= t.pending_hp then
			T.hold(h, true)
			continue
		end
		if t.max_pending and not T.reset_max(t) then
			T.hold(h, true)
			continue
		end
		if t.unprot then Rl.restore(t) end
		t.retries += 1
		if not t.max_pending and not t.unprot then
			T.cleanup[h] = nil
		elseif t.retries >= 3 then
			T.hold(h, true)
			log_once("cleanup_pending", "NPC reset failed repeatedly, leaving this NPC alone")
		else
			t.pending_mx = t.owned_max or t.pending_mx
		end
	end
end

T.odd = 0 -- how often
function T.forget(t: { [string]: any }, restore: boolean, reason: string?)
	local h = t.handle
	if S.tracked[h] ~= t then return end
	t.mount = nil
	if reason == "gone" or reason == "idle" or reason == "zone" then
		T.clear_pending(h)
	end
	if reason == "gone" then
		S.reject[h], S.revived[h] = nil, nil
		if S.melee_target == h then S.melee_target = nil end
	end
	local external = reason == "external" or reason == "again" -- again: watched again right away (T.again)
	local alive = restore and N.exists(h) and not N.is_dead(h)
	local hp, mx
	if alive and t.owned_max and reason ~= "revive" then
		hp, mx = N.health(h), N.max_health(h)
		external = external or not finite(hp) or hp <= 0 or not finite(mx) or mx <= 0
			or T.health_changed(t, hp, mx)
		if not external and t.owned_max > t.base_max then
			-- A buffered NPC can be released between a hit and its reaction.
			-- Never turn an ambiguous subtraction into a forced one-HP write.
			local target = math.min(t.base_max, if hp > t.buffer then hp - t.buffer else hp)
			if T.reset_max(t) then
				local current = N.health(h)
				if N.max_health(h) == t.owned_max and (N.near(current, hp) or N.near(current, math.min(hp, t.base_max))) then
					if current ~= target then N.set_health(h, target) end
				else
					external = true
				end
			else
				external = true
			end
		elseif external and reason ~= "zone" and mx == t.owned_max and mx > t.base_max and finite(hp)
			and hp > 0 and hp <= t.base_max and t.buffer >= 1000 then
			-- Only HP was reset. Removing our known maximum cannot clamp that HP.
			T.reset_max(t)
		end
		if external and reason ~= "zone" then
			-- Whatever happened to them: nobody keeps hidden health of ours. Nothing could kill them then.
			local now, top = N.health(h), N.max_health(h)
			if finite(now) and finite(top) then T.unhide(h, now, top, t.buffer) end
		end
	end
	if external then
		if reason == "again" then T.clear_pending(h) else T.hold(h, true) end
		T.say_odd(t, "someone's health isn't what the mod left", hp, mx, if reason == "again" then "Watched from there" else "Left alone for a moment")
	elseif reason == "disable" or (reason == nil and alive and t.owned_max) then
		T.hold(h, false)
	end
	-- A replacement controller already owns the ped. Discard stale state
	-- without resetting its health, movement, protections or tasks.
	local replaced = reason == "zone" and (external or not alive)
	if t.rag_lock and not replaced and reason ~= "gone" then F.unlock(t) end
	if t.clasp and not replaced and reason ~= "gone" then W.unclasp(t) end
	if alive and not replaced then
		if t.gmod then Wp.set_mod(h, 1.0) end
		if t.flags or t.brave_on then T.flags_off(t) end
		if t.unprot then Rl.restore(t) end
		if (t.max_pending or t.unprot) and not external then
			local pending_mx, pending_hp = N.max_health(h), N.health(h)
			if cfg.enabled and reason ~= "disable" and reason ~= "zone" and finite(pending_mx) and finite(pending_hp)
				and (not t.owned_max or pending_mx == t.owned_max) then
				t.pending_mx, t.pending_hp, t.retries = pending_mx, pending_hp, 0
				T.cleanup[h] = t
			else
				T.hold(h, true)
				log_once("cleanup_stopped", "NPC reset not verified at shutdown, no later writes")
			end
		end
		-- Clear only movement overrides this script applied before the
		-- handoff. Never reset a fighter whose controller has changed.
		if reason == "zone" and t.owned_max and not external then
			if t.walk_override then N.injured_walk(h, false, 0) end
			if t.rate_override then N.move_rate(h, 1.0) end
			if t.limit_override then N.move_limit(h, 3.0) end
		end
		T.release(t, external or reason == "zone")
		if not external and reason ~= "zone" and t.wounds > 0 and cfg.wounded_walk then
			N.injured_walk(h, true, 0.6)
		end
	end
	S.tracked[h] = nil
	S.count -= 1
end

-- The second return value stops all fallback writes when the observed
-- values belong to neither the original snapshot nor our attempted write.
function T.try_buffer(h: string, mx: number, hp: number, b: number, old: number?): (boolean, boolean, number)
	if b <= 0 or not finite(b) or math.max(mx, hp) + b > 2147483647 then
		return false, false, mx
	end
	local priorMax, priorHP = mx + (old or 0), hp + (old or 0)
	if not N.near(N.max_health(h), priorMax) or N.health(h) ~= priorHP then return false, true, mx end
	N.set_max_health(h, mx + b, priorMax)
	local actual = N.max_health(h) or 0
	if not N.near(actual, mx + b) then return false, not N.near(actual, priorMax), mx end
	N.set_health(h, hp + b)
	local check = N.health(h)
	if not N.near(N.max_health(h), actual) then return false, true, mx end
	-- (someone with more health than their maximum gets cut down to it)
	if finite(check) and check > b and check <= hp + b + 1 then return true, false, actual end
	-- It didn't take. Our maximum comes off again, or nobody could ever kill them.
	N.set_max_health(h, priorMax, actual)
	if not N.near(N.max_health(h), priorMax) then return false, true, mx end
	if N.health(h) ~= priorHP then N.set_health(h, priorHP) end
	return false, false, mx
end

-- Puts the hidden health on (or more of it, on a retry). Some people refuse it at first.
function T.apply_buffer(t: { [string]: any })
	local h = t.handle
	local want = t.buf_want
	local current = N.health(h)
	if not T.check_health(t, current) then
		if S.tracked[h] == t and t.buf_retry_t < 0 then t.buf_retry_t = S.now + 1 end
		return
	end
	local hp = current - t.buffer
	local mx = t.base_max + t.extra
	if hp <= 0 then
		return
	end
	t.buf_tries += 1
	for _, b in { want, 100000, 30000, 1000 } do
		if b <= want and b > t.buffer then
			local accepted, changed, now = T.try_buffer(h, mx, hp, b, t.buffer)
			if changed then
				T.again(t)
				return
			elseif accepted then
				t.buffer, t.owned_max = b, now
				break
			end
		end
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

-- Full list: the calm bystander seen longest ago (or farthest off) gives their place to the person you aim at or
-- fight. Nobody hurt, falling, fighting or unprotected is let go. away: only someone who wasn't seen since then.
function T.make_room(away: number?): boolean
	local old
	for h, t in S.tracked do
		if t.state == "watch" and t.wounds == 0 and t.bleed_fast + t.bleed_slow <= 0 and not t.mount
			and not t.fall_air and not t.rag_lock and not t.unprot and t.broken == "" and t.floor_until <= S.now
			and t.round2_t <= 0 and S.now >= t.grace_until and h ~= S.melee_target and h ~= Scan.far_h
			and (t.sore or 0) <= 0 and (t.drip_until or 0) <= S.now
			and not (away and t.seen_t >= away) and (old == nil or t.seen_t < old.seen_t
				or (t.seen_t == old.seen_t and (t.off or 0) > (old.off or 0))) then
			old = t
		end
	end
	if old == nil then return false end
	T.forget(old, true, "idle")
	return S.count < K.MAX_TRACKED
end

T.OWN = { 100000, 250000, 30000 } -- the hidden health the menu offers, but not the smallest: that could be anyone's

-- Hidden health of ours on someone nobody watches (VISE stopped the script, or a cutscene or another mod got in
-- between) comes off: with it nobody could ever kill them. Numbers that aren't ours stay as they are.
-- b: how much it was, if that's known. Returns the health and the maximum they have now.
function T.unhide(h: string, hp: number, mx: number, b: number?): (number?, number?)
	local own, on = mx, b ~= nil and b >= 1000 and hp > b and hp - b <= 1000
	for _, o in T.OWN do
		if mx - o >= 50 and mx - o <= 1000 then own = mx - o end
		if not b and math.abs(hp - o) <= 1000 then b = o end
	end
	on = on or (own <= 1000 and hp >= 10000) -- (nobody with an ordinary maximum has five digits of health)
	if own == mx and not on then return hp, mx end
	if own ~= mx then N.set_max_health(h, own, mx) end
	if on then N.set_health(h, math.clamp(if b ~= nil and hp - b <= 1000 then hp - b else own, 1, own)) end
	local now, max = N.health(h), N.max_health(h)
	T.hid += 1
	if T.hid <= 5 then
		log(string.format("hidden health left on someone came off: %d of %d, now %s of %s", hp, mx, tostring(now), tostring(max)))
	end
	return now, max
end
T.hid = 0

function T.track(h: string, first: boolean?)
	if not cfg.enabled or h == S.player or T.cleanup[h] or S.corpse_set[h] or T.holds[h] and not (first and T.unhold(h)) then return end
	local later = T.later == h -- (T.again: the hidden health waits)
	local rej = S.reject[h]
	if rej ~= nil and S.now < rej then return end
	local existing = S.tracked[h]
	if not existing and S.count >= K.MAX_TRACKED and not (first and T.make_room()) then return end
	if C.blocked(h, first) then
		if existing then T.forget(existing, true, "zone") end
		return
	end
	if existing ~= nil then
		existing.seen_t = S.now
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
	-- Your partner and your group go down and get up again the game's own way, and they need their own health for it.
	if Rl.ally(h) and not Rl.fair(h) then
		log_once("ally", "someone at your side is left alone")
		S.reject[h] = S.now + (if cfg.kill_anyone and cfg.kill_allies then 0.3 else 5)
		return
	end
	-- Disabled by the game itself: they stay the game's.
	if S.revived[h] ~= S.now and T.disabled(h) then
		S.reject[h] = S.now + 3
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
		S.reject[h] = S.now + (if S.weapon_cls == "gun" then 1 else 3)
		return
	end
	local hp = N.health(h)
	local mx = N.max_health(h)
	if not finite(hp) or not finite(mx) or hp <= 0 or mx <= 0 then
		S.reject[h] = S.now + 5
		return
	end

	hp, mx = T.unhide(h, hp, mx) -- (left from before)
	if not finite(hp) or not finite(mx) or hp <= 0 or mx <= 0 then
		S.reject[h] = S.now + 5
		return
	end
	-- Any other maximum above the smallest fallback buffer can be another mod's
	-- deliberate setting. Never guess its base.
	local add_health = mx <= 1000 and (T.tries[h] or 0) < 2 -- (twice it didn't stay on: they go without)
	local extra, owned = 0, mx
	if add_health and not later and cfg.tough_on and chance(cfg.tough_chance) then
		extra = math.max(0, math.floor(hp * (rand_range(cfg.tough_min, cfg.tough_max) - 1)))
		local accepted, changed, now = T.try_buffer(h, mx, hp, extra)
		owned = now
		if changed then
			T.tries[h], S.reject[h] = (T.tries[h] or 0) + 1, S.now + 0.5
			return
		elseif accepted then
			S.stats.tough += 1
			hp = (N.health(h) or hp + extra) - extra
		else
			extra = 0
		end
	end
	-- Your shot landed before we watched them: keep what it took, so the first hit still counts.
	local late = 0
	if hp < mx and S.now - S.shot_t < 0.5 then
		local okd, by = call("ENTITY::HAS_ENTITY_BEEN_DAMAGED_BY_ENTITY", "h,h,b,b->b", h, S.player, true, true)
		if okd and by == true then late = mx - hp end
	end
	-- fresh damage records, so the first hit we read is really new
	if late == 0 then call("ENTITY::CLEAR_ENTITY_LAST_DAMAGE_ENTITY", "h->", h) end
	local ftype = F.pick_type()
	local ty = F.TYPES[ftype] or F.TYPES.normal

	local t: { [string]: any } = {
		handle = h,
		state = "watch", -- "watch" | "stun" | "dying" | "head" | "downed" | "ko" | "daze" | "car"
		last_hp = hp + extra,
		buffer = 0, -- hidden health we added
		buf_want = if add_health then math.max(0, math.floor(cfg.death_buffer)) else 0,
		buf_tries = 0,
		buf_retry_t = -1,
		dmg_mod = false,
		base_max = mx, -- the ped's own max health
		owned_max = owned, -- last verified maximum, including our bonuses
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
		balance_at = 0, -- give them a moment on their feet after a fall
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
		hs = 0, -- your shots to the head (and neck), and when the last one landed
		hs_t = -9,
		gs = 0, -- your shots to the body while they were down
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
		snap_until = 0,
		face_hits = 0,
		drip_n = 0,
		next_fdrip = 0,
		-- v7
		by_player = false, -- you hurt them: their death counts as your kill
		head_kill = false, -- the deadly wound was in the head
		reflex_t = -99, -- world time of the last head reflex
		gmod = false, -- the experimental per-gun damage test is on them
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
		inv = 0, -- Kill anyone: how far it had to go to get past god mode (Rl.open)
		open_t = -10,
		hurt = false, -- your hits take health from them
		rec_ok = late == 0, -- the game's damage record was seen empty since their health last moved
		duds = 0, -- hits that took nothing
		dud_t = 0,
		dud_s = 0,
		vest = 0, -- their armour before the hit
	}
	T.measure(t)
	S.reject[h] = nil
	S.tracked[h] = t
	S.count += 1
	if cfg.guard_on then
		T.flag_on(t, "crit")
		if not T.flag_ok.crit then Wp.guard(h) end -- the older way, where that switch doesn't hold
	end
	if cfg.kill_anyone then
		local okr, errr = pcall(Rl.unprotect, t, t.last_hp, true)
		if not okr then
			log_once("unprotect", "kill anyone failed: " .. tostring(errr))
		end
	end
	if F.game_out(t) then
		t.bare, t.own_t = true, S.now -- the game has them out cold already: no hidden health until they're up
	elseif t.buf_want > 0 then
		if later then t.buf_retry_t = S.now + 2 else T.apply_buffer(t) end
	end
	if late > 0 and S.tracked[h] == t then t.last_hp += late end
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

function T.burning(t: { [string]: any }): boolean
	if S.now >= (t.fire_next or 0) then
		t.fire_next = S.now + 0.4
		t.fire = N.flag("FIRE::IS_ENTITY_ON_FIRE", t.handle)
	end
	return t.fire == true
end

-- Revive catch (experimental): someone the game killed outright with your shot a moment ago (a
-- burst through the hidden health, or someone not watched yet) lives on after all, the way the head
-- and body rules say: instant deaths stay dead. Never for mission people. Off by itself when the
-- game doesn't bring people back.
T.revive_works = nil :: boolean?
T.revive_fails = 0
function T.revive(h: string, t: { [string]: any }?): boolean
	if not cfg.enabled or T.holds[h] or T.cleanup[h] or C.blocked(h) then return false end
	if t and (S.tracked[h] ~= t or not N.near(N.max_health(h), t.owned_max)) then return false end
	local nl = Nl.saves(t) -- a rubber bullet: nobody dies of it, whatever the rules below say
	if not (cfg.revive_on or nl) or T.revive_works == false or S.player == nil or S.now - S.shot_t > 1.5
		or (t == nil and S.count >= K.MAX_TRACKED and not (nl and T.make_room())) then
		return false
	end
	local function no(why: string): boolean
		if t ~= nil and cfg.log_hits then log("stays dead: " .. why) end
		return false
	end
	local last = S.revived[h]
	if last ~= nil and (if nl then Nl.tired(h, last) else S.now - last < 60) then
		return no("brought back once already")
	end
	if nl then
		local okv, inside = call("PED::IS_PED_IN_ANY_VEHICLE", "h,b,b,b->b", h, false, false, false)
		if not okv or inside == true then
			return no("in a car")
		end
	end
	local okm, mission = call("ENTITY::IS_ENTITY_A_MISSION_ENTITY", "h->b", h)
	local oks, src = call("PED::GET_PED_SOURCE_OF_DEATH", "h->h", h)
	if not okm or mission == true or not oks or src ~= S.player or N.dist(h) > (if nl then 600 else 120) then
		return no(if mission == true then "a mission needs them" elseif src ~= S.player then "someone else did it" else "too far")
	end
	-- only someone who died just now: watched alive until this moment, or the game's clock says so
	local fresh = t ~= nil
	local okt, tod = call("PED::GET_PED_TIME_OF_DEATH", "h->i32", h)
	if okt and type(tod) == "number" and tod > 0 and S.gt_last ~= nil then
		local ago = S.gt_last - tod
		if ago >= -500 and ago < 600000 then
			if ago > 2500 then
				return no("died a while ago")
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
	-- which shot to the head it was; one the mod saw them live through already isn't rolled again
	local seen = t ~= nil and t.hs > 0 and S.now - t.hs_t < 1.5
	local hs = (if t then t.hs else 0) + (if head and not seen and not nl then 1 else 0)
	if nl then
		-- (not a question of luck)
	elseif head and sn then
		if S.weapon == W.SN_HEAVY or chance(cfg.sn_kill) then
			return no("a sniper headshot")
		end
	elseif head then
		if not cfg.head_survive or (not seen and W.head_ends(hs, wm, t ~= nil and T.on_ground(t))) then
			return no("a deadly headshot (Instant death, the gun's Headshot, Headshots to kill)")
		end
	elseif not chance(cfg.survive_chance / math.max(0.5, wm.body)) then
		return no("a deadly body shot (Survive)")
	end
	local base = if t ~= nil then t.base_max else N.max_health(h)
	if not finite(base) or base <= 0 then
		return false
	end
	S.revived[h] = S.now
	call("PED::RESURRECT_PED", "h->", h)
	call("PED::REVIVE_INJURED_PED", "h->", h)
	if t ~= nil and (t.buffer > 0 or t.extra > 0 or (t.buf_tries or 0) > 0) then
		if not T.reset_max(t) then
			T.again(t)
			return true
		end
	end
	N.set_health(h, math.min(base, 400))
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
	if t ~= nil and S.tracked[h] == t then
		-- HP was already set above. Release remaining modifiers and protections
		-- before taking a new snapshot, without subtracting the old buffer again.
		t.buffer, t.extra, t.buf_tries = 0, 0, 0
		T.forget(t, true, "revive")
	end
	S.reject[h] = nil
	S.corpse_set[h] = nil
	call("ENTITY::CLEAR_ENTITY_LAST_DAMAGE_ENTITY", "h->", h) -- the shot that killed them is spent
	if not T.cleanup[h] then
		T.track(h)
	end
	local nt = S.tracked[h]
	if nt == nil then
		W.hold_down({ handle = h, rag_until = 0 }, 4000)
		return true
	end
	T.shot_dir(nt)
	nt.heavy = not nl
	nt.by_player = true
	nt.hs, nt.hs_t = hs, S.now
	S.stats.revived += 1
	if nl then
		Nl.saved(nt, head)
	elseif head and sn then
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
	local h = t.handle
	local okb, bx, by, bz = N.bone_pos(h, bone)
	if not upright then
		local okh, hx, hy, hz = N.bone_pos(h, K.HEAD_BONE)
		if okb and okh and (bx - hx) ^ 2 + (by - hy) ^ 2 + (bz - hz) ^ 2 < 0.04 then
			return "head", "unknown bone, at the head"
		end
		return "body", "unknown bone, lying"
	end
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
	hit.player_contact = okp and by_pl == true
	hit.by_player = (not okp) or by_pl == true or (S.now - S.shot_t < 0.6 and (dist < 150 or S.gun == 5))
		or (S.now - S.melee_t < 1.0 and dist <= 3.2)
	T.shot_dir(t)
	hit.down = T.on_ground(t)
	hit.bone = N.last_bone(h)
	hit.zone, hit.how = T.classify(t, hit.bone, not hit.down)
	hit.behind = T.from_behind(t)
	hit.spine = hit.bone ~= nil and K.SPINE[hit.bone] == true
	local quiet = S.now - S.shot_t > 0.6 -- you haven't fired just now
	local fire = raw < 60 and (not hit.player_contact or (quiet and S.now - S.melee_t > 0.6)) and T.burning(t)
	local big = raw >= 0.5 * T.real_max(t)
	if fire then
		hit.how = "fire"
	elseif (okv and by_veh == true and (N.speed(h) > 1.5 or (S.in_vehicle and dist < 12)))
		or (S.in_vehicle and quiet and hit.player_contact and dist < 12) then
		hit.cls = "car"
	elseif hit.by_player and S.weapon_cls ~= "gun" and not S.in_vehicle and dist <= 3.2 then
		hit.cls = S.weapon_cls -- the player's fists, bat or knife
		if hit.bone == nil or hit.bone == 0 then
			-- the game gave no bone: most swings go for the head
			hit.zone = if rand() < (if hit.cls == "fist" then 0.55 else 0.5) then "head" else "body"
			hit.how = "melee, no bone"
		end
	elseif hit.by_player and S.nl == "taser" and raw <= 5 then
		hit.cls = "taser"
	elseif hit.by_player and dist <= 2.2 and quiet and (raw < 300 or raw >= K.TAKEDOWN) and not S.in_vehicle
		and not (big and S.gun == 6 and Wp.heavy(S.weapon)) then
		hit.cls = "blunt" -- a pistol whip, not a shot
		hit.how ..= ", pistol whip"
	elseif hit.by_player then
		hit.cls = if S.shot_nl == nil or S.now - S.shot_t > 1.5 then "gun"
			elseif S.shot_nl == "taser" then "taser" else "rubber" -- not a wound (Nl)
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
	-- A critical hit: the game cut everything they had to a third, the hidden health too. It counts as
	-- the wound it would have been without that (a sniper's as a deadly one); H.scale gives the rest back.
	if t.buffer >= 1000 and raw > t.buffer * 0.5 then
		hit.crit, hit.lost = true, raw
		hit.raw = math.floor(T.real_max(t) * (if hit.melee or hit.cls == "rubber" then 0.2
			elseif hit.gun == 5 then 1.5 else 0.66))
		hit.dmg = hit.raw
		hit.takedown = hit.melee
		T.crits += 1
		log_once("crit_" .. (if hit.melee then "melee" else "shot"), string.format(
			"the game's own %s came through (%d of %d); it counts as a heavy blow now",
			if hit.melee then "one-punch knockout" else "critical hit", raw, t.last_hp))
	end
	-- Not every drop is a hit: grabbing, shoving or lying on someone costs a point or two (75 of those knocked a
	-- man out), so does a car that only touches them; and one punch can arrive in two parts.
	if not hit.crit then
		hit.void = if hit.melee then (raw <= 2 and not (hit.down and hit.player_contact))
				or (hit.cls == "fist" and S.now - t.last_punch < 0.15)
			elseif hit.cls == "car" then raw <= 5 and S.veh_speed < 5
			else raw <= 3 and (quiet or not hit.player_contact)
	end
	if (hit.cls == "gun" or hit.cls == "other") and not hit.crit and not hit.void then
		if fire then
			hit.void = true -- burning: that's the game's, all of it counts
		elseif big then
			-- half their health or more in one blow, and no bullet of yours explains it: an explosion
			local gun = if hit.by_player then S.gun else nil
			hit.blast = not hit.by_player or (quiet and not (gun == 5 and S.now - S.shot_t < 3))
				or (gun == 6 and Wp.heavy(S.weapon))
				or (raw >= T.real_max(t) and gun ~= nil and gun <= 3 and hit.zone ~= "head" and hit.zone ~= "neck"
					and not (Scan.on_h == h and S.now - Scan.on_t < 0.5)) -- (you shot a car or a barrel next to them)
			if hit.blast and (hit.zone == "head" or hit.zone == "neck") then
				hit.zone = "chest" -- not a shot to the head
			end
		end
	end
	hit.wm = Wp.mult(hit.gun)
	hit.sn = cfg.sn_on and hit.gun == 5 and hit.cls == "gun" -- a sniper (Guns > Sniper)
	return hit
end

-- Our own damage scale: punches, bats, knives, and gunshots to the body, arms and legs. The game's
-- damage is given back in part. Returns the health after the change.
function H.scale(t: { [string]: any }, hit: { [string]: any }, hp: number): number
	if hit.cls == "rubber" or hit.cls == "taser" then
		return Nl.scale(t, hit, hp)
	elseif hit.blast then
		return hp
	end
	if hit.takedown and not F.hard_blow(t, hit) then
		if hit.crit then
			T.sunk(t, hit.lost)
		end
		return hp
	end
	local lost = hit.lost or hit.raw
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
			if not hit.crit then return hp end -- headshots: the head model decides
			hit.raw = math.max(hit.raw, T.real(t) + 1) -- the game's critical hit is as deadly as the others, no more
		end
		local body = (hit.wm or Wp.ONE).body
		if cls == "other" or zone == "head" then
			mult = 1.0 -- someone else's bullet does what the game gives it, your partner's too
		elseif zone == "arm" or zone == "leg" then
			mult = cfg.limb_damage * body
		else
			mult = cfg.gun_damage * body
		end
	elseif not hit.crit then
		return hp
	end
	mult = math.clamp(mult, 0.02, 3.0)
	if math.abs(mult - 1) < 0.01 and not hit.crit and cls ~= "fist" then
		return hp
	end
	local want = math.floor(hit.raw * mult + 0.5)
	if cls == "fist" then
		want = math.min(want, F.punch_cap(t)) -- punches wear them down; the knockout is counted
	end
	hit.dmg = want
	if t.low then
		t.buffer = math.max(1, t.buffer - (lost - want)) -- at the game's line their health stays where it is
		return hp
	end
	local new_hp = math.max(1, hp + (lost - want))
	N.set_health(t.handle, new_hp)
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

-- something that explodes: thrown (grenades) or heavy (launchers)
Wp.big = {} :: { [number]: boolean }
function Wp.heavy(w: number): boolean
	if Wp.big[w] == nil then
		local ok, g = call("WEAPON::GET_WEAPONTYPE_GROUP", "u32->u32", w)
		if not ok then
			return false
		end
		Wp.big[w] = g == 0x5C4C5883 or g == 0xA27A4F9F
	end
	return Wp.big[w]
end

-- head: how deadly a headshot is, body: damage, down: knockdown, bleed: bleeding (1 = normal)
function Wp.mult(gt: number?): { [string]: number }
	if gt == nil or not cfg.guns_on then
		return Wp.ONE
	end
	local k = GUN_KEYS[gt] or "ot"
	return { head = cfg[k .. "_head"], body = cfg[k .. "_body"], down = cfg[k .. "_down"], bleed = cfg[k .. "_bleed"] }
end

-- The chance a headshot kills on the spot: Instant death times the gun's Headshot value. Above 100%
-- a gun kills more often than that, even with Instant death at 0.
function Wp.head_kills(wm: { [string]: number }): number
	return cfg.head_instant * wm.head + math.max(0, wm.head - 1) * 0.25
end

function Wp.set_mod(h: string, v: number)
	for g, _ in GUN_GROUP do
		call("PED::_SET_DAMAGE_MODIFIER_FOR_WEAPON_GROUP", "h,u32,f32->", h, g, v)
	end
end

-- Guns > Block criticals, for each person watched: they stop dying from being "injured" (the game's own
-- setting). The switch against critical hits is T.flag_on.
function Wp.guard(h: string): boolean
	if cfg.guard_on and call("PED::SET_PED_DIES_WHEN_INJURED", "h,b->", h, false) then
		log_once("guard_inj", "game protection: watched people don't die from being 'injured' (the game's own setting)")
	end
	return false
end

-- how that's going, for the menu
function Wp.guard_text(): string
	if not cfg.guard_on then
		return "off"
	elseif T.flag_ok.crit == nil then
		return "not tried yet"
	elseif T.flag_ok.crit == false then
		return "not possible here"
	end
	return if T.crits > 0 then string.format("on, %d came through", T.crits) else "on"
end

-- Share the existing tables so combat, tracking and the menu see the same state.
reactions.install({
	K = K, S = S, C = C, cfg = cfg,
	N = N, P = P, T = T, H = H, W = W, Fx = Fx, B = B, F = F, Car = Car,
	U = U, Scan = Scan, Pn = Pn, M = M, Rx = Rx, Wp = Wp, Fl = Fl, Rl = Rl, Nl = Nl,
	BONE_ZONE = BONE_ZONE, PACKS = PACKS, WEAPON_CLASS = WEAPON_CLASS, ZERO_HANDLE = ZERO_HANDLE,
	log = log, log_once = log_once, call = call, valid = valid, to_i32 = to_i32,
	normalize = normalize, norm3 = norm3, rotate = rotate, lerp = lerp,
	pick = pick, chance = chance, rand = rand, rand_int = rand_int, rand_range = rand_range,
	storage = vise.storage, perf = (vise :: any).perf, vector_ok = vector_ok, anim = (vise :: any).anim,
})
compat.install({
	C=C, S=S, cfg=cfg, T=T, N=N, B=B, Scan=Scan, M=M, gameui=(vise :: any).gameui,
	call=call, valid=valid, log=log, log_once=log_once, note=note, events=(vise :: any).events, memory=(vise :: any).memory,
	H=H, W=W, F=F, P=P, U=U, Rl=Rl, Nl=Nl, Wp=Wp, Fx=Fx, Rx=Rx, BONE_ZONE=BONE_ZONE, rand=rand, chance=chance,
	rand_range=rand_range, rand_int=rand_int, pick=pick,
	story=(vise :: any).story,
	Sv=Sv, Store=Store, K=K, keys=KEY_ORDER, same=same_value, pack=serialize, unpack=deserialize, fresh=fresh,
	Pd=Pd, UI=UI, input=vise.input, resolve=(vise :: any).native.resolve, version=(vise :: any).version,
})

-------------------------------------------------------------------------------------------------
-- Finding people: along the crosshair, within arm's reach, around you, in front of your car
-------------------------------------------------------------------------------------------------
Scan.buf = buffer.create(16)
-- Overlapping points along the crosshair. Aim, melee and vehicle targets have separate scans.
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
				Scan.on_h, Scan.on_t = h, S.now
				T.track(h, true)
				if S.tracked[h] ~= nil then
					log_once("aim", "aim: the person you aim at is watched before you shoot")
				end
				return
			end
		end
	end
end

function Scan.crosshair(cx, cy, cz, fx, fy, fz)
	local probes = if S.weapon_cls == "gun" then 3
		elseif S.in_vehicle or S.weapon_cls ~= "fist" or S.now - S.melee_t < 1 or S.now - S.shot_t < 1 then 2 else 1
	for _ = 1, probes do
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
Scan.on_h = nil :: string? -- the person right under the crosshair (Kill anyone)
Scan.on_t = -10.0
Scan.far_h = nil :: string?
Scan.far_t = -10.0
Scan.sn_h = nil :: string? -- the person in a sniper's sights (P.catch), near or far
Scan.sn_t = -10.0
function Scan.far(cx, cy, cz, fx, fy, fz)
	if F.wall_ok ~= true or S.weapon_cls ~= "gun" or S.in_vehicle or (S.gun ~= 5 and S.wtick % 2 == 1) then
		return
	end
	local r = if S.gun == 5 then 600 else 250
	local hit, px, py, pz = F.ray(S.player, cx + fx, cy + fy, cz + fz, cx + fx * r, cy + fy * r, cz + fz * r, 31)
	if not hit then
		return
	end
	local d = math.sqrt((px - cx) ^ 2 + (py - cy) ^ 2 + (pz - cz) ^ 2)
	local on = Scan.ray_ped(px, py, pz) -- the game says who that was
	local h = on or Scan.closest(px, py, pz, math.clamp(d * 0.015, 1.5, 6))
	if h == nil then
		return
	end
	if S.gun == 5 then
		Scan.sn_h, Scan.sn_t = h, S.now
	end
	T.track(h, true)
	if (cfg.kill_anyone and d < 40) or S.nl == "rubber" then
		local okc, x, y = N.coords(h)
		if on or (okc and (x - px) ^ 2 + (y - py) ^ 2 < 0.36) then
			Scan.on_h, Scan.on_t = h, S.now -- the ray ended on their body
		end
	end
	if S.tracked[h] ~= nil and d >= 40 then
		Scan.far_h, Scan.far_t = h, S.now
		log_once("far", string.format("aim: the person in your sights is watched far away too (%.0f m)", d))
	end
end

-- the person you fight, and anyone within arm's reach while your hands (or a bat) are out
function Scan.melee()
	local p = S.player
	S.melee_target = nil
	if p == nil or S.in_vehicle then
		return
	end
	local ok_t, target = call("PED::GET_MELEE_TARGET_FOR_PED", "h->h", p)
	if ok_t and valid(target) and target ~= p then
		S.melee_target = target
		T.track(target, true)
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
	Scan.near_i += 1 -- never the same spots twice, so nobody stands in a gap for long
	local r = Scan.NEAR_R[(Scan.near_i - 1) % 5 + 1]
	local ang = (Scan.near_i - 1) * 2.4
	local h = Scan.closest(S.px + math.cos(ang) * r, S.py + math.sin(ang) * r, S.pz, 3.5)
	if h ~= nil then
		T.track(h)
	end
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
	if S.now - Scan.far_t >= 5 then Scan.far_h = nil end
	if S.now - Scan.sn_t >= 0.3 then Scan.sn_h = nil end
	N.player_position()
	if N.flag("PED::IS_PED_SHOOTING", p) then
		S.shot_t, S.shot_nl = S.now, S.nl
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
	S.nl = Nl.look(p, w, cls)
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
	"Sniper head", "Sniper body", "Wall slump", "Cover face", "Brace", "Rubber body", "Rubber head", "Up and down",
	"Disabled" }
Lab.later = {} :: { { at: number, t: { [string]: any }, n: number } }

-- the head reflex test: three reflexes, a second apart, on someone lying there
function Lab.tick()
	local i = 1
	while i <= #Lab.later do
		local e = Lab.later[i]
		if S.tracked[e.t.handle] ~= e.t or C.blocked(e.t.handle) then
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

-- Test requests only live until the next world update. Back must never
-- turn a menu dismissal into a test on whoever is now under the crosshair.
Lab.back_until = -1
Lab.mods_down = false
Pd.BACK = { "B", 0x308588E6, 0x22A3B800, 0x156F7119 }
function Lab.back_pressed(): boolean
	local pin = vise.input.pad_is_down
	if pin then
		local ok, down = pcall(pin, "B")
		if ok and down == true then return true end
	end
	local input = UI and UI.input
	-- The UI kit processes Accept before Back in the same poll. On the
	-- next tick the menu can already be closed with an action still queued.
	return (M.open or #M.actions > 0) and input and input.held and input.held("back") or false
end

-- Some pads are visible only through the game's own menu controls.
function Lab.game_back(): boolean
	for i = 2, 4 do
		local ok, down = call("PAD::IS_CONTROL_PRESSED", "i32,u32->b", 0, Pd.BACK[i])
		if ok and down == true then return true end
	end
	return false
end

function Lab.cancelled(): boolean
	if S.real <= Lab.back_until or key_is_down(0x08) then return true end
	local pressed = vise.input.pad_just_pressed
	if pressed then
		local ok, hit = pcall(pressed, "B")
		if ok and hit == true then return true end
	end
	return Lab.game_back()
end

function Lab.request(source: string): boolean
	if not cfg.enabled or C.mode or not S.player or M.capturing or M.in_kb
		or not vise.native.available() or Lab.cancelled() then
		S.test_requested = false
		if cfg.log_hits then log("Reaction test cancelled (" .. source .. ")") end
		return false
	end
	S.test_requested, Lab.request_time, Lab.request_player = source, S.real, S.player
	return true
end

Lab.next_back_check = 0
function Lab.input(natives: boolean)
	if not natives then
		Lab.mods_down, S.test_requested = false, false
		return
	end
	local back = Lab.back_pressed()
	-- Only poll game controls for diagnostics when requested. The actual
	-- test checks the controls again regardless of the logging setting.
	if cfg.log_hits and not back and not C.mode and S.player and S.real >= Lab.next_back_check then
		Lab.next_back_check = S.real + 0.03
		back = Lab.game_back()
	end
	if back then
		if cfg.log_hits and S.real > Lab.back_until then
			log("Controller B / Back: reaction tests blocked")
		end
		Lab.back_until = S.real + 0.20
		S.test_requested = false
	end
	-- Require the keyboard modifiers first. A single remapped button
	-- producing three simultaneous events is not a deliberate shortcut.
	local ready = Lab.mods_down
	Lab.mods_down = not M.open and not M.paused and not M.in_kb and not M.capturing
		and cfg.enabled and not C.mode and key_is_down(0x11) and key_is_down(0x10)
	if ready and Lab.mods_down and vise.input.just_pressed("T") and key_is_down(0x54) then
		Lab.request("Ctrl+Shift+T")
	end
end

function Lab.run_test()
	local source = S.test_requested
	S.test_requested = false
	if (source ~= "Ctrl+Shift+T" and source ~= "Run test") or C.mode or not cfg.enabled
		or S.player ~= Lab.request_player or S.real - Lab.request_time > 0.20
		or M.open or M.paused or M.capturing or M.in_kb or Lab.cancelled() then return end
	local k = math.clamp(math.floor(cfg.test_kind), 1, #Lab.TESTS)
	local target = Scan.crosshair_ped()
	if target ~= nil then
		T.track(target)
	end
	local t = if target ~= nil then S.tracked[target] else nil
	local hp = if t then N.health(t.handle) else nil
	if t == nil or t.state ~= "watch" or hp == nil or not T.check_health(t, hp) then
		note("Test: aim at a person first")
		return
	end
	if t.mount or t.fall_air or N.getting_up(t.handle) then
		note("Let them finish moving before running a test")
		return
	end
	local name = Lab.TESTS[k]
	if name == "Cover face" and not cfg.ground_fight then
		note("Turn on Ground fight first")
		return
	elseif name == "Brace" and F.wall_ok ~= true then
		note("Wall and car checks unavailable. See vise.log")
		return
	end
	log("Reaction test started via " .. source .. " - " .. name)
	T.shot_dir(t)
	-- Both previews use the existing reaction code without applying a hit.
	if name == "Cover face" then
		if not N.ragdoll(t.handle, K.RELAX, 2300, 2700) then
			note("Couldn't start the ground animation")
			return
		end
		Fx.start(t, "cover", 2.2)
		note("Test: " .. name)
		return
	elseif name == "Brace" then
		F.start_rocked(t, false, true)
		note(if t.brace ~= "" then "Test: " .. name else "No support nearby. Staggering instead")
		return
	end
	if t.buffer <= 0 then t.buffer = 1 end
	T.own_t = S.now -- the mod's own way, not the game's
	if name == "Disabled" then
		if not T.Vd.test(t) then
			note("Not now. Pick someone who's standing")
			return
		end
	elseif name == "Head shot" then
		W.head_survivor(t, nil)
	elseif name == "Up and down" then
		t.wound_tag, t.head_kill, t.heavy = K.HEAD_BONE, true, true
		if W.can_clasp(t) then W.clasp_ready(t) end
		W.start_fade(t)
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
	elseif name == "Rubber body" or name == "Rubber head" then
		Nl.test(t, name == "Rubber head")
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
	if C.mode or (h and C.blocked(h)) then return end
	if h == nil then
		note("Aim at a person, then open the menu and try again")
		return
	end
	N.pain(h, id)
	note("Played sound id " .. tostring(math.floor(id)))
end

function Lab.sound_on_me(id: number)
	if C.mode then return end
	if S.player ~= nil then
		N.pain(S.player, id)
		note("Played sound id " .. tostring(math.floor(id)) .. " on you")
	end
end

function Lab.try_pack()
	local h = Scan.crosshair_ped()
	if C.mode or (h and C.blocked(h)) then return end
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
	if C.mode or (h and C.blocked(h)) then return end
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
	if C.mode or (h and C.blocked(h)) then return end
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
	["@Brutal"] = "Brutal goes past the defaults: every gun hits harder and knocks people down sooner (its values are on the Guns tab), and they hold on longer before they die, with more seizures, crawling and screaming, and more blood (harder on the PC). Loading a preset changes many settings; save yours first with Save as...",
	["@Standard (defaults)"] = "Resets gameplay to Standard. Your menu key, the menu look and your named saves are kept. To change only body and limb damage, use Standard shot damage on the Shots tab.",
	["@Finder"] = "'game list' means the game's own list of people nearby works. It never names more than 23, so the mod asks the people around you who's near them, too. 'everyone' means a newer VISE names them all at once. 'old finder' means the list can't be read right now, so the mod looks around you point by point. That misses many people.",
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
	["@Your files"] = "Every save is also a file, in mods/AgiisEuphoria/Saves in your VISE folder. To share one, send that file. To use one you got, put it in that folder and choose Look for new files, or start the game again. settings.json in the folder above is always a copy of your settings as they are now.",
	["@Criticals"] = "'on' means the game keeps the switch. 'came through' counts critical hits that happened all the same; the mod takes those as one very hard hit. 'not possible here' means your version of the game doesn't keep the switch.",
	blade_damage = "How much a stab does. The blood and the scream come at once, the rest when your arm is back: they flinch, buckle, go down or run. Hold someone or take them down with a knife, and the game finishes its move first. Its knife takedowns kill.",
	bleed_trails = "Bleeding people leave small drops on the ground while they move: walking, staggering, crawling. Worse wounds drip more often; an artery drips about twice a second.",
	buckle_on = "After a second or later wound the knees can buckle: they dip, catch themselves, stagger to the side and then either go down or keep going. The weaker they are, the more likely they go down.",
	crawl_force = "How far each pull of a crawl drags the body. The mod adjusts it by itself; this slider makes every pull stronger or weaker on top.",
	crawl_on = "Experimental. People lying on the ground drag themselves away from you with their arms, leaving drops of blood behind if they bleed. The mod learns the right strength on the first few.",
	daze_on = "Hard hits to the head can concuss: they get up staggering, hold the side of their head now and then, scream and moan, fall over, and some keep fighting.",
	death_buffer = "Hidden health keeps people alive while their wound plays out: a shot person can stagger, crawl or bleed out instead of dying at once. Off: the game decides who dies. Higher keeps them alive through bigger hits.",
	downed_finish = "How often a body shot finishes off someone already on the ground. Every further one makes it likelier, and the sixth always does. A stab does it three times as often, and a headshot nearly always. Arm and leg shots spare them if Limb hit spares is on.",
	drip_for = "Every punch to the head starts the time over. They drip wherever they go: fighting on, walking off, running, lying there. On the move that leaves a trail.",
	hurt_s = "Someone you shot or beat up doesn't walk off as if nothing happened: slow, limping, a stumble now and then, a hand on the wound (on the head after a headshot). More wounds make it worse and start the time over.",
	drip_kind = "Small uses the game's small blood marks (experimental). If you don't see any drops, pick Pool: small pools instead.",
	enabled = "Off lets everyone go, with their own health. Back on, the people around you are watched again after a few seconds. Ctrl+Shift+R also works outside the menu.",
	fall_on = "New in v7.3. A fall hurts, the higher the worse: broken bones, crying on the ground until they pass out, or out cold at once. Nobody dies on impact; some wake up screaming and die slowly. Water is safe.",
	fight_on = "Fist fights last longer and every punch gets a reaction: heads snap back, people stagger, get rocked, fall, cough blood, give up or come back for more. Holds end the way they do in the game: choke someone out and they're out.\n**Off:** the game's own fights. Punches, holds and knockouts work as they do without the mod; it only adds the blood.",
	fist_ko = "Ordinary punches can knock someone out instead of killing them. Near the end the game's own knockout can come too (the yellow hit marker); if it doesn't, the mod does it. A mounted finish has its own fatal chance: set it to 0% to keep those nonfatal too.",
	game_down = "The game has a state of its own for people who are badly hurt: disabled, on the ground and out of the fight, in the game's own animations. This is how often they go there instead of lying limp the mod's way. With body armor it's more often: at 50% about 9 in 10. Struggle, Reach out and Crawl away don't count for them. Try it with Main > Test > Disabled.",
	ground_fight = "Someone you tackle, throw or knock down stays there for about 4 seconds, so you can hit them (your attack button). Every hit gives you a little more time, up to 10 seconds. Walk away or take a gun and they get up. Once you are on top, keep using the attack button. It takes about two thirds of the punches a knockout does (Punches min and max), fewer when they're half out already. Then they stay down, even if you move away. While you hold someone, nothing pulls you apart until the knockout. Fight Club controls its own bouts.",
	guard_on = "The game calls some hits critical: whatever health is left, they cut it to a third, and its headshots kill on the spot. Your settings don't count then and no wound gets to play out. With this on, the mod switches that off for the people it watches, and the game's one-punch knockouts too in a fist fight, until they're nearly out. The badly hurt still get to the game's disabled state (Shots > Disabled state). When someone is let go, it goes back. The line below says if it works here.",
	guns_anywhere = "Experimental. Some places, like nightclubs, put your weapons away and won't let you pick one. With this on, the mod switches the game's weapon choice back on whenever the game switches it off, and writes that into vise.log. Some places also stop guns deeper inside the game, where a script can't reach: there this does nothing.",
	guns_on = "Each kind of gun hits in its own way: a pistol is weaker, a sniper rifle much stronger. The sliders below change headshots, body damage, knockdowns and bleeding per gun. 100% is the mod's normal.",
	head_instant = "The chance the first headshot kills on the spot. The gun in your hand changes it: a sniper's Headshot slider at 250% makes it 2.5 times as likely, one under 100% makes it less likely. Every headshot after that is much more likely to kill: see Headshots to kill. Someone lying on the ground or out cold mostly dies of the first.",
	hs_again = "Someone dying of a shot to the head often doesn't stay down. They come round, get up with a hand on the head, screaming and dripping blood, stagger a few steps and fall. After a few times they don't get up any more: a last seizure, and they die. Dies later decides how many die of it.",
	head_max = "Some people live through a headshot, but this one always kills. It counts for each person and doesn't start over when they get back up. At 1 every headshot kills.",
	head_reflex = "When a bullet hits the head, the nerves still fire: the hands snap up to protect the head and the knees jerk up, once, then the body goes limp. It also happens on people who just died. 50% is about every other head hit.",
	head_survive = "With this on, a headshot doesn't always kill. Some people live a while: they stand dazed holding their head, stumble off, seize or lie there crying. The Guns tab sets how deadly each gun's headshots are.",
	kill_allies = "The mod leaves your partner and the people in your group alone. They go down and get up the way they do without it. With this and Kill anyone on, the one you aim at or fight can be hurt and die like anyone else.",
	kill_anyone = "People the game protects can be hurt and die. Some protection can be seen and comes off right away. God mode can't be seen: when a hit of yours takes no health, it comes off then, and that hit counts. Turning this off gives living people their protection back. Be careful. A mission can fail if someone it needs dies.",
	ko_fist_min = "A knockout takes between this many and Punches max head punches (a body punch counts half, see Body punch counts). Fewer means short fights; more means long brawls. Standard is 10 to 15, Brutal 15 to 22.",
	late_limbs = "The game lets a body lose limbs until 10 seconds after they died. With this on, that goes on for as long as it lies there. Which weapons cut off what stays the game's choice. The line below says if it works here.",
	log_hits = "Writes each hit (body part, damage, what happened) into vise.log in the game folder. Turn it on when something looks wrong and send the log with your report.",
	missions = "The mod gives people hidden health and long reactions. A mission that waits for someone to fall, or puts them in a scene, can get stuck on that. So it rests while a story mission runs, and comes back after it. 'Spare story people' only leaves the people the mission brought alone; a mission can still go wrong then. If the mod seems off, look at the Euphoria line above: it says when it is paused.",
	menu_pause = "The world slows almost to a stop while the menu (or a box from it) is open, so nobody dies or runs off while you change things. It goes back to normal when you close it.",
	nearby_on = "The mod watches everyone within about 100 m before you shoot, up to 80 people, so they already have their hidden health and the very first shot gets a full reaction. People in cars are watched once they get out. Off: only people you aim at or hit are watched.",
	overkill_damage = "Hits bigger than this always kill at once, the way a shotgun blast up close or a sniper round would. Lower it for more instant deaths.",
	posture_chance = "A badly hurt brain can make an unconscious body stiffen, arms raised in front of the chest. This sets how often that happens before any seizure.",
	reflex_force = "How hard the hands and legs move in a head reflex. The mod learns the right strength on the first few; raise it if you hardly see it, lower it if limbs fly around.",
	revive_on = "Experimental. When the game kills someone outright with your shot, the mod can bring them back a moment later: they lie there, then get back up dazed, holding their head or dying on their feet.",
	seizure_chance = "Out cold, they may seize: legs stiff and straight, arms slowly rising and reaching out while they shake, grunting and gasping, then it fades out.",
	spine_chance = "The chance that a shot in the back, on the spine, paralyses the legs. Back shots that miss the spine do it far less often.",
	spine_on = "A bullet in the spine paralyses the legs: they drop at once and can't stand up again while you are near. They can still move their arms, cry and crawl.",
	sucker_chance = "Hit someone in the head who isn't fighting you yet: with this chance that first punch drops them out cold. From behind it is 1.5 times as likely. Once a fight is going, the game's own one-punch knockouts only count when they're nearly out.",
	survive_chance = "A shot that takes all their health: with this chance they go down alive (lying there, crying, maybe crawling) instead of dying at once.",
	test_kind = "Pick a reaction, aim at someone and select Run test. Outside the menu, hold Ctrl and Shift before tapping T. Back cancels pending tests.",
	trail_max = "Each bleeding person leaves at most this many drops. Drops never land on top of each other and only so many lie around one place, so the game stays smooth where people bled.",
	vise_menu = "New in v7.3.3, and back from v6: VISE's overlay (VISE's own key opens it: Insert as standard) shows an Agii's Euphoria window with every setting, tab by tab, in sections that fold, with a ? beside each setting for its text. Its own Window tab sets how big it opens. The game keeps running while it is open, so you can change something and watch what it does. Changes save like here, and this menu shows them the next time it opens.",
	w_shock = "Frozen in shock: they stand still, a hand pressed on the wound, staring at it, screaming for help or in pain, until the knees give out.",
	wound_on = "Each wound makes people weaker: they limp, aim and shoot worse, and slow down. Too many wounds and they give out: down on the ground or passed out.",
} :: { [string]: string }
--@END@
for _, list in { Nl.MORE, Pd.MORE } do
	for k, more in list do
		M.MORE[k] = more
	end
end
for g, name in { pi = "Pistol", sm = "SMG", ri = "Rifle", sg = "Shotgun", sn = "Sniper", ot = "Other guns" } do
	M.MORE[g .. "_head"] = name .. ": how deadly its headshots are. Under 100% more people live through one, and more of them on their feet: dazed, a hand on the head, stumbling off. Over 100% it also kills on the spot more often."
		.. (if g == "sg" then " Aim at the head from up close and it counts as one, also when the game says the pellets hit the body." else "")
	M.MORE[g .. "_body"] = name .. ": how much damage its bullets do to the body, arms and legs, on top of the Damage part of the Shots tab. Higher means fewer shots to bring someone down. Presets change this one."
		.. (if g == "sg" then " The closer you are, the sooner a shot to the body finishes someone on the ground." else "")
	M.MORE[g .. "_down"] = name .. ": how likely a hit knocks someone down (body or leg) or makes their knees buckle. Higher means more people drop after a hit."
	M.MORE[g .. "_bleed"] = name .. ": how much its wounds bleed: higher means faster bleeding, more drops on the ground, and bleeding out sooner."
end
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
M.was_kill_allies = cfg.kill_allies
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

M.NO_KIT = "The menu can't open: VISE's scripts/lib/ui_kit.luau is missing or damaged. Install VISE again."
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
		note(M.NO_KIT)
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
	if string.sub(id,1,7) == "compat_" then return C.info(id) end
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
		return if S.weapon_cls == "gun" and S.gun ~= nil then Nl.gun_text(GUN_NAMES[S.gun]) else "no gun"
	elseif id == "finder" then
		return Scan.finder_text()
	elseif id == "guard" then
		return Wp.guard_text()
	elseif id == "disabled" then
		return T.Vd.text()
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
		if Store.blocked then
			return "Read error - reload"
		elseif #Store.undo > 0 then
			return "Restore pending"
		elseif save_failed then
			return "Save failed - retrying"
		end
		return "agiis_euphoria.json"
	elseif id == "files" then
		return C.files.info()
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
	note(msg, if cfg.enabled then "green" else "off")
end

function M.preset_message(name: string): string
	return name .. (if cfg.enabled then " preset ON" else " selected (mod off)")
end

function M.standard_shots()
	local v = { gun_damage = DEFAULTS.gun_damage, limb_damage = DEFAULTS.limb_damage }
	for g in GUN_DEFAULTS do
		v[g .. "_body"] = DEFAULTS[g .. "_body"]
	end
	apply_values(v)
	M.after_load("Standard shot damage applied")
end

function M.load_defaults()
	local function go()
		apply_values(DEFAULTS)
		M.after_load(M.preset_message("Standard"))
	end
	if UI ~= nil and M.page ~= nil and UI.is_open(M.page) then
		M.ask("Load Standard", "Reset all gameplay settings to Standard? Your menu key and your saves stay.",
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
	M.after_load(M.preset_message(PRESETS[i].name))
end

-------------------------------------------------------------------------------------------------
-- Named saves: "Save as..." asks for a name (type it on the keyboard), each save is a row in the
-- Save tab (Enter loads it, F deletes it). Stored as "save:<name>", the names in "save_names".
-- The plugin keeps a file of each one, to share with friends (compat library, settingsFiles).
-------------------------------------------------------------------------------------------------
Sv.names = {} :: { string }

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

-- Keep the previous menu intact if the index is unavailable or damaged.
function Sv.read(): boolean
	Sv.list_ok = false
	local ok, raw = Store.read("save_names")
	if not ok or (raw ~= nil and (type(raw) ~= "string" or #raw > K.MAX_SAVES * 21 - 1)) then
		return false
	end
	local names, seen = {}, {}
	if raw and raw ~= "" then
		for _, name in string.split(raw, "|") do
			local id = string.lower(name)
			if #name == 0 or #name > 20 or string.find(name, "[=;%c]") or seen[id] or #names >= K.MAX_SAVES then
				return false
			end
			seen[id] = true
			table.insert(names, name)
		end
	end
	Sv.names = names
	Sv.list_ok = true
	return true
end

function Sv.current(): boolean
	if not Sv.list_ok or not Store.rollback() then
		return false
	end
	local ok, raw = Store.read("save_names")
	return ok and (raw == nil or type(raw) == "string") and (raw or "") == table.concat(Sv.names, "|")
end

-- Publish menu changes last.
function Sv.change(name: string, payload: string?, slot: string?): boolean
	if not Sv.current() then
		return false
	end
	local i = Sv.index(name)
	local names = table.clone(Sv.names)
	if i then
		name = names[i]
	end
	local key = "save:" .. name
	local changes = {}
	if payload == nil then
		if not i then
			return false
		end
		table.remove(names, i)
		-- Hide the name before removing its contents. On failure, restore both.
		table.insert(changes, {"save_names", table.concat(names, "|")})
		table.insert(changes, {key, nil})
	else
		if not Store.decode(payload, true) then
			return false
		end
		if not i then
			if #names >= K.MAX_SAVES or not Store.matches(key, nil) then
				return false -- never overwrite an unlisted preset
			end
			table.insert(names, name)
		end
		table.insert(changes, {key, payload})
		table.insert(changes, {"save_names", table.concat(names, "|")})
	end
	if slot then
		table.insert(changes, {slot, nil})
	end
	if not Store.commit(changes) then
		return false
	end
	Sv.names = names
	C.files.save(name, payload)
	return true
end

function Sv.save(text: string)
	local name = Sv.clean(text)
	if name == "" then
		note("Not saved: the name was empty")
		return false
	end
	local i = Sv.index(name)
	if i == nil and #Sv.names >= K.MAX_SAVES then
		note(string.format("Not saved: %d saves at most, delete one first", K.MAX_SAVES))
		return false
	end
	if i then
		name = Sv.names[i]
	end
	if not Sv.change(name, serialize()) then
		note("Preset not saved. Check VISE storage and the save list.")
		return false
	end
	M.rows_changed()
	note("Saved as \"" .. name .. "\"")
	return true
end

function Sv.load(name: string)
	local i = Sv.index(name)
	if not i or not Sv.current() then
		note("Preset list unavailable or changed. Reload Euphoria.")
		return false
	end
	name = Sv.names[i]
	local ok, saved = Store.read("save:" .. name)
	local n = if ok and type(saved) == "string" then deserialize(saved) else 0
	if n == 0 then
		note("Could not load \"" .. name .. "\". Settings unchanged.")
		return false
	end
	M.after_load(string.format("Loaded \"%s\" (%d settings)", name, n))
	return true
end

function Sv.delete(name: string)
	if not Sv.change(name, nil) then
		note("Preset not deleted. Check VISE storage and the save list.")
		return false
	end
	M.rows_changed()
	note("Deleted \"" .. name .. "\"")
	return true
end

-- v6 slots stay recoverable on collision, lack of space or any failed write.
function Sv.migrate()
	if not Sv.read() then
		log("saves: unreadable save list, leaving presets untouched")
		return false
	end
	if Store.blocked then
		return false
	end
	for n = 1, 3 do
		local slot, name = "slot" .. n, "Slot " .. n
		local ok, old = Store.read(slot)
		if not ok then
			log("saves: cannot read " .. slot)
		elseif old ~= nil then
			if type(old) ~= "string" or Sv.index(name) or not Sv.change(name, old, slot) then
				log("saves: kept " .. slot .. " in its original format")
			else
				log("saves: migrated " .. slot)
			end
		end
	end
	return true
end
Sv.migrate()

-- "Save as...": the menu closes, a box to type the name opens (Enter saves, Esc cancels)
function M.ask_name()
	if UI == nil or type(UI.keyboard) ~= "function" then
		for i = 1, K.MAX_SAVES do
			local name = string.format("Save %d", i)
			if not Sv.index(name) and Store.matches("save:" .. name, nil) then
				Sv.save(name)
				return
			end
		end
		note("Preset not saved. No free save name available.")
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
		Tg("enabled", "Mod on", "Ctrl+Shift+R also switches the mod.\n**Off:** the game's own reactions.\n**On:** takes a few seconds to start again."),
		Hd("Automatic compatibility"),
		In("compat_clubs", "Fight Club"),
		In("compat_state", "Euphoria"),
		In("compat_area", "Zone or mod"),
		In("compat_effects", "Hits observed"),
		In("watch", "Watching"),
		Ch("missions", "In missions", { "Pause the mod", "Spare story people", "Stay on" }, nil, "While a story mission runs. In cutscenes the mod always rests.\n**Pause the mod:** missions play as made.\n**Spare story people:** everyone else reacts."),
		Hd("Controls"),
		key_spec,
		Ch("pad_open", "Pad: hold", { "Off", "R1 + L1", "R1", "L1", "L2", "R2", "L2 + R2" }, nil, "Hold this on the controller and press the button below: this menu opens. B closes it.\n**R1 + L1:** hold both. L1 opens the weapon wheel too, so it can miss."),
		Ch("pad_press", "Pad: press", { "D-pad Up", "D-pad Down", "D-pad Left", "D-pad Right" }, nil, "What you press while you hold the button above.\n**D-pad Left:** with R1 it opens VISE's own menu too."),
		Tg("vise_menu", "In VISE menu", "These settings in VISE's overlay too (Insert): the game runs on behind it.\n**On:** change them as you watch.\n**Off:** only in this menu."),
		Tg("menu_pause", "Pause in menu", "Stops the world while this menu is open.\n**On:** nothing happens behind it.\n**Off:** the game runs on."),
		Tg("menu_pictures", "Game pictures", "Uses the game's own pictures in this menu.\n**On:** the game's look.\n**Off:** simple ones, steadier."),
		Hd("No limits"),
		Tg("kill_anyone", "Kill anyone", "People the game protects, god mode too, can be hurt and die.\n**Off:** they get their protection back."),
		Tg("kill_allies", "Allies too", "Kill anyone also counts your partner and your group, when you aim at them.\n**On:** they can die too.\n**Off:** they stay safe."),
		Tg("guns_anywhere", "Guns anywhere", "A try: keeps your weapon choice on where the game turns it off.\n**On:** it tries.\n**Off:** the game decides."),
		Hd("Test"),
		Ch("test_kind", "Test", Lab.TESTS, nil, "Pick a reaction, aim and select Run test. In gameplay, hold Ctrl and Shift, then tap T."),
		Ac("Run test", function()
			if Lab.request("Run test") then M.close_page() end
		end, "Closes the menu and plays the reaction picked above on the person you aim at."),
		Tg("log_hits", "Log hits", "Writes every hit and reaction into vise.log.\n**On:** for bug reports.\n**Off:** a short log."),
		Hd("Stats"),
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
		Pc("head_instant", "Instant death", "How often the first headshot kills on the spot.\n**Left:** most live.\n**Right:** most die at once."),
		Sl("head_max", "Headshots to kill", 1, 10, 1, "%.0f", "Nobody lives through more shots to the head than this.\n**Left:** one kills.\n**Right:** up to 10."),
		Pc("head_fatal_chance", "Dies later", "How often a headshot survivor dies later.\n**Left:** most make it.\n**Right:** most die in the end."),
		Pc("hs_again", "Keeps getting up", "Dying of a headshot: how often they keep getting up first.\n**Left:** never.\n**Right:** always."),
		Sl("hs_ups_min", "Gets up min", 1, 10, 1, "%.0f", "Fewest times they get up before they stay down.\n**Left:** fewer.\n**Right:** more."),
		Sl("hs_ups_max", "Gets up max", 1, 10, 1, "%.0f", "Most times they get up before they stay down.\n**Left:** fewer.\n**Right:** more."),
		Sec("hs_out_min_s", "Out between min", 1, 60, 0.5, "Shortest time out cold before they get up again.\n**Left:** up sooner.\n**Right:** out longer."),
		Sec("hs_out_max_s", "Out between max", 1, 60, 0.5, "Longest time out cold before they get up again.\n**Left:** up sooner.\n**Right:** out longer."),
		Pc("head_reflex", "Head reflex", "Head hit: hands snap up, legs jerk, even on the dead.\n**Left:** never.\n**Right:** every hit."),
		Sl("reflex_force", "Reflex strength", 20, 300, 10, "%.0f%%", "How hard that head reflex is.\n**Left:** a small twitch.\n**Right:** a violent jerk.", 100),
		Wt("w_hs_stand", "Stand dazed", "Headshot survivor: stands dazed, a hand on the head.\n**Left:** never.\n**Right:** more often."),
		Wt("w_hs_seize", "Drop and seize", "Headshot survivor: drops and has a seizure.\n**Left:** never.\n**Right:** more often."),
		Wt("w_hs_stumble", "Stumble off", "Headshot survivor: stumbles away, brain-damaged.\n**Left:** never.\n**Right:** more often."),
		Wt("w_hs_down", "Down, crying", "Headshot survivor: lies on the ground, crying.\n**Left:** never.\n**Right:** more often."),
		Sec("head_min_s", "Hold on min", 1, 30, 0.5, "Shortest time a headshot survivor stays up.\n**Left:** drops sooner.\n**Right:** up longer."),
		Sec("head_max_s", "Hold on max", 1, 30, 0.5, "Longest time a headshot survivor stays up.\n**Left:** drops sooner.\n**Right:** up longer."),
		Tg("head_stumble", "Sway, stumble", "Headshot survivors on their feet sway and stumble.\n**On:** they stagger.\n**Off:** they stand firm."),
		Tg("revive_on", "Revive catch", "Experimental. Some killed outright get back up.\n**On:** more live.\n**Off:** game deaths."),
		Hd("Damage"),
		Sl("gun_damage", "Body shot damage", 0, 100, 1, "%.0f%%", "Bullet damage to the body, every gun. Each gun's own is on the Guns tab.\n**Left:** more shots to kill.\n**Right:** more damage.", 100),
		Sl("limb_damage", "Arm/leg damage", 0, 100, 1, "%.0f%%", "Bullet damage to arms and legs, every gun. Standard is 38%.\n**Left:** less damage.\n**Right:** more damage.", 100),
		Ac("Standard shot damage", M.standard_shots, "Body shots 46%, arms and legs 38%, every gun's Body damage back to standard. Keeps the rest."),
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
		Sec("hurt_s", "Stay hurt", 0, 300, 10, "Shot or beaten up: this long they walk hurt, slow and wobbly.\n**Left:** fine at once.\n**Right:** 5 minutes."),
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
		Pc("game_down", "Disabled state", "How often the badly hurt go to the game's own disabled state.\n**Left:** never.\n**Right:** always."),
		In("disabled", "Works here"),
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
		Hd("Non-lethal"),
		Tg("rub_on", "Rubber bullets", "The game's rubber ammo hurts and knocks out.\n**On:** nobody dies of it.\n**Off:** it kills like real bullets."),
		Sl("rub_min", "Hits min", 1, 20, 1, "%.0f", "Fewest rubber bullets to knock someone out.\n**Left:** out at once.\n**Right:** takes a lot."),
		Sl("rub_max", "Hits max", 1, 20, 1, "%.0f", "Most rubber bullets to knock someone out.\n**Left:** quick knockouts.\n**Right:** they last."),
		Pc("rub_head", "Head: out cold", "How often a rubber bullet to the head knocks them out at once.\n**Left:** dazed instead.\n**Right:** always."),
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
		Tg("guard_on", "Block criticals", "The game's critical hits kill whatever you set here.\n**On:** blocked on people the mod watches.\n**Off:** the game decides."),
		In("guard", "Criticals"),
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
		Tg("stab_down", "Stab on the ground", "With a knife, cleaver or machete you stab whoever lies there, also the dead.\n**On:** you stab.\n**Off:** you mostly stomp."),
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
		Tg("ground_fight", "Ground fight", "Someone you take down stays there a few seconds so you can hit them. From on top you can knock them out.\n**Off:** the game's own ground fights."),
		Pc("mount_fatal", "Mounted fatal chance", "Chance a completed mounted finish kills instead of knocking them out. Rolled once per finish.\n**0%:** always a knockout."),
		Pc("give_up", "Gives up", "How often a beaten fighter gives up: begs, backs off or limps away.\n**Left:** fights on.\n**Right:** quits early."),
		Pc("round_two", "Round two", "How often someone who gave up comes back for more.\n**Left:** never.\n**Right:** often."),
		Pc("escalate", "Pulls a weapon", "How often a losing hothead pulls a weapon on you.\n**Left:** never.\n**Right:** often."),
		Pc("punch_disarm", "Punch disarms", "How often a punch knocks their weapon away.\n**Left:** never.\n**Right:** often."),
		Pc("aftermath", "Aftermath", "After a beating: they stagger, lie there, call for help or limp off.\n**Left:** rarely.\n**Right:** always."),
		Hd("Knockouts"),
		Tg("ko_on", "Knockouts", "Enough hits to the head knock people out cold.\n**On:** knockouts.\n**Off:** only the game's own."),
		Tg("fist_ko", "Fist knockouts", "Ordinary punches knock people out instead of killing them. Mounted finishes use Mounted fatal chance."),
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
		Tg("face_drips", "Face drips", "A beaten face keeps dripping blood on the floor, also when they walk off.\n**On:** drips.\n**Off:** none."),
		Sl("drip_hits", "Drips from", 2, 60, 1, "%.0f", "Face punches before it starts to drip.\n**Left:** sooner.\n**Right:** later."),
		Sl("drip_every", "Drip every", 0.5, 10, 0.5, "%.1f s", "Seconds between two drops.\n**Left:** drips fast.\n**Right:** now and then."),
		Sl("drip_for", "Drips for", 5, 300, 5, "%.0f s", "How long it keeps dripping after your last punch to the head.\n**Left:** seconds.\n**Right:** 5 minutes."),
		Sl("drip_max", "Drops each", 1, 100, 1, "%.0f", "The most drops one face leaves.\n**Left:** a few.\n**Right:** 100."),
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
		Hd("Bodies"),
		Tg("corpse_bleed", "Bodies bleed", "Bodies bleed: shots into them, pools under them.\n**On:** they bleed.\n**Off:** they don't."),
		Tg("late_limbs", "Dismember any time", "How long you can cut up a body.\n**On:** as long as it lies there.\n**Off:** 10 seconds, like the game."),
		In("compat_limbs", "Works here"),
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
			flush_settings(true)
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
		end, "Loads Brutal: guns hit harder, people hold on longer, more blood."),
		Ac("Standard (defaults)", M.load_defaults, "Resets all gameplay settings to Standard after confirmation. Keeps your key and named saves."),
		Hd("Sharing"),
		In("files", "Your files"),
		Ac("Look for new files", function()
			C.files.look()
		end, "Adds saves you got from someone. Put their files in mods/AgiisEuphoria/Saves first."),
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

-- Apply the same slider limits at startup as when importing a preset. Keep
-- the original on disk until the user saves or an upgrade completes.
for key, bounds in RANGE do
	local value = cfg[key]
	if type(value) == "number" and (value < bounds[1] or value > bounds[2]) then
		cfg[key] = math.clamp(value, bounds[1], bounds[2])
		log("settings: limited " .. key .. " to its menu range")
	end
end
if cfg.menu_vk < 0 or cfg.menu_vk > 255 or cfg.menu_vk % 1 ~= 0 then
	cfg.menu_vk = DEFAULTS.menu_vk
	log("settings: invalid menu key, using F1")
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
	local label = if spec.key == "enabled" then "Agii's Euphoria" else (spec.label or spec.key)
	local value, display = v, ""
	if spec.k == "s" then
		value = v / spec.scale
		display = string.format(spec.fmt or "%g", v)
	elseif spec.k == "c" then
		value = if spec.values ~= nil then spec.values[v] else v
		display = spec.options[v]
	else
		display = if v then "ON" else "OFF"
	end
	if cfg[spec.key] == value then return end
	cfg[spec.key] = value
	pending_save = true
	-- A held direction updates the same line. No queue or log entry per step.
	note(label .. "  " .. display, if value == false then "off" else "green", true)
end

function M.make_row(spec: { [string]: any }): any
	local k = spec.k
	if k == "h" then
		return UI.header(spec.label)
	elseif k == "i" then
		-- VISE scrolls only to a selectable row. An action with no callback
		-- is focusable and read-only, even after the final toggle on a tab.
		return UI.action(spec.label, nil, { badge = M.info_text(spec.id) })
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
			if not Sv.list_ok then
				table.insert(out, In("none", "Cannot read save list"))
			elseif #Sv.names == 0 then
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
		e[2].badge = M.info_text(e[1])
	end
end

-- Use the menu's in-game sprites. The VISE overlay can start several seconds
-- later, or be unavailable. Keep short setting feedback separate from the
-- compatibility popup so scrolling a slider cannot overwrite a detection.
M.notice_colors = {
	green = { ink = { 108, 255, 160, 1 }, bg = { 4, 36, 24, 0.96 } },
	off = { ink = { 255, 204, 115, 1 }, bg = { 43, 30, 17, 0.96 } },
	info = { ink = { 255, 197, 221, 1 }, bg = { 38, 19, 39, 0.96 } },
}

function M.can_draw_popup(): boolean
	if M.notice_hud and not M.notice_error and UI.draw.backend() == "game" then return true end
	if type(vise.ui.draw_text) ~= "function" or type(vise.ui.draw_rect) ~= "function"
		or type(vise.ui.viewport_size) ~= "function" then return false end
	local ok, available = pcall(vise.ui.available)
	return not ok or available == true
end

function M.notice_text(): string?
	local active = S.real < S.note_until and S.note_text ~= ""
	if M.capturing then
		local hint = "Press a new menu key (Esc keeps " .. vk_name(cfg.menu_vk) .. ")"
		return if active then hint .. "   -   " .. S.note_text else hint
	end
	return if active then S.note_text else nil
end

function M.draw_notices(in_menu: boolean)
	local draw = UI.draw
	local text = M.notice_text()
	local popup = S.compat_popup
	if not text and (in_menu or not popup or not popup.visible) then return end
	local sw = draw.width()
	if text then
		-- Fit the header above the tabs, including compact density.
		local g = UI.look.page
		local h = if in_menu then math.min(42, g.tab_y - 16) else 48
		local y = if in_menu then math.max(6, g.title_cap_top + (g.title_cap - h) / 2) else 38
		local color = M.notice_colors[S.note_tone or "info"]
		local cap = if in_menu then 17 else 20
		local size = draw.cap_size(cap, "bold")
		local limit = sw * 0.65
		local w = math.min(limit, draw.measure(text, size, "bold")) + 40
		local x = sw - w - 36
		draw.rect(x, y, w, h, color.bg)
		draw.rect(x, y, 4, h, color.ink)
		draw.text(text, x + 21, y + (h - cap) * 0.5, { face = "bold", size = size,
			capline = true, color = color.ink, max_width = limit })
	end
	if not in_menu and popup and popup.visible then
		local color = M.notice_colors[popup.tone]
		local title = draw.cap_size(24, "bold")
		local body = draw.cap_size(16, "plain")
		local limit = sw * 0.85 - 94
		local w = math.min(limit, math.max(draw.measure(popup.title, title, "bold"),
			draw.measure(popup.detail, body, "plain"))) + 94
		local x, y = (sw - w) / 2, draw.height() * 0.12
		draw.rect(x, y, w, 94, color.bg)
		draw.rect(x, y, 5, 94, color.ink)
		if popup.tone == "green" then
			draw.line(x+23, y+46, x+33, y+56, 4, color.ink)
			draw.line(x+33, y+56, x+52, y+35, 4, color.ink)
		else
			draw.rect(x+34, y+32, 5, 19, color.ink)
			draw.rect(x+34, y+56, 5, 5, color.ink)
		end
		draw.text(popup.title, x+68, y+19, { face="bold", size=title, color=color.ink, capline=true, max_width=limit })
		draw.text(popup.detail, x+68, y+57, { face="plain", size=body, color=color.ink, capline=true, max_width=limit })
	end
	M.notice_frame = S.real
end

function M.paint_notices(in_menu: boolean)
	if M.notice_error or not M.notice_hud or UI.draw.backend() ~= "game" then return end
	local ok, err = pcall(M.draw_notices, in_menu)
	if not ok then
		M.notice_error = true
		log("Using overlay notifications after a drawing error: " .. tostring(err))
	end
end

-- The kit draws one sprite per letter and stops at 360. While a popup is
-- visible, leave space for the controller hints drawn after the detail.
function M.notice_detail(body: string, used: number): string
	local room = 338 - used
	if room >= #body or room >= #string.gsub(body, "[%s*]", "") then return body end
	local first = string.match(body, "^[^\n]+") or ""
	if room >= #string.gsub(first, "[%s*]", "") then return first end
	local words = {}
	for word in string.gmatch(first, "%S+") do
		if #word + 3 > room then break end
		table.insert(words, word)
		room -= #word
	end
	return if #words > 0 then table.concat(words, " ") .. "..." else ""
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
		-- The page paints its backdrop over ordinary HUD pieces.
		M.paint_notices(true)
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
				local body = tostring(d.body)
				if M.notice_frame == S.real then
					body = M.notice_detail(body, draw.count())
					if body == "" then return end
				end
				draw.rect(x, G.rule_y, G.rule_solid, G.rule_h, C.pink)
				parts.body(body, x, G.body_cap_top, math.min(G.detail_w, draw.width() - G.body_right - x))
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
	local want = cfg.enabled and not C.mode and cfg.menu_pause and M.open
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
	if type(UI.hud) == "function" and type(UI.draw) == "table" and type(UI.draw.backend) == "function" then
		M.notice_hud = UI.hud(function()
			if not (M.page and UI.is_open(M.page)) and not (M.sub and UI.is_open(M.sub)) then
				M.paint_notices(false)
			end
		end)
	end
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

-- The controller (Main > Pad: hold, Pad: press) is in lib/agiis_euphoria_compat.luau.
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
	local grey = pcall(vise.ui.push_color, "text" :: "text", 0.62, 0.62, 0.68, 1.0)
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

-- A callback may replace a record (revive) or remove it mid-update. Only
-- visit the original record once and reuse the storage on the next frame.
T.work = table.create(K.MAX_TRACKED) :: {any}
local function release_all(reason: string?)
	-- Discard old retries before releasing live records. Nothing may write
	-- these snapshots on a later tick, re-enable or unload.
	for h in T.cleanup do
		T.hold(h, true)
	end
	for _, t in S.tracked do
		local ok, err = pcall(T.forget, t, true, reason or "disable")
		if not ok then
			T.hold(t.handle, true)
			log_once("release_npc", "could not release an NPC: " .. tostring(err))
		end
	end
	table.clear(S.tracked)
	table.clear(T.work)
	table.clear(Scan.neighbours)
	S.count = 0
	S.shot_t, S.melee_t, S.next_weapon = -99, -99, 0
	S.melee_target = nil
	P.sn_c, Scan.far_h, Scan.sn_h = nil, nil, nil
	S.test_requested = false
	table.clear(S.pushes)
	table.clear(S.corpses)
	table.clear(S.corpse_set)
	table.clear(B.fresh)
	table.clear(S.reject)
	table.clear(S.reflexes)
	table.clear(Lab.later)
	if reason == "zone" and M.paused then
		M.paused = false
		S.slowmo_until = -1
		call("MISC::SET_TIME_SCALE", "f32->", 1.0)
	end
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
	local own = S.tracked[S.player]
	if own then
		T.forget(own, true, "idle") -- you switched to someone the mod was watching
	end
	T.sweep_holds()
	T.sweep_counted()
	local okg, errg = pcall(Rl.guns)
	if not okg then
		log_once("guns_anywhere", "guns anywhere failed: " .. tostring(errg))
	end
	-- the person you aim at first, then along the crosshair, within reach and around you (every
	-- update with a gun out or right after shooting: watched before the shot lands)
	Scan.aim()
	local cam, cx, cy, cz, fx, fy, fz = Scan.cam_ray()
	if cam then
		Scan.crosshair(cx, cy, cz, fx, fy, fz)
		Scan.aimed(cx, cy, cz, fx, fy, fz)
		Scan.far(cx, cy, cz, fx, fy, fz)
		if S.nl == "rubber" then Nl.aim(cx, cy, cz, fx, fy, fz) end
	end
	Scan.melee()
	if not Scan.nearby() and (S.weapon_cls == "gun" or S.now - S.shot_t < 10 or S.wtick % 2 == 0) then
		Scan.near()
	end
	Scan.road()

	if S.test_requested then
		Lab.run_test()
	end
	local okl, errl = pcall(Lab.tick)
	if not okl then
		log_once("labtick", "test failed: " .. tostring(errl))
		table.clear(Lab.later)
	end

	local list = T.work
	local odd = S.wtick % 2
	for h, t in S.tracked do
		-- quiet people every other update, everyone else every update (falling: every update)
		if T.due(h, t, odd) then
			table.insert(list, t)
		end
	end
	for _, t in list do
		local h = t.handle
		if S.tracked[h] == t then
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
	table.clear(list)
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
		for h, at in S.revived do
			if S.now - at >= 60 then S.revived[h] = nil end
		end
		for h in T.tries do
			if not N.exists(h) then T.tries[h] = nil end
		end
	end
end

local function beat(dt: number?)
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
			note(if cfg.enabled then "Agii's Euphoria ON" else "Agii's Euphoria OFF", if cfg.enabled then "green" else "off")
		end
	end

	if natives then
		local ok_p, ped = call("PLAYER::PLAYER_PED_ID", "->h")
		S.player = if ok_p and valid(ped) then ped else nil
		C.refresh(release_all, S.world_acc + step >= 0.75 / K.WORLD_HZ)
	else
		C.suspend_notice()
	end
	Lab.input(natives)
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

	if S.real >= retry_save_at then
		if pending_save then
			flush_settings(false)
		elseif #Store.undo > 0 then
			Store.rollback()
			retry_save_at = if #Store.undo > 0 then S.real + 5 else 0
		end
	end

	if M.open or M.paused or M.capturing or M.in_kb or not natives then
		S.test_requested = false
		Lab.mods_down = false
	end
	if not natives then
		return
	end

	if S.player and not M.announced then
		M.announced = true
		local keys = vk_name(cfg.menu_vk) .. Pd.text()
		log(string.format("Agii's Euphoria v%s by Agnar ready (menu: %s, Ctrl+Shift+R on/off, Ctrl+Shift+T test)", VERSION, keys))
		C.hello(keys, if UI == nil then M.NO_KIT else nil)
		if upgraded and not pending_save and not save_failed then
			log(string.format("settings updated to v%s: %d of yours kept, %d old defaults renewed", VERSION,
				kept_settings, renewed_settings))
		end
	end

	-- Blood-only mode never enters world_update, hotkey tests, health
	-- restoration, time effects, the death handler or the knockout system.
	if C.mode then
		S.test_requested = false
		C.tick()
		M.was_enabled = cfg.enabled
		return
	end
	C.tick()

	if S.slowmo_until > 0 and S.real >= S.slowmo_until then
		S.slowmo_until = -1
		if not M.paused then
			call("MISC::SET_TIME_SCALE", "f32->", 1.0)
		end
	end

	T.retry_cleanup(false)
	local protect_allies = M.was_kill_allies and not cfg.kill_allies
	if (M.was_kill_anyone and not cfg.kill_anyone) or protect_allies then
		Rl.grp_t = -1
		for _, t in S.tracked do
			if t.unprot and (not cfg.kill_anyone or Rl.ally(t.handle)) then
				Rl.restore(t)
			end
		end
	end
	M.was_kill_anyone = cfg.kill_anyone
	M.was_kill_allies = cfg.kill_allies
	if M.was_enabled and not cfg.enabled then
		release_all()
	end
	M.was_enabled = cfg.enabled
	if not cfg.enabled or S.player == nil then
		S.test_requested = false
		return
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
end
C.stand_by(vise.on_tick, beat, release_all)

vise.on_unload(function()
	pcall(release_all)
	pcall(C.limbs.stop)
	if M.paused then
		M.paused = false
		call("MISC::SET_TIME_SCALE", "f32->", 1.0)
	end
	if UI ~= nil then
		if M.notice_hud then
			pcall(M.notice_hud.remove, M.notice_hud)
			M.notice_hud = nil
		end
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
	if not Store.rollback() then
		log("storage restore still incomplete at unload")
	elseif pending_save and not save_settings() then
		log("settings not saved at unload")
	end
end)

-------------------------------------------------------------------------------------------------
-- On screen: picking the menu key, and short messages
-------------------------------------------------------------------------------------------------
vise.ui.on_hud(function()
	if M.notice_frame == S.real or (M.notice_hud and not M.notice_error and not C.stalled and UI.draw.backend() == "game") then
		return
	end
	local text = M.notice_text()
	local popup = S.compat_popup
	if not text and not (popup and popup.visible) then return end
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
	local function line(msg: string, y: number, tone: string?)
		local color = M.notice_colors[tone or "info"]
		local ink, bg = color.ink, color.bg
		local okm, tw, th = pcall(vise.ui.measure_text, msg)
		tw = if okm and type(tw) == "number" then tw else #msg * 7
		th = if okm and type(th) == "number" then th else 16
		local x = ((vw :: number) - tw) / 2
		vise.ui.draw_rect(x - 18, y - 10, tw + 36, th + 20, bg[1]/255, bg[2]/255, bg[3]/255, bg[4], 6)
		vise.ui.draw_rect(x - 18, y - 10, 4, th + 20, ink[1]/255, ink[2]/255, ink[3]/255, 1, 2)
		vise.ui.draw_text(x, y, msg, ink[1]/255, ink[2]/255, ink[3]/255, 1)
	end
	if text then line(text, vh * 0.045, S.note_tone) end
	if popup and popup.visible and not M.open then
		line(popup.title .. "\n" .. popup.detail, vh * 0.12, popup.tone)
	end
end)
