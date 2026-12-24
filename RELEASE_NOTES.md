**Brutal, dramatic ragdoll and injury reactions for GTA VI.**
Made by **Agnar**, with some help from Claude.

People you shoot stay down, and walk away hurt if they get up. Fist fights last, a beaten face
leaves a blood trail, bodies lie still, and missions and cutscenes are left alone.

### Install

1. Close the game. If you're updating, back up `scripts/.data/agiis_euphoria.json`.
2. Download **Agiis-Euphoria-v7.5.6.zip** below. Copy **both** `scripts` and `plugins`
   into your game folder. Merge the folders and replace all four matching Agii files.
3. Start the game and press **F1** or **R1 + L1 + Up**.

Your settings and saves stay. If you use a preset, load it once more to get its new values.
Use **VISE 0.9.0 or newer** with its `scripts/lib` folder. Fight Club VI is optional.

### New in 7.5.6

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

#### Fist fights

- Fights last. The game's own one-punch knockout only puts people down for a moment now. Then they
  get up and come at you again, and they don't run from a fight they're in.
- Holding someone and hitting them from on top work again. Agii no longer throws them off you.

#### Blood and bodies

- A beaten face keeps dripping, about every 2 seconds, also when you stop hitting. Someone who
  walks off leaves a trail. New in **Blood**: **Drip every** and **Drips for**.
- Bodies lie still. No more spinning or sliding off after they die.

#### Missions and cutscenes

- Agii rests during story missions and in every cutscene, because its reactions could get a
  mission stuck. It comes back by itself. **Main > In missions** changes that.

#### Settings

- Your settings and saves are files now too, in `mods/AgiisEuphoria`. To share a save, send its
  file from the `Saves` folder. To use a friend's, put it there and choose **Save > Look for new
  files**. This replaces the Share-Settings tool. Old `.ragdoll` files still work.
- Presets change the damage of each gun instead of the two sliders for all guns.

### Also new since 7.5.4

- In a busy street, Agii could miss your first shot. The person you aim at is always watched now.
  Quick follow-up shots into someone who just went down count too.
- People hold a head wound with the game's own animation. No more arm hanging in the air.
- **Kill anyone** works on people in god mode again. Turn it off and they get it back.
- Hands, knocked-out arms and seizures move more smoothly.
- **Main > Test** has two new tests: **Cover face** and **Brace**.

Thanks to **Ddsuave**, **joykrissa**, **ViceLord** and **KaptenJ4F** for their reports.

Older changes are in [CHANGELOG.md](https://github.com/Agnaren/agiis-euphoria/blob/main/CHANGELOG.md).
