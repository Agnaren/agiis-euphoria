# Changelog

## 7.5.4

#### Xbox controller and reaction tests

- Fixed a case where pressing **B** to close the menu could trigger a reaction on
  the person you were looking at. If **Death** was selected, they could drop on the spot.
- **B / Back** cancels a pending test, even if you press **A** at the same time.
  Shortcuts pressed while the menu is open no longer carry over into gameplay.
- To run a test, hold **Ctrl + Shift** first, then tap **T** in game. You can also
  select **F1 > Main > Run test** with **A** or **Enter**.
- If it still happens in free roam, turn on **Main > Log hits** and try again.
  Look for **Reaction test started via** in `vise.log` to see whether Agii ran a
  test and what triggered it.

#### NPC tracking and cleanup

- Fewer repeated checks for nearby people, especially in crowds and when aiming
  through a scope. Agii reuses the same camera reading for nearby and distant targets.
- Fixed nearby NPCs dropping off the list and getting their extra health applied
  again when the street was busy.
- Bystanders keep walking or doing their own thing when Agii stops tracking them.
  If someone disappears, Agii clears any pending reactions and knockback for them.
- Agii clears old records a few at a time so a long fight doesn't trigger one big
  cleanup all at once.

#### Fight Club Compatibility

- **Blood only** stays automatic near Fight Club VI venues. Fight Club still controls
  health, knockdowns, knockouts and recovery. Check the venue and mode under **F1 > Main**.

Thanks to **Dual_Elites** for reporting the Xbox **B** button issue.

## 7.5.3

#### Fight Club Compatibility

