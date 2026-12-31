# Changelog

## 7.8.1 (beta)

Checked on the PC, also in a copy of how the PS5 loader draws. Nobody has tried it on a real PS5 yet.

#### The menu on a PS5

- With VIModLoader beta 0.35 and older, the menu was white with white words on it. That loader can't show
  the pictures VISE's menu is made of, so everything came out as plain white boxes. Now the menu has its
  dark background there, the words have their right size, and the arrows and round buttons are back.
- VIModLoader beta 0.36 can show the pictures, but makes them smaller first, and that can leave the
  background see-through. There's a solid one under it now.
- The mod's messages are bigger on a 4K screen when VISE's overlay has to show them.
- The readme says which files go where on a PS5.
- On a PC the menu looks the same as before.

Thanks to TaterNater2004, who found out where the white comes from.

## 7.8.0 (beta)

The new parts are checked on the PC, but they haven't been tested in the real game yet.

#### Stabbing people on the ground

- With a knife, a cleaver or a machete in your hand, you stab whoever lies on the ground, also the
  dead. Before, you mostly stomped on them, because that's what the game does.
- It's the game's own stab, and with the cleaver and the machete its own chop. It bleeds where the blade
  goes in, and a few of them kill someone who's down.
- New on the **Fights** tab: **Stab on the ground**. Switch it off, and you stomp the way you did
  before. If the game doesn't take the stab, you stomp too, and `vise.log` says so.
- The Enhanced Gore mod can do this as well. If you use both mods, switch it off in one of them.

#### Cutting up bodies

- In the game, a body can lose limbs until 10 seconds after someone died. Now that goes on for as long
  as the body lies there. Which weapons cut off what is still up to the game.
- New on the **Blood** tab: **Dismember any time**, on from the start. Switch it off, and it's 10
  seconds again. **Works here** says if it works on your PC, and so does `vise.log`.
- No script can change this, because it's deep in the game's own code. The small file in `plugins`
  does it: it changes two bytes of the running game in memory, and puts them back when you switch it
  off, while the mod rests in a mission or a cutscene, and when VISE stops it. The files of your game
  stay as they are.
- It only does that in game version 1.0.2.1, and only if the code there is exactly what it knows. If
  another mod has already lifted the limit, Agii leaves that alone.

#### Everyone near you

- Agii watches everyone within about 100 m before you shoot, up to 80 people. Before, it missed some of
  them in a crowd: the game's list of people nearby never names more than 23, and people in cars and
  animals take places on it, too.
- Now Agii also asks the people around you who's near them. In a test on the PC it knew a crowd of 60
  after about a second.
- Someone who gets out of a car near you is watched at once.
- With VISE 1.1 or newer there's a full list of everyone, and Agii uses that. **Guns > Finder** says
  "everyone" then.

#### Nobody is let go of

- When someone's health wasn't what Agii expected, it took that for another mod and ignored them for 3
  to 8 seconds. Your shots only did what they do without the mod then. Now it takes over the new
  numbers and keeps watching them.
- It happened most to tough people, because the game moves their highest health by one. It also
  happened when the game gave someone 50 more health, or when a shot left them with 10.
- If someone's health keeps changing, Agii watches them without hidden health, so it never fights
  another mod over it.
- With **Main > Log hits** on, `vise.log` says whose health changed and what Agii did.

#### The game's own disabled state

- People who are badly hurt can end up in the game's own disabled state now: on the ground and out of
  the fight, in the game's own animations. Before, they only lay there limp and bled.
- With body armor it happens most. About 9 in 10 of those who go down from shots to the body or the
  legs are disabled, and about half of those who live through a headshot. Without armor it's about
  half of those who'd lie there otherwise.
- Why it hardly ever happened: the game disables someone when their health drops to a third, and its
  critical hits do that in one go. Agii has blocked those hits since 7.5.6, because they could also
  kill on the spot, and its hidden health kept everyone far above that line. Now Agii takes the hidden
  health off, and the game does the rest.
- Some of them bleed out, others get back up after a while. They don't have much health left: a shot
  to the head kills them, or a few to the body.
- The rest of a burst hardly ever kills someone with body armor while they're going down.
- New on the **Shots** tab: **Disabled state** sets how often, 50% from the start. At 0% people go down
  the way they did before. **Works here** says if the game takes it. If it doesn't, they go down the
  way they did before, too.
- See it right away: **Main > Test > Disabled**.
- Agii leaves people alone whom the game has disabled itself.

## 7.6.4

#### Fist fights

- People finish getting up. In a fight they passed out, wobbled or were knocked over while they were
  still on their way up, and the game's animation broke off in the middle. Now only a bullet or their
  death stops them.
- Back on their feet, they find their balance before anything takes them down again. In a fight they
  go down about half as often. A knockout takes as many punches as before.
