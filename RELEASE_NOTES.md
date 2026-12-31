**Brutal, dramatic ragdoll and injury reactions for GTA VI.**
Made by **Agnar**, with some help from Claude.

> **This is a beta.** The new parts are checked on the PC, but they haven't been tested in the real game
> yet, so you may find bugs. The last finished version is
> [7.6.4](https://github.com/Agnaren/agiis-euphoria/releases/tag/v7.6.4). To go back, copy its files over
> these. Your settings and saves stay.
>
> **Found a bug?** Turn on **Main > Log hits**, play until it happens again and close the game. Then
> [tell us](https://github.com/Agnaren/agiis-euphoria/issues) what you did, and add `vise.log` from your
> game folder.

**This beta is a hotfix for PS5: the menu can be read there now.** The rest is the same as in the 7.8.0 beta.

**You can stab people on the ground and cut up bodies any time, and more people react to your shots.** The
badly hurt can end up in the game's own disabled state, most of all with body armor.

### Install

1. Close the game. If you're updating, back up `scripts/.data/agiis_euphoria.json`.
2. Download **Agiis-Euphoria-v7.8.1-beta.zip** below. Copy **both** `scripts` and `plugins`
   into your game folder. Merge the folders and replace all four matching Agii files.
3. Start the game and press **F1**. On a controller, hold **R1** and press **D-pad Up**.

F1 does nothing? See [what to check](https://github.com/Agnaren/agiis-euphoria#if-f1-does-nothing).
Your settings and saves stay. Where they still have the old numbers, they take the new ones by
themselves. If you come from 7.5.5 or older and use a preset, load it once more.
Use **VISE 0.9.0 or newer** with its `scripts/lib` folder. Fight Club VI is optional.

### What to try

1. With a knife in your hand, attack someone who lies on the ground. Do you stab, or do you still stomp?
2. Kill someone, wait 15 seconds, and use a weapon that can cut something off right after a kill. Does it
   still come off? What does **Blood > Works here** say?
3. Aim at someone standing and run **Main > Test > Disabled**. Does it look right?
4. Shoot into a crowd. Does anyone take a shot without reacting?

### New in 7.8.1

- **The menu on a PS5.** With VIModLoader beta 0.35 and older it was white with white words on it. Now it has
  its dark background, and the words have their right size. With beta 0.36 the background is solid too.
  Nobody has tried it on a real PS5 yet, so tell us how it looks. Which files go where:
  [On a PS5](https://github.com/Agnaren/agiis-euphoria/tree/v7.8.1-beta#on-a-ps5).
- On a PC the menu looks the same as before.

Thanks to TaterNater2004, who found out where the white comes from.

### New in 7.8.0

- **Stab people on the ground.** With a knife, a cleaver or a machete you stab whoever lies there, also the
  dead. Before, you mostly stomped on them. It's the game's own move, it bleeds, and a few of them kill.
  Switch it off with **Fights > Stab on the ground**. If you also use Enhanced Gore, let only one of the
  two mods do it.
- **Cut up bodies any time.** The game stops that 10 seconds after someone dies. Now a body can lose limbs
  for as long as it lies there. **Blood > Dismember any time** turns it on and off, and **Works here** says if
  it works on your PC. The file in `plugins` does this, so copy that one, too.
- **Everyone near you is watched,** within about 100 m and up to 80 people. The game's own list never names
  more than 23, so in a crowd Agii missed some of them. Someone who gets out of a car is watched at once.
- **Nobody is let go of.** When the game changed someone's health, Agii ignored them for a few seconds,
  and your shots only did what they do without the mod. Now it keeps watching them. It happened most to
  tough people.
- **The game's own disabled state.** People who are badly hurt can end up on the ground and out of the
  fight, in the game's own animations. Agii kept them out of it, because it blocks the game's critical hits
  and gives people hidden health.
- **With body armor it happens most.** About 9 in 10 of those who go down from shots to the body or the
  legs are disabled, and about half of those who live through a headshot. Without armor it's about half of
  those who'd lie there otherwise.
- **After that,** some bleed out, and others get back up after a while. A shot to the head kills them, or a
  few to the body.
- **You set how often.** See **Disabled state** on the **Shots** tab. **Works here** says if the game takes
  it. If it doesn't, people go down the way they did before.
- **See it right away** with **Main > Test > Disabled**.

### New in 7.6.4

- **People finish getting up.** In a fist fight they often passed out or were knocked over in the middle
  of it, and the game's animation broke off. Now only a bullet or their death stops them, and they go
  down about half as often. A knockout takes as many punches as before.
- **Knives work.** Agii threw people off their feet in the middle of a stab. Now they bleed and scream
  at once, and you see how bad it is when your arm is back.
- **Grabs, holds and takedowns play out to the end.** People don't drop or lie down in the middle of
  one, and the game's own knife takedowns kill.
- **Nobody is unkillable.** The game rounds people's health, and Agii then let go of them. They stopped
  reacting, and some could keep its hidden health. Quick shots at someone who was just going down did
  nothing either. All of that is fixed.
- **A few more people live through a headshot.** With a pistol, the first one kills about 3 in 5 on
  Standard and on Brutal. The second still always kills, on Cinematic the third.
- **Brutal is strong again.** Since 7.5.6 its guns did less damage than on Standard. Now every gun does
  more. People go down sooner and still hold on longer before they die.

### New in 7.6.3

- **People react to your shots again.** It could take minutes until Agii noticed anyone. Now it watches
  the people near you within a second, and whoever you aim at further away.
- **Still no reaction?** Turn on **Main > Log hits** and send `vise.log`. It says why.
- **Fist fights last long enough, but not forever.** A knockout takes 10 to 15 punches to the head on
  Standard and 15 to 22 on Brutal. A punch to the body counts as half of one.
- **Takedowns work.** Someone you take down stays on the ground for about 4 seconds, longer while you
  keep hitting. Before, they were often back up before you could throw a punch.
- **Hurt people look hurt.** After a beating or a bullet, some strolled off as if nothing happened. Now
  they limp, stumble and hold what hurts, or they come back at you.
- **Shotguns hit harder.** To the head they always kill, and to the body they do about a quarter more
  damage. From up close, what you aim at counts now.
- **Up again, and down again.** Someone dying of a headshot gets up with a hand on the head, screaming
  and dripping blood, staggers a few steps and passes out. On Brutal that happens 2 to 5 times. Then
  they stay down, have a last seizure and die. The **Shots** tab sets how often.
- A beaten face shows blood after 3 punches and drips after 5.

### New in 7.6.0

- **Nobody is invincible.** Fire, explosions and bullets from other people count in full. An error
  can't leave people almost unkillable any more.
- **Your partner is left alone,** and so is your group.
- **Grabs and clinches hold.** Agii waits while you hold, drag or carry someone, or someone holds you.
- **The game's rubber ammo works with the mod.** It hurts and knocks out, and nobody bleeds or dies of
  it. See **Guns > Rubber bullets**.
- **On a controller, hold R1 and press D-pad Up to open the menu.** **Main > Pad: hold** and **Pad:
  press** let you pick your own buttons.
- **The mod says when it's ready.** If a file is missing, it says which one.

### Also new since 7.5.4

- People you shoot stay down. Those who get back up walk away hurt: slow, limping and wobbly, with a
  hand on the wound or on their head. **Shots > Stay hurt** sets for how long.
- One punch no longer ends a fist fight. People get up and come at you again. Choking or throwing
  someone knocks them out, also in the middle of a fight.
- **Better fist fights: Off** is really off. Agii only adds the blood.
- A beaten face keeps dripping when you stop hitting, so someone who walks off leaves a trail.
- Bodies lie still. No more spinning or sliding off after they die.
- Agii rests during story missions and in every cutscene, because its reactions could get a
  mission stuck. **Main > In missions** changes that.
- Your saves are files, in `mods/AgiisEuphoria/Saves`. To share one, send its file. To use a
  friend's, put it there and choose **Save > Look for new files**.
- In a busy street, Agii could miss your first shot. The person you aim at is always watched now.
- **Kill anyone** works on people in god mode again. Turn it off and they get it back.

Thanks to **LonelyStar**, **GigaChud**, **Boben**, **YEX**, **Ddsuave**, **joykrissa**, **ViceLord**, **KaptenJ4F** and everyone else
who reports what goes wrong.

Everything in detail, and the older changes, are in
[CHANGELOG.md](https://github.com/Agnaren/agiis-euphoria/blob/v7.8.1-beta/CHANGELOG.md).