- Agii detects [Fight Club VI](https://github.com/eyedeuh/Fight-Club-VI) automatically.
  Once your character loads, look for **Fight Club compatibility detected** in green.
- Near **The Cage**, **B.A.M. Backyard** or **Under the Causeway**, Agii switches to
  **Blood only**. You still get blood on faces and on the ground. Fight Club controls the
  health bar, knockdowns, knockouts and recovery.
- Check the venue and mode under **F1 > Main**. Leave the area and normal reactions return.

#### Longer ground fights

- Outside Fight Club, keep pressing **R2** when you're on top of an opponent. Agii picks
  a target of **15 to 40 punches** each time. Only punches that land count.
- Step off early and they can still get up. Land the last punch and they stay down while
  Agii tracks them.
- The final punch has a **10% chance of death** by default. Set **Fights > Mounted fatal chance**
  to **0%** for knockouts only.

#### Standard preset and menu

- On Standard, body shot damage drops from **50% to 46%** and limb damage from **40% to 38%**.
  Headshots and other presets stay the same. Use **Shots > Standard shot damage** to apply
  just those two changes to your current setup.
- The menu confirms changes like **Brutal preset ON** and shows new slider values.
  You can now scroll past **Log hits** to reach **Stats** and **About**.

#### Fixes and mod support

- Split the script into three smaller Luau files to fix the [VISE loading error](https://github.com/Agnaren/agiis-euphoria/issues/3).
  You can leave the file size limit in `vise.ini` alone.
- Fixed extra health stacking after revives, NPCs getting stuck at 1 HP, incorrect knockback
  and a crash when an NPC disappeared mid-reaction.
- Turning off **Kill anyone** restores the protections Agii changed on surviving NPCs.
- Agii checks that VISE saved your settings and warns you if a save fails.
- Other VISE mods can ask Agii to leave a specific NPC or area alone during a scene.

Thanks to **eyedeuh** for [reporting the Fight Club conflict](https://github.com/Agnaren/agiis-euphoria/issues/1)
and **ShattForte** for all four commits in [PR #2](https://github.com/Agnaren/agiis-euphoria/pull/2).

## 7.5.2
Everything since 7.3.1 (the versions in between were never released on their own).

- Snipers (Guns > Sniper):
  - A headshot drops them dead where they stand, limp and silent (Headshot kills: 98%; the heavy
    .50 always kills).
  - No flying: no sniper hit throws anyone. A killed body is held still for a moment, so they sink
    down where they stand instead of flipping over backwards.
  - A body hit with a wall or car close behind them (Wall range, the way the shot went): they
    stumble back into it, hold themselves up a moment with a hand on it and the other on the
    wound, slide down and sit there dying (Sitting time). More shots jolt them; the third one or
    a headshot ends it. Slump from: snipers only, or deadly hits from any gun.
  - A leg hit takes the leg for good (down, crawling); an arm hit drops the gun; a heart shot from
    far away freezes them a moment before they fold. Blood lands behind them, where the bullet
    came out.
  - Works at any range: the person in your sights is watched before the shot lands, even 300 m
    away.
  - Main > Test: "Sniper head", "Sniper body" and "Wall slump". Main > Stats: sniper headshots
    and wall slumps. Brutal sits longest, Realistic shortest.
- Main > No limits (all off at first):
  - Kill anyone: takes the game's protection off people around you who can't be killed
    (nightclub staff, for example), so they can die.
  - Allies too: the same for people in your own group.
  - Guns anywhere (experimental): tries to let you pick a gun where the game blocks it.
- Controller: R1 + L1 + Up opens the menu (Main > Pad buttons: R1 + L1 + Up, R1 + Up or Off);
  B closes it.
- VISE's overlay (Insert) has an Agii's Euphoria window with every setting, tab by tab, in
  sections that fold. Its Window tab sets the size (Small, Medium, Large) and when descriptions
  show. Main > In VISE menu turns it off.
- Cars and walls are found with rays now, not with the game's closest-car search (it can stop
  the game when used often). vise.log says once, soon after you load in, whether rays work.
- Fixed: some settings were never saved (fall damage among them): VISE keeps at most 256 values
  per script. All settings are now stored as one value. After that, an older version of the mod
  starts at its defaults (your named saves stay).

## 7.3.1
- Fixed: Main > "Menu drawing: Overlay" drew the menu as a white screen with invisible text,
  and the white screen stayed after switching back to Game. The choice is gone: the menu always
  uses the game's look. If the menu flickers, set `tick_hz = 240` in VISE's `vise.ini`.

## 7.3
- Fall damage (World tab > Falls): someone pushed, punched, shot or thrown off a height is hurt
  by the fall, the higher the worse. Bones break from 3 m: a leg that gives way (no running), an
  arm held to the body (no gun, no fighting), or they never get up while you are near. From 6 m
  they lie there crying, then pass out; from 10 m they are out cold at once. Some wake up
  screaming, pass out again and die slowly; from 25 m most never wake up. Nobody dies on impact,
  and falls into water are safe. Every height and chance can be changed.
- Main > Test: "Fall 5 m", "Fall 8 m", "Fall 12 m" and "Fall 25 m" lift the person you aim at
  and drop them (try it in the open).
- Main > Stats: falls that hurt someone, and broken bones.
- Presets: Realistic hurts from lower falls, Cinematic from higher ones, Brutal has more
  screaming wake-ups and more people who never get up.
- Fixed: knocked-out and downed people could spin round on the ground. The pushes that raise
  their arms, make them seize, reach out or crawl can't grow too strong anymore, and they ease
  off as soon as a body starts to turn.

## 7.2
- New standard settings: brutal and long-living, dramatic deaths, long fist fights, pain sounds
  often (one "Cry gap" setting paces everyone), light blood on the ground.
- Heavy bodies that don't slide: body weight 0.85 and corpse grip 2.3 in the defaults and every
  preset.
- Knocked-out people raise their whole arms slowly, then lock them stiff (before: only the hands).
- Credits in the menu (Main > About).
- Readme: what to do when another mod's loader stops VISE from starting.

## 7.1
- No more lag where people bled: blood drops are spaced out and capped around each place.

## 7.0
- Guns tab, spine shots, head reflex, frozen in shock, buckling knees, crawling away, blood drops,
  new seizures, long fist fights with sucker punches, named saves, F1 menu, plain descriptions.

## 6.0 and older
- Headshot survivors, panic and shock, fist fight features, knockouts with posturing and seizures,
  concussions, bleeding, car hits, death styles, presets.