- Knock someone out while they're getting up, and they come to their feet, sway and drop. One more
  punch does it at once.
- A stumble doesn't cut off their own punches any more.

#### Knives and holds

- Agii threw people off their feet in the middle of a stab. Now the blood and the scream come at once,
  and the rest when your arm is back: they flinch, buckle, go down or run.
- Grabs, holds and takedowns play out to the end. Agii had people drop dead or lie down in the middle
  of one, and that pulled you apart.
- The game's own knife takedowns kill. Agii took some of them for an ordinary wound, so people got up
  again.
- A stab finishes someone on the ground three times as often as a shot to the body.

#### People nobody could kill

- The game rounds people's health. Agii took that for another mod's doing and let go of them, so they
  didn't react to anything any more. Some could keep the hidden health Agii gives people, and then
  hardly anything could kill them. Now it keeps watching them, and that health always comes off.
- Sometimes the game doesn't let someone die. Agii took them for dead and never looked at them again.
  Now it tries once more, and whoever still lives is an ordinary person again.
- Shoot someone a few times while they go down, and every shot counts. In that first second they
  didn't, so people got up again with five bullets in them.
- Someone on the ground takes six shots to the body at most. It was twelve.
- With **Hidden health** at 1,000, one of the game's critical hits could make Agii stop watching
  someone.

#### Headshots and Brutal

- A few more people live through a headshot. With a pistol, the first one kills about 3 in 5 people on
  Standard and on Brutal. It was 4 in 5 and 2 in 3. The second still always kills, on Cinematic the
  third. A shotgun or a sniper rifle always kills with the first.
- Brutal is strong again. Since 7.5.6 its guns did less damage than on Standard, so people lived longer,
  but it felt weak. Now every gun does more than on Standard. People go down sooner and bleed more, and
  they still hold on longer before they die. With a pistol, someone goes down after two or three shots
  to the chest, it was three or four, and after about four to the belly instead of seven.

#### Settings

- Settings and saves that still have the old numbers take the new ones, once. Numbers you picked
  yourself stay.

## 7.6.3

#### Fist fights

- They went on for too long. A knockout takes 10 to 15 punches to the head on Standard now, it was 12
  to 20. Realistic takes 7 to 11, Cinematic 12 to 18 and Brutal 15 to 22, it was 22 to 34.
- Take someone down, and they stay on the ground for about 4 seconds, so you can hit them. Every hit
  gives you a little more time, up to 10 seconds. Before, they were often back up before you could
  throw a punch: Agii took someone lying there for someone standing, and sent them back into the
  fight. Walk away or take a gun, and they get up.
- Lying on someone or holding them doesn't count as punches any more. That ended some fights far too
  early.
- A punch to the body counts as half a punch to the head. It counted for almost nothing before. After
  9 to 14 of them, someone doubles over and goes down for a while.
- Hitting someone from on top takes fewer punches too, and the ones from before count.
- The first punch at someone who isn't fighting you knocks them out half as often: 1 in 20.
- 7.5.7 said that the last punch is always the game's own knockout, with its yellow hit marker. That
  marker didn't always show. Now the game's own knockouts are allowed again once someone is nearly
  out. If none comes, Agii knocks them out itself.
- A beaten face shows blood after 3 punches and drips after 5. It was 6 and 10.

#### Hurt people look hurt

- Some people walked off as if nothing happened: after a fight, after they gave up, or when the game
  kept them on their feet. Now they go on fighting, or they leave slow and limping, with a stumble
  now and then. After punches to the head they hold their head.
- Someone you hurt who just strolls on or stands there turns away and leaves, or comes at you.
- When the game won't let someone fall, Agii finds another way to get them down. In a car they stay in
  their seat, hurt or dead.

#### Shots that did nothing

- Sometimes Agii did nothing when you shot someone. It has to watch people before you hit them, or it
  can't see the hit, and it could take minutes until it watched anyone. Now it watches the people near
  you within a second, up to 32 at a time.
- When you aim at someone far away, Agii watches them too. It used to miss most people beyond 45
  metres, so hits up close worked and aimed shots didn't.
- People you leave behind make room for the ones around you sooner. In a car, Agii also watches the
  people around you when you hold a gun.
- When the game or another mod changed someone's health, Agii could ignore them for minutes, or for
  good. In rare cases they kept their hidden health. Then bullets seemed to go right through them, and
  nobody could kill them. Now that health comes off, and Agii watches them again after a few seconds.
- Switch the mod off and on, and the people around you are watched again within seconds. Before, you had
  to walk 60 metres away.
- **Main > Log hits** writes down why someone didn't react to a shot. If it still happens, send
  `vise.log` with your report.

#### Headshots and shotguns

- The first headshot kills more often. With a pistol that's about 4 in 5 people on Standard, and 2 in
  3 on Brutal, where almost everyone lived through it.
