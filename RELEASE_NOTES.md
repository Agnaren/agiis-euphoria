**Brutal, dramatic ragdoll and injury reactions for GTA VI.**
Made by **Agnar**, with some help from Claude.

**People react to your shots again, takedowns work, fist fights have the right length, and headshots
kill more often.** Someone who is dying of one keeps getting up until they can't.

### Install

1. Close the game. If you're updating, back up `scripts/.data/agiis_euphoria.json`.
2. Download **Agiis-Euphoria-v7.6.3.zip** below. Copy **both** `scripts` and `plugins`
   into your game folder. Merge the folders and replace all four matching Agii files.
3. Start the game and press **F1**. On a controller, hold **R1** and press **D-pad Up**.

F1 does nothing? See [what to check](https://github.com/Agnaren/agiis-euphoria#if-f1-does-nothing).
Your settings and saves stay. Where they still have the old standard numbers, they take the new ones
by themselves. If you come from 7.5.5 or older and use a preset, load it once more.
Use **VISE 0.9.0 or newer** with its `scripts/lib` folder. Fight Club VI is optional.

### New in 7.6.3

- **People react to your shots again.** It could take minutes until Agii noticed anyone. Now it watches
  the people near you within a second.
- **Aimed shots work at a distance too.** Agii used to miss most people beyond 45 metres.
- **Nobody gets ignored for good.** When the game changed someone's health, Agii could leave them alone
  for minutes. In rare cases bullets then seemed to go right through them, and nobody could kill them.
- **Still no reaction?** Turn on **Main > Log hits** and send `vise.log`. It says why now.
- **Fist fights last long enough, but not forever.** A knockout takes 10 to 15 punches to the head on
  Standard (it was 12 to 20) and 15 to 22 on Brutal (it was 22 to 34). A punch to the body counts as
  half of one.
- **Takedowns work.** Someone you take down stays on the ground for about 4 seconds, longer while you
  keep hitting. Before, they were often back up before you could throw a punch.
- **Hurt people look hurt.** After a beating or a bullet, some strolled off as if nothing happened. Now
  they limp, stumble and hold what hurts, or they come back at you.
- **Headshots kill more often.** With a pistol, the first one kills about 4 in 5 people on Standard
  and 2 in 3 on Brutal. The second always kills, on Cinematic the third.
- **Shotguns hit harder.** To the head they always kill, and to the body they do about a quarter more
  damage. The game calls about half of their hits a hit to the leg. From up close, what you aim at
  counts now.
- **Up again, and down again.** Someone dying of a headshot gets up with a hand on the head, screaming
  and dripping blood, staggers a few steps and passes out. On Brutal that happens 2 to 5 times, with
  5 to 10 seconds in between. Then they stay down, have a last seizure and die.
- New on the **Shots** tab: **Keeps getting up**, **Gets up min** and **max**, **Out between min** and
  **max**. See it right away with **Main > Test > Up and down**.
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

Thanks to **Boben**, **YEX**, **Ddsuave**, **joykrissa**, **ViceLord**, **KaptenJ4F** and everyone else
who reports what goes wrong.

Older changes are in [CHANGELOG.md](https://github.com/Agnaren/agiis-euphoria/blob/main/CHANGELOG.md).
