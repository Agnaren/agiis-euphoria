# Agii's Euphoria for GTA VI

**Brutal, dramatic ragdoll and injury reactions, as a VISE script.**

Made by **Agnar**, with some help from Claude.

People react to bullets, punches and cars like people: they stagger, grab their wounds, freeze in
shock, fight to stay on their feet, crawl away, bleed, beg, pass out, and die slowly, or live. In a
fist fight they hit back, get up again and end up out cold or concussed.

> **This is the beta of 7.8.1.** The new parts are checked on the PC, but they haven't been tested in the
> real game yet, so you may find bugs. Get the
> [beta](https://github.com/Agnaren/agiis-euphoria/releases/tag/v7.8.1-beta), or the last finished version,
> [7.6.4](https://github.com/Agnaren/agiis-euphoria/releases/tag/v7.6.4).

## New in 7.8.1

- **The menu can be read on a PS5.** With VIModLoader beta 0.35 and older it was white with white words on
  it. See [On a PS5](#on-a-ps5). On a PC it looks the same as before.

## New in 7.8.0

- **Stab people on the ground:** with a knife, a cleaver or a machete you stab whoever lies there, also
  the dead. Before, you mostly stomped on them. Switch it off with **Fights > Stab on the ground**.
- **Cut up bodies any time:** the game stops that 10 seconds after someone dies. Now a body can lose limbs
  for as long as it lies there. Switch it off with **Blood > Dismember any time**.
- **Everyone near you is watched:** within about 100 m and up to 80 people, before you shoot. The game's
  own list never names more than 23, so in a crowd Agii missed some of them.
- **Nobody is let go of:** when the game changed someone's health, Agii ignored them for a few seconds,
  and your shots only did what they do without the mod. Now it keeps watching them.
- **The game's own disabled state:** people who are badly hurt can end up on the ground and out of the
  fight, in the game's own animations. Before, they only lay there limp and bled.
- **With body armor most of them do:** about 9 in 10 of those who go down from shots to the body or the
  legs, and about half of those who live through a headshot.
- **You set how often** with **Shots > Disabled state**. To see it right away, use **Main > Test >
  Disabled**.

## New in 7.6.4

- **People finish getting up:** in a fist fight they often passed out or were knocked over in the middle
  of it. Now only a bullet or their death stops them, and they go down about half as often.
- **Knives and holds work:** nobody gets thrown off their feet in the middle of a stab, and grabs, holds
  and takedowns play out to the end. The game's own knife takedowns kill.
- **Nobody is unkillable:** the game rounds people's health, and Agii then stopped watching them. Quick
  shots at someone who was just going down count now too.
- **A few more people live through a headshot:** with a pistol, the first one kills about 3 in 5 on
  Standard and on Brutal, and the second always.
- **Brutal is strong again:** every gun does more damage than on Standard. People go down sooner and
  still hold on longer before they die.

## New in 7.6.3

- **People react to your shots again:** it could take minutes until Agii noticed anyone. Now it watches
  the people near you within a second, and whoever you aim at further away.
- **Better fist fights:** a knockout takes 10 to 15 punches to the head on Standard and 15 to 22 on
  Brutal. Take someone down, and they stay there for a few seconds, so you can keep hitting.
- **Hurt people look hurt:** nobody strolls off after a beating or a bullet. They limp, stumble and
  hold what hurts, or they come back at you.
- **Up again, and down again:** someone dying of a headshot gets up with a hand on the head, screaming
  and dripping blood, staggers a few steps and passes out. After a few times they stay down, have a
  last seizure and die. The **Shots** tab sets how often.

## New in 7.6.0

- **Nobody is invincible:** fire, explosions and bullets from other people count in full. If an error
  stops the mod, it lets everyone go and starts again.
- **Your partner and your group are left alone,** so they fight and follow you the way they should.
- **Grabs, clinches and carrying:** Agii waits until you let go. Someone you shoot while you hold them
  bleeds, but stays in the hold.
- **Rubber bullets don't kill any more:** load the game's rubber ammo and people flinch, lose their
  breath, buckle and end up out cold, but nobody bleeds or dies of it. See **Guns > Rubber bullets**.
- **On a controller, R1 + D-pad Up opens the menu.** Pick your own buttons with **Main > Pad: hold**
  and **Pad: press**. A green message says when the mod is ready.

## Also new since 7.5.6

- **They stay down, and they stay hurt:** people who get up walk off slow and wobbly, with a hand on
  the wound or on their head.
- **Blood trail:** a beaten face keeps dripping when you stop hitting, so someone who walks off
  leaves a trail.
- **Holds work like in the game:** choke someone out, also in the middle of a fight. **Better fist
  fights: Off** gives you the game's own fight.
- **Bodies lie still:** no more spinning or sliding off after they die.
- **Missions and cutscenes:** Agii rests while they run, so they play the way they were made.
- **Your saves are files:** send one to a friend, or put theirs in the folder.

Want to see it right away? Open **F1 > Main > Test**, pick **Disabled**, **Up and down**,
**Concussion**, **Rubber body** or **Brace**, aim at someone and choose **Run test**.

## Fight Club Compatibility

Fight Club VI compatibility is automatic. Agii leaves the health bar and
knockouts to Fight Club and keeps the visual blood effects. Outside the ring,
Standard lets people take a few more shots. The menu shows a confirmation
when you change a setting.

[Download the beta](https://github.com/Agnaren/agiis-euphoria/releases/tag/v7.8.1-beta)
or read the [full changelog](CHANGELOG.md). **Updating? Copy both folders.**

## What it does

- **Shots:** head, neck, heart, chest, belly, spine, arms and legs all play out differently. Some
  live through a first headshot: dazed, stumbling, seizing, or getting up again and again until they
  can't. Every wound makes it worse: a limp, a worse aim, groaning, until they go down or pass out.
- **Disabled:** the badly hurt can end up in the game's own disabled state, most of all with body
  armor. Some bleed out, and others get back up.
- **Guns:** pistols, SMGs, rifles, shotguns and snipers each have their own deadliness, damage,
  knockdown and bleeding.
- **Rubber bullets:** the game's rubber ammo hurts and knocks out, and people wake up sore. The stun
  gun leaves no wound.
- **Snipers:** a headshot drops them dead where they stand, and no sniper hit throws anyone. A body
  hit puts them down on the spot, or into a wall or car close behind them: they stumble back into
  it, hold themselves up a moment, slide down and sit there dying. Works at any range.
- **Panic and shock:** someone you shoot may run off screaming, drop the gun and charge at you,
  wander off crying for help, or freeze with a hand on the wound.
- **Fist fights:** fighter types, stamina, jelly legs, sucker punches, grabbing a car or a wall,
  giving up, round two, a beaten face that drips.
- **Knives and holds:** a stab bleeds and they scream at once, and the rest shows when your arm is
  back. The game's own holds and takedowns play out to the end. On the ground you stab, too.
- **Knockouts:** the arms rise slowly and lock stiff, then a seizure, then still. Many wake up later
  and walk around hurt. The game's own knockouts, with the yellow hit marker, play out the same way.
- **Head reflex:** a head hit makes the hands snap to the head, even on the dying and the just-killed.
- **Blood:** wounds bleed, drip as people move, and people bleed out. Blood on the ground is kept
  light so the game runs well on any PC (turn it up in the Blood tab).
- **Bodies:** they bleed, lie still, and can lose limbs for as long as they lie there. The game stops that
  after 10 seconds.
- **Cars:** what happens to someone you hit depends on how fast you were going.
- **Falls:** a fall from a height hurts by how high it was: a broken leg that gives way, a broken
  arm held to the body, lying there crying until they pass out, or out cold at once. Nobody dies on
  impact, but some wake up screaming and die slowly. Falls into water are safe.
- **Still hurt when they get up:** slow, limping, swaying, a hand on the wound, for as long as you set.
- **No limits (off by default):** Kill anyone lets you hurt and kill people the game protects, god
  mode too. Turn it off and they get their protection back. Leave it off during missions, because
  a character the mission needs could die. Your partner and your group are only hurt with Allies too on.
- **In-game menu (F1, or R1 + D-pad Up on a controller):** every setting explained in plain words,
  named saves, ready-made setups (Realistic, Cinematic, Brutal), the same settings in a window in
  VISE's own overlay, and every save as a file you can send to a friend.

## Requirements

Use **VISE 0.9.0 or newer** for Windows x64 with its `scripts/lib` folder. This version is
checked with 0.9.0 and 0.9.10. The helper
uses the VISE plugin event bus (ABI 1.3 or newer). Fight Club VI is optional.

## Install

1. Close the game. If updating, back up your Agii files and
   `scripts/.data/agiis_euphoria.json` outside the game folder.
2. Download **Agiis-Euphoria-v7.8.1-beta.zip** from the release assets. Merge
   `plugins` and `scripts` into the game folder containing `vise_core.dll`.
   Keep the other VISE files. Replace all four matching files together.
   - `plugins/AgiisCompatibility.asi`
   - `scripts/agiis_euphoria.luau`
   - `scripts/lib/agiis_euphoria_reactions.luau`
   - `scripts/lib/agiis_euphoria_compat.luau`
3. Start the game and press **F1**. On a controller, hold R1 and press D-pad Up.

The GitHub source archives are for developers. The release ZIP includes
the compiled helper and the install folders. See [README.txt](README.txt)
for controls, updating and removal.

### On a PS5

[VIModLoader](https://github.com/flashierpeak/VIModLoader) can run this mod on a PS5. Its own page says what
you need and which versions of the game it knows. I can't test on a PS5 myself, so tell me how it goes. In
`/data/GTAVI-MODS`:

| From | Copy it to |
|---|---|
| VISE: `plugins/vise-luau.asi` | `VISE/plugins/vise-luau.asi` |
| VISE: the whole folder `scripts/lib` | `VISE/scripts/lib/` |
| this mod: the folders `scripts` and `plugins` | `AgiisEuphoria/scripts/` and `AgiisEuphoria/plugins/` |

Hold **R1** and press **D-pad Up** to open the menu, or hold the **touchpad** and press **D-pad Up**. The
SuperGTA mod uses R1 + D-pad Up too. If you changed VISE's `ui_kit_draw.luau` to be able to read the menu,
you can put the original back.

## Missions and cutscenes

While a story mission or a cutscene runs, Agii rests. It gives people hidden health and long
reactions, and a mission that waits for someone to fall can get stuck on that. The **Euphoria**
row in **F1 > Main** says when it is paused, and it comes back by itself.

**Main > In missions** has three choices: **Pause the mod** (standard), **Spare story people**
(only the people the mission brought are left alone) and **Stay on**. In cutscenes it always rests.

## Fight Club VI

Agii shows **Fight Club compatibility detected** in green for five seconds
once the character is visible in gameplay and the DLL has loaded. Protection
starts immediately. Loading screens, character switches and the F1 menu delay
the message. If Agii is off or only the file is present, an amber status
explains why. The green check confirms that Agii enabled protection.
**F1 > Main** shows **Fight Club** as **Auto**, then **Euphoria** changes
to **Blood only** near a ring. No compatibility settings are needed.
The master switch and Blood settings
still apply. A compatible VISE script also gets one notice on its first request.

The helper looks for `mods/fight_club.dll` or a loaded module of that name.
It reads `mods/FightClub/venues.txt` at startup and sends the venue rows and
ring corners to the script. The four corners take precedence over the marker.
Restart the game after changing these files. For all three stock venues,
enter within 40 m and leave beyond 50 m. Vertical clearance is 15 m on entry
and 20 m on exit, with no height gate for a venue with unspecified height.
The zones apply between events too. Fight Club or the game can still knock
a fighter down or make them stumble.

The script waits up to four seconds for discovery. If the helper reports no
DLL, the status reads **Not found** and ordinary reactions continue. If the
helper does not respond, the status reads **Default zones**. The Cage, B.A.M.
Backyard and Under the Causeway stay protected. Those same defaults apply
when the DLL is detected but no usable venue data is available.

Fight Club controls the opponent's health bar, knockouts and recovery. Euphoria
stops ordinary reactions, health changes, bleeding damage, forced falls, revivals
and slow motion. Opening the menu leaves the fight running. NPCs in the ring
and approach area are also excluded from ordinary tracking if you aim in from
outside. On entry, Euphoria releases previously tracked NPCs and removes its own
verified health bonus. It leaves replacement health values alone.

The blood effects use your Blood settings. Euphoria watches the health of your
melee opponent and NPCs near the ring. A decrease at the same maximum HP can
add a face mark or a drop on the ground. **Hits observed** counts these decreases.
Several blows can register together and refills do not count. With Blood off,
the fight stays protected.

### For other VISE script authors

The optional `agiis_euphoria.compat.v1` event lets a VISE script request a
temporary exclusion. Send the request before taking
control and allow a script tick for Euphoria to release its state. Call
`beforeIntro()` to request a five-second pause and `afterIntro()` when the
cutscene ends. Renew the pause before it expires for longer scenes.

```luau
local event = "agiis_euphoria.compat.v1"
local function beforeIntro()
    if vise.events and vise.events.emit then
        vise.events.emit(event, {owner="my_mod", id="intro", kind="pause", seconds=5})
    end
end
local function afterIntro()
    if vise.events and vise.events.emit then
        vise.events.emit(event, {owner="my_mod", id="intro", kind="release"})
    end
end
```

Use the same `owner` and `id` to renew or release a request. Each field accepts
1 to 40 letters, digits, underscores, dots or hyphens. Up to 64 requests may
coexist. Each expires independently after `seconds` (1 to 120). A `pause` stops
all Euphoria gameplay and visuals. A `zone` adds `x`, `y`, `z` and `radius` (2 to
300 metres) and fully excludes the area, including blood. An `npc` request adds
`handle`, the 16 raw handle bytes encoded as 32 hexadecimal digits in byte order.
Senders should handle VISE events being unavailable. This is a
one-way request with no acknowledgement. The built-in venues need no events.

## Switching Euphoria off and on

**Ctrl+Shift+R** or **F1 > Main > Mod on** lets everyone go, with their own
health. After switching back on, the people around you are watched again within
a few seconds.

If an NPC's maximum health changes unexpectedly, or their hidden health
suddenly drops back to ordinary levels, Euphoria takes over the new numbers and
goes on watching them. It only counts the change as damage if the game says that
a hit caused it. If it keeps happening to the same NPC, Euphoria watches them
without hidden health, so it never fights another mod over it. A health value
alone cannot identify who changed it.

## Settings and presets

Choose **Save > Brutal** to see **Brutal preset ON** in the menu header.
Switches show ON or OFF, choices show the selected name and sliders show the
new value. Holding a button updates a single line. On busy pages Agii briefly
shortens help text to keep controller hints visible. The confirmation shows
the active change. Use **Save now** to verify a disk write.

Standard applies **46%** of body shot damage and **38%** of limb damage, for every
gun. The presets keep those two sliders there and change the damage of each gun
on the **Guns** tab. Existing saves keep their values. **Shots > Standard shot
damage** sets the two sliders and every gun's body damage back to standard. Choose
**Save > Standard (defaults)** to reset the whole gameplay setup.

In free roam, keep **Better fist fights**, **Ground fight**, **Knockouts**
and **Fist knockouts** on in Fights. When the game puts you on top of your
opponent, keep using the attack button (R2). Each sequence needs 6 to 11
connected punches on Standard and 9 to 15 on Brutal, fewer when you hit them
before. It follows **Punches min** and **Punches max**. Stepping away early or
pausing for 2.5 seconds ends the sequence. The game controls the animation.

Once you land the last hit, the opponent stays down while Agii tracks them,
even after you walk away. **Fights > Mounted fatal chance** starts at 10%
and applies once per completed sequence. Use 0% for knockouts only. The
setting leaves ordinary fist fights and Fight Club bouts alone. You can
check the hit count and outcome in `vise.log`.

### Your settings as files

Agii keeps a copy of your settings in the game folder, as text files you can open:

- `mods/AgiisEuphoria/settings.json`: your settings as they are now.
- `mods/AgiisEuphoria/Saves`: one file for each named save.

To share a save, send its file. To use one you got, put it in the `Saves` folder and
choose **Save > Look for new files**, or start the game again. It shows up under **Your
saves**, and your own settings stay as they are until you load it. A save you delete in
the menu goes to `Saves/Deleted`. Files from the old Share-Settings tool (`.ragdoll`)
work too. If the game's own settings file is ever lost, Agii reads these files again.

**Save now** confirms that VISE can read back the current settings and their version.
If a write fails, Euphoria tries to restore the previous values and retries the active
settings every five seconds while running. After a failed preset edit, check the Save
tab for any pending restore and repeat the edit once storage is available.

If the active configuration is unreadable, incomplete for this version or from a newer
version, Euphoria uses defaults for the session and blocks settings and preset writes.
Close the game and back up `scripts/.data/agiis_euphoria.json` before restoring a known
good copy or switching to the right version. A failed startup read also needs a reload.

## Build and verify locally

Use Windows, MSVC with x64 C++ tools, a Windows SDK, Python 3.10+ and
`luau` and `luau-compile` on PATH or in the directory specified by
`LUAU_BIN`. Run `python tools/test_build.py` from the project root. The script checks all three scripts
against VISE's 262,144-byte limit with LF and CRLF line endings. It then compiles and tests
the packaged code using simulated game calls and an in-memory store. The storage tests
cover reloads, older slots, capacity limits, malformed data, failed writes and recovery.
Health tests simulate outside changes before and during cleanup, switch-off,
re-enabling, live damage, repeated scans and failed writes. Compatibility tests
replay a Fight Club knockout, check which game calls are allowed, exercise zone
entry and exit, and check independent requests from different mods.
Combat tests exercise the damage sliders, mounted poses, interruptions,
6- and 11-hit finishes, dismounts and health handoffs. Reaction tests play out
whole fights, knockouts, holds, headshots in every state, rubber bullets, blood trails
and fresh bodies on a simulated person. Six more suites check how people are found in a crowd,
far off and from a car, follow a head wound from the shot to the end, play out takedowns, punches on
the ground, getting up, knives, holds, shotgun blasts and walking off hurt, put people in the
game's disabled state, also when the game refuses, only does half of it or ends it early, stab
people and bodies on the ground, and check when the helper is asked to lift the limit on cutting up bodies.
File tests write, share, rename, damage and delete settings files.
Notification tests use the installed VISE kit's recorder to check color,
placement, menu density and controller hints. They also simulate loading
screens, character changes, disabled mods and repeated detector broadcasts.
The native tests load the newly built helper in a temporary host using inert
files in place of other mods. A small piece of memory laid out like the game shows
which bytes the helper changes there, that it leaves any other code alone, and that everything
is back at the end. The ZIP is written next to the project after
the checks pass. The vendored [VISE header](third_party/vise/vise.h) comes from
[VISE v0.9.0](https://github.com/letilav0/VISE/blob/v0.9.0/sdk/include/vise.h)
under its [MIT license](third_party/vise/LICENSE.txt).

Pass `--vise "path to your VISE game folder"` to run the installed strict native validator
and test menu construction using a temporary copy of the VISE UI kit. This option reads the
local installation without changing it. The tests cannot verify the actual in-game physics.

## If F1 does nothing

A few seconds after you're in the game, a message says **Agii's Euphoria is ready** and which button
opens the menu.

**You see it, but F1 does nothing.** Many laptops need Fn + F1. On a controller, hold R1 and press
D-pad Up. If the message names another key, that's the one set under **Main > Menu key**.

**You see an amber message.** It says what's wrong, like a file that is missing.

**You see no message.** Then the mod isn't running. Close the game and check these:

1. **VISE is there.** Your game folder has `vise_core.dll`, and its `plugins` folder has
   `vise-luau.asi`, which runs every Luau mod. If that one is gone, look under Protection history in
   Windows Security. Windows has taken some VISE versions for a virus. VISE's maker
   [calls it a false alarm](https://github.com/letilav0/VISE/issues/414). Get the newest VISE, and
   only from [its own page](https://github.com/letilav0/VISE/releases).
2. **The mod is in the right place.** All four files sit where they are in the ZIP, in the folder with
   `vise_core.dll`, not in a folder inside it like `scripts/scripts`.
3. **Everything is switched on.** If you use a launcher, VISE and `agiis_euphoria` have to be on in it.
4. **VISE starts.** `vise.log` in your game folder gets new lines each time you play. If it doesn't,
   another mod pack or loader has probably replaced VISE's `xinput1_4.dll`. Put VISE's file back, or
   ask that loader's author how to load VISE next to it.

Still nothing? Send us your `vise.log` and say if you saw a message.

The first time you open the menu after starting the game, the game stops for a moment while VISE
builds the game's font for its menus. That happens once.

## Don't use it together with

- **GoreVI**'s blood pools and slow motion (turn them off in one of the two mods)
- **Enhanced Gore**'s stabbing on the ground (turn it off in one of the two mods)
- **BrutalFistfightsVI** (or turn off "Better fist fights" in this mod)
- Other ragdoll or damage mods
- Trainer one-hit kills, NPC godmode or damage multipliers
- Mod packs or loaders that replace VISE's `xinput1_4.dll` with their own: VISE (and every Luau
  script) stops starting

## Is it safe?

- The release ZIP contains the readable [main script](source/agiis_euphoria.luau),
  [reaction library](source/lib/agiis_euphoria_reactions.luau) and
  [compatibility library](source/lib/agiis_euphoria_compat.luau).
- The [native helper](source/native/compat.cpp) is a compiled Windows plugin.
  It checks for Fight Club, reads the venue text file (up to 64 KiB), and sends
  detection data over VISE's local event bus. It never loads the Fight Club DLL,
  writes to its files, calls game natives or connects to a network.
- The helper also [reads and writes your settings files](source/native/settings_files.hpp),
  only in `mods/AgiisEuphoria`. From a file someone sends you it takes nothing but
  numbers and on/off values. Agii then checks each one against the limits in the menu.
- For **Dismember any time** the helper [changes two bytes](source/native/late_limbs.hpp) of the running game
  in memory: the jump that ends it 10 seconds after a death. It does that only in game version 1.0.2.1, and
  only if the code around it is exactly what it knows. It puts them back when you switch it off, while the
  mod rests, and when VISE stops it. The files of your game are never changed.
- The Luau scripts use VISE for game natives, input, menu drawing, notifications,
  script events, logging and settings storage.

## Credits

- **Agnar**: the idea, the design, and hours of testing in game.
- **Ddsuave**, **joykrissa** and **ViceLord** reported the problems fixed in 7.5.6.
- **GigaChud** reported the knives, the grabs and the people nobody could kill, fixed in 7.6.4, and
  asked for the game's disabled state, new in 7.8.0.
- **TaterNater2004** found out why the menu was white on a PS5, fixed in 7.8.1.
- **LonelyStar** asked for stabbing people on the ground and for cutting up bodies any time, both new in
  7.8.0. **ChuangHoward902**'s open [Enhanced Gore](https://github.com/ChuangHoward902/gta6-enhanced-gore)
  showed which of the game's moves the stabs are, and the open notes of
  [VI-Katana](https://github.com/5TXdYWK/VI-Katana) where the game's 10 seconds sit.
- **Boben** and **YEX** reported problems fixed in 7.6.0.
- **KaptenJ4F** reported the missed shots and the raised arm.
- **Dual_Elites** reported the Xbox B button issue.
- **ShattForte** contributed health, physics, saves, menu and cleanup fixes in [PR #2](https://github.com/Agnaren/agiis-euphoria/pull/2).

## Permissions

Copyright (c) 2026 Agnar. You may download and use this mod, read the source to check it, and share
the link to this page. Please don't re-upload it or reuse its code elsewhere without asking Agnar
first. See [LICENSE.txt](LICENSE.txt).

Not made by or affiliated with NaturalMotion (the makers of the euphoria engine), Rockstar Games or
Take-Two.