- The second one always kills. On Cinematic it's the third.
- A shotgun to the head always kills. To the body it does about a quarter more damage, and it finishes
  someone on the ground sooner, the closer you are. See **Guns > Shotgun**.
- Pellets land all over, and the game calls about half of a shotgun's hits a hit to the leg. Those don't
  kill anyone on the ground. From up close, what you aim at counts now: the head or the body.
- Someone dying of a headshot doesn't just lie there. They get up again with a hand on the head,
  screaming and dripping blood, take a few steps, stumble and pass out. On Brutal that happens 2 to 5
  times, with 5 to 10 seconds in between. Then they stay down, have a last seizure and die.
- New on the **Shots** tab: **Keeps getting up**, **Gets up min** and **Gets up max**, **Out between
  min** and **Out between max**. New under **Main > Test**: Up and down.

#### Settings

- Settings and saves that still have the old standard numbers take the new ones, once. Numbers you
  picked yourself stay.

## 7.6.0

#### Nobody is invincible

- Some people could take almost any damage. Agii gives the people it watches hidden health, so a
  wound can play out before they die. Fire, explosions and bullets from other people came off that,
  so they hardly hurt. Now they count in full, and when someone's own health is gone, they die.
- An error could stop the mod for good, and everyone near you kept that hidden health. Now Agii lets
  them go and starts again by itself.
- Hidden health that was still on someone from before comes off when Agii sees them again.

#### Your partner

- Agii leaves your partner and the people in your group alone. It treated them like strangers, and
  that got in the way when they fought at your side or followed you.
- With **Kill anyone** and **Allies too** both on, they can be hurt and die, but only the one you
  aim at or fight.

#### Grabs, clinches and carrying

- Agii waits while you hold someone, or while someone holds you, also with a weapon in your hand.
  Its ragdolls could break a grab.
- Shoot or stab someone you hold, and they bleed but stay in the hold. A shot to the head or the
  neck ends it, and so does running out of health.
- Drag or carry someone who is out cold, and Agii stays out of it until you put them down.

#### Rubber bullets

- Rubber bullets don't kill any more. Agii treated the game's rubber ammo like real bullets, so
  people got wounds, bled and died of it.
- Now it sees when your gun is loaded with rubber ammo, and nobody bleeds or dies of it. The guns
  that take it are the Scorpio Nipper .38, Girardi ES9, Klose K17, Duke 556, Moreland 850 and
  Laird 350.
- People flinch, lose their breath, buckle, drop their gun, run off or come at you. A few hits later
  they're out cold, and they wake up sore.
- One to the head often knocks them out at once. The others go down, get up dazed and stagger about
  holding their head.
- The last hit is the game's own knockout, with its yellow hit marker.
- New on the **Guns** tab: **Rubber bullets**, on from the start. **Hits min**, **Hits max** and
  **Head: out cold** set how much people take. Standard needs 3 to 6 pistol hits to the body,
  Realistic 3 to 5, Cinematic 4 to 7 and Brutal 5 to 9. Arms and legs count half and the head
  double. Shotguns and sniper rifles hit harder.
- The stun gun leaves no wound and no blood any more. The game's own stun plays.
- Two new tests under **Main > Test**: Rubber body and Rubber head.

#### Controller

- Hold **R1** and press **D-pad Up** to open the menu. The old way, R1 + L1 + Up, didn't always
  work. If you still had it, it changes over by itself, once.
- New on the **Main** tab: **Pad: hold** and **Pad: press**, instead of **Pad buttons**. Pick your
  own buttons, like L2 and D-pad Up, or turn it off.
- D-pad Up is the phone's button too. The first time after you start the game, the phone can come
  out together with the menu. After that it stays away while you hold the button.

#### If the menu doesn't open

- When you're in the game, a green message says that the mod is ready and which button opens the
  menu.
- If a file is missing or comes from another version, a message on the screen says which one. Before,
  nothing showed up at all, and F1 did nothing.

#### Settings

- **Guns > Block criticals** came in 7.5.6 in the place of the old **Damage test**. If you had switched
  that test off, Block criticals was off too, and people could still die of one hit. It's on now. If
  you switch it off yourself, it stays off.

Thanks to **Boben** and **YEX**, who wrote to us about the first three and the menu.

## 7.5.7

A player wrote that people couldn't be knocked out any more, and that shooting them in the head
didn't kill them. Both were true, and both are fixed.

#### Headshots kill

- A mistake in 7.5.6 left some people alive after any number of headshots.
- People can still live through the first one, holding their head. Few live through the second,
  and the third always kills. It doesn't matter if they stand, run, lie on the ground or are out
  cold.
- New: **Shots > Headshots to kill** sets the most anyone can take, from 1 to 10. At 1, every
  headshot kills.
- Body shots on someone who is down add up too. Each one makes the end likelier.
- **Headshot damage cut** is gone. It could make headshots do almost nothing.

#### Knockouts are the game's own

- The last punch of a fist fight is the game's own knockout now, with its yellow hit marker. They
  still lock up, seize and come round the way you know.
- Choking or throwing someone knocks them out again, also in the middle of a fight.
- Fights are shorter on Standard: a knockout takes 12 to 20 punches to the head, it was 22 to 34.
  Realistic takes 8 to 14 and Cinematic 16 to 26. Brutal keeps its 22 to 34. Hitting someone from
  on top follows along. **Fights > Punches min** and **Punches max** change it.
- Numbers you picked yourself stay, and so do your named saves.
- **Better fist fights: Off** is really off now. Punches, holds and knockouts work as they do
  without the mod, and Agii only adds the blood.

Thanks to the player who wrote to us about it.

## 7.5.6

**This is a huge fix.** People who didn't react, people who jumped straight back up, fist fights that
were over in seconds, bodies that flew off, broken missions and cutscenes: this version is all
about those.

#### They stay down, and they stay hurt

- Someone you shot could fall, stand straight up again and run off as if nothing had happened.
  Agii now checks that people really go down, and asks the game again until they do.
- People who get back up after a gunshot walk away hurt: slow, limping and wobbly, with a stumble
  now and then and a hand on the wound. After a headshot the hand stays on the head, with the
  game's own animation. **Shots > Stay hurt** sets for how long.
- The game has critical hits of its own that kill whatever you set. Agii switches them off for the
  people it watches (**Guns > Block criticals**), so a wound gets to play out.
- Nearly every hit shows now. Grabbing someone, or a car that only touches them, no longer counts
  as a hit.

#### Fist fights

- Fights last. The game's own one-punch knockout ended most of them. In a fight that's already
  going, it only puts people down for a moment now. Then they get up and come at you again.
- One punch never takes much health any more, also on the ground. The knockout is counted in
  punches, the way you set it in **Fights**.
- People hit back more, and they don't run from a fight they're in.
- Holding someone and hitting them from on top work again. Agii no longer throws them off you.

#### Blood trail

- A beaten face keeps dripping, about every 2 seconds, also when you stop hitting. Someone who
  walks off leaves a trail. New in **Blood**: **Drip every** and **Drips for**. **Drips from**
  still sets how many punches it takes.

#### Bodies

- Bodies lie still. Some spun around or slid off after they had died. Whatever was still pushing
  them stops now, and a fresh body that starts to slide or spin is held where it is.

#### Missions and cutscenes

- Agii rests during story missions and in every cutscene, because its reactions could get a
  mission stuck. It comes back by itself. **Main > In missions** changes that.

#### Settings

- Your settings and saves are files now too, in `mods/AgiisEuphoria`. To share a save, send its
  file from the `Saves` folder. To use a friend's, put it there and choose **Save > Look for new
  files**. This replaces the Share-Settings tool. Old `.ragdoll` files still work.
- Presets change the damage of each gun instead of the two sliders for all guns. Load your preset
  once more to get the new values.
- A few settings have a new standard. Yours follow only if they were still on the old one.

Thanks to **Ddsuave**, **joykrissa** and **ViceLord** for their reports.

## 7.5.5

Never released on its own: it came out together with 7.5.6.

#### Shots that went unnoticed

- In a busy street, Agii could miss your first shot. The person you aim at is always
  watched now, even when the street is full, and a shot that lands just before that
  still counts.
- Agii finds the people around you faster, also when you stand still.
- Quick follow-up shots count. Before, shots into someone who had only just gone down or
  got up did nothing extra for about half a second.
- Some people were ignored until they left the area because the game had changed their
  health. Agii tries them again after a few seconds, and its extra health never stays on them.

#### Head wounds

- People hold a head wound with the game's own animation. The hand goes up to the head and
  stays there while they stand, sway or stumble off. No more arm hanging in the air.
- **World > Hand on wound** still switches it.

#### Kill anyone

- Works on people in god mode again. When a hit of yours takes no health, their protection
  comes off and that hit counts. Turn the switch off and they get it back.

#### Smoother reactions

- Hands rise from the wound and go back in one movement, and the eyes follow.
- Knocked-out arms start one after the other and relax slowly. Seizures look the same at
  any frame rate.
- People find their feet before they stumble again, and get one chance to slip as they get up.
- A hand only goes to a wall or car that is really within reach.
- **Main > Test** has two new tests: **Cover face** and **Brace**.

#### Settings

- New settings in a later version can't lock your settings file any more.
- Loading a preset leaves **Log hits** on.

Thanks to **KaptenJ4F** for reporting the missed shots and the raised arm.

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
