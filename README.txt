Agii's Euphoria v7.8.1 BETA for GTA VI
Made by Agnar

Brutal, dramatic ragdoll and injury reactions, as a VISE script.
https://github.com/Agnaren/agiis-euphoria

THIS IS A BETA

The new parts are checked on the PC, but they haven't been tested in the real
game yet, so you may find bugs. The last finished version is 7.6.4, on the
GitHub page under Releases. To go back, copy its files over these. Your
settings and saves stay.
Found a bug? Turn on Main > Log hits, play until it happens again and close the
game. Then tell us what you did, and send vise.log from your game folder.

INSTALL OR UPDATE

Use VISE 0.9.0 or newer for Windows x64, including the scripts/lib folder that
comes with it. This version is checked with 0.9.0 and 0.9.10.
Fight Club VI is optional.

1. Close the game. If updating, back up your existing Agii files and
   scripts/.data/agiis_euphoria.json outside the game folder.
2. Copy both scripts and plugins into the game folder containing
   vise_core.dll. Merge the folders. Replace the matching Agii files
   and keep the other VISE files. Check that you have all four.

   scripts/agiis_euphoria.luau
   scripts/lib/agiis_euphoria_reactions.luau
   scripts/lib/agiis_euphoria_compat.luau
   plugins/AgiisCompatibility.asi

3. Start the game and press F1. On a controller, hold R1 and press D-pad Up.

The two libraries are required even if you do not use Fight Club.
AgiisCompatibility.asi detects Fight Club, keeps your saves as files and lifts
the game's limit on cutting up bodies. The mod itself runs in Luau.
Leave the VISE file size limit alone.

CONTROLS

F1 opens the menu. On a controller, hold R1 and press D-pad Up. You can pick
another key or other buttons in Main: Menu key, Pad: hold and Pad: press.
Use the arrow keys or D-pad to move. Press Enter or A to choose.
Use Q and E or the shoulder buttons to change tabs. Space shows more
information where available. Backspace or B closes the menu.
Ctrl+Shift+R switches the mod on or off.
Hold Ctrl and Shift, then tap T in gameplay to run the selected reaction.
Pressing B or closing the menu cancels any pending shortcut.

ON A PS5

VIModLoader can run this mod on a PS5. I can't test on a PS5 myself, so tell me
how it goes. In /data/GTAVI-MODS:
- VISE's plugins/vise-luau.asi goes to VISE/plugins
- VISE's whole folder scripts/lib goes to VISE/scripts/lib
- this mod's folders scripts and plugins go to AgiisEuphoria
Hold R1 and press D-pad Up for the menu, or hold the touchpad and press
D-pad Up.

NEW IN 7.8.1

- The menu can be read on a PS5. It was white with white words on it, because
  VIModLoader beta 0.35 and older can't show the pictures VISE's menu is made
  of. On a PC it looks the same as before.

NEW IN 7.8.0

- With a knife, a cleaver or a machete you stab whoever lies on the ground,
  also the dead. Before, you mostly stomped on them. It's the game's own move,
  it bleeds, and a few of them kill someone who's down. Fights > Stab on the
  ground switches it off. If the game doesn't take the stab, you stomp the way
  you did before, and vise.log says so.
- You can cut up bodies for as long as they lie there. The game stops that 10
  seconds after someone dies. Which weapons cut off what is still up to the
  game. Blood > Dismember any time switches it off, and Works here says if it
  works on your PC. AgiisCompatibility.asi does it: it changes two bytes of the
  running game in memory and puts them back. Your game's files stay as they are.
- Everyone within about 100 m is watched before you shoot, up to 80 people. The
  game's own list never names more than 23, and people in cars and animals take
  places on it, so in a crowd the mod missed some of them. Someone who gets out
  of a car near you is watched at once. With VISE 1.1 or newer there's a full
  list of everyone, and the mod uses that.
- Nobody is let go of. When someone's health wasn't what the mod expected, it
  took that for another mod and ignored them for 3 to 8 seconds. Your shots only
  did what they do without the mod then. Now it keeps watching them. It happened
  most to tough people. If someone's health keeps changing, the mod watches them
  without hidden health.
- People who are badly hurt can end up in the game's own disabled state: on the
  ground and out of the fight, in the game's own animations. Before, they only
  lay there limp and bled. The mod kept them out of it, because it blocks the
  game's critical hits and gives people hidden health.
- With body armor it happens most. About 9 in 10 of those who go down from
  shots to the body or the legs are disabled, and about half of those who live
  through a headshot. Without armor it's about half of those who'd lie there
  otherwise.
- Some of them bleed out, others get back up after a while. A shot to the head
  kills them, or a few to the body. The rest of a burst hardly ever kills
  someone with body armor while they're going down.
- New on the Shots tab: Disabled state sets how often. At 0% people go down the
  way they did before. Works here says if the game takes it. If it doesn't, they
  go down the way they did before, too.

ALSO INCLUDED FROM 7.6.4

- People finish getting up. In a fight they often passed out or were knocked
  over while they were still on their way up, and the game's animation broke
  off in the middle. Now only a bullet or their death stops them. They go down
  about half as often, and a knockout takes as many punches as before.
- Knives work. The mod threw people off their feet in the middle of a stab.
  Now they bleed and scream at once, and you see how bad it is when your arm is
  back.
- Grabs, holds and takedowns play out to the end. People don't drop or lie down
  in the middle of one, and the game's own knife takedowns kill.
- Nobody is unkillable. The game rounds people's health, and the mod then let
  go of them. They stopped reacting, and some could keep its hidden health.
  Quick shots at someone who was just going down did nothing either. All of
  that is fixed. On the ground, six shots to the body always kill.
- A few more people live through a headshot. With a pistol, the first one kills
  about 3 in 5 people on Standard and on Brutal. The second still always kills,
  on Cinematic the third. A shotgun or a sniper rifle always kills with the
  first.
- Brutal is strong again. Since 7.5.6 its guns did less damage than on
  Standard. Now every gun does more. People go down sooner and still hold on
  longer before they die.
- Settings and saves with the old numbers take the new ones by themselves,
  once. Numbers you picked yourself stay.

ALSO INCLUDED FROM 7.6.3

- People react to your shots again. It could take minutes until the mod noticed
  anyone. Now it watches the people near you within a second, and whoever you
  aim at further away.
- Fist fights last long enough, but not forever. A knockout takes 10 to 15
  punches to the head on Standard, 7 to 11 on Realistic, 12 to 18 on Cinematic
  and 15 to 22 on Brutal. A punch to the body counts as half of one. People
  still get up and hit back.
- Take someone down and they stay on the ground for about 4 seconds, so you can
  hit them. Every hit gives you a little more time, up to 10 seconds. Walk away
  or take a gun, and they get up. Ground fight has to be on.
- Hurt people look hurt. After a beating or a bullet, some strolled off as if
  nothing happened. Now they limp, stumble and hold what hurts, or they come
  back at you.
- A shotgun to the head always kills, and to the body it does about a quarter
  more damage. The game calls about half of its hits a hit to the leg. From up
  close, what you aim at counts now.
- Someone dying of a headshot keeps getting up: a hand on the head, screaming
  and dripping blood, a few steps, a stumble, and out cold again. After a few
  times they stay down, have a last seizure and die. On the Shots tab, see
  Keeps getting up, Gets up min and max, and Out between min and max.
- A beaten face shows blood after 3 punches and drips after 5.

ALSO INCLUDED FROM 7.6.0

- Nobody is invincible. Fire, explosions and bullets from other people hardly
  hurt the people the mod watches. Now they count in full. If an error stops
  the mod, it lets everyone go and starts again by itself.
- The mod leaves your partner and the people in your group alone. With Kill
  anyone and Allies too both on, the one you aim at can be hurt and die.
- The mod waits while you hold someone, someone holds you, or you drag or
  carry someone. Shoot someone you hold: they bleed, but stay in the hold.
- When you're in the game, a green message says that the mod is ready and which
  button opens the menu. If a file is missing, a message says which one.
- Rubber bullets don't kill any more. The mod treated the game's rubber ammo
  like real bullets. Now it sees when it's loaded, and nobody bleeds or dies
  of it. The guns that take it are the Scorpio Nipper .38, Girardi ES9, Klose
  K17, Duke 556, Moreland 850 and Laird 350.
- People flinch, lose their breath, buckle, drop their gun or run off. After 3
  to 6 pistol hits to the body they're out cold. One to the head often does it
  at once.
- New on the Guns tab: Rubber bullets, on from the start. Hits min, Hits max
  and Head: out cold set how much people take.
- The stun gun leaves no wound and no blood any more.
- On a controller, hold R1 and press D-pad Up to open the menu. The old way,
  R1 + L1 + Up, didn't always work. Main > Pad: hold and Pad: press let you pick
  your own buttons, like L2 and D-pad Up.

TRY IT

In free roam, aim at someone, open F1 > Main, pick a reaction under Test and
select Run test.

- Disabled. The game's own disabled state. A message says if the game took it.
- Up and down. Shot in the head, up again, down again, until they can't.
- Head shot and Concussion. The hand goes up to the head and stays there.
- Frozen. The hand rises from the wound and goes back, and the eyes follow.
- Buckle. One hand on the wound, the other arm swings out for balance.
- Arms up. One arm starts a little before the other, then both relax.
- Rubber body and Rubber head. One rubber bullet.
- Cover face. Both hands guard the face (Ground fight has to be on).
- Brace. Try it near a wall or a parked car.

If a shot does nothing, turn on Main > Log hits, try again and send vise.log
with your report. It says why someone didn't react.

ALSO INCLUDED FROM 7.5.7

- Headshots kill again. A mistake in 7.5.6 left some people alive after any
  number of them. Shots > Headshots to kill sets the most anyone can take.
- Choking someone out works again, also in the middle of a fight. When someone
  is nearly out, the game's own knockout can come too, with its yellow hit
  marker.
- Better fist fights: Off is really off. Punches, holds and knockouts work as
  they do without the mod, and the mod only adds the blood.

ALSO INCLUDED FROM 7.5.6

- People you shoot stay down. Those who do get up walk off slow and wobbly,
  with a hand on the wound or on their head. Shots > Stay hurt sets for how
  long.
- One punch no longer ends a fist fight. People get up, hit back and don't
  run away. Hitting someone from on top works again.
- A beaten face keeps dripping when you stop hitting, about every 2 seconds.
  Someone who walks off leaves a trail. See Drips from, Drip every and Drips
  for on the Blood tab.
- Bodies lie still. No more spinning or sliding off after they die.
- The mod rests during story missions and cutscenes, so they can't get stuck
  on it. Main > In missions changes that.
- Your settings and saves are files too, in mods/AgiisEuphoria. See SETTINGS
  AND SAVES below. This replaces the Share-Settings tool.
- Presets change the damage of each gun. If you come from 7.5.5 or older, load
  yours once more to get the new values.

ALSO INCLUDED FROM 7.5.5

- The person you aim at is always watched, also in a packed street, so your
  first shot counts. So do quick shots into someone who just went down.
- People hold a head wound with the game's own animation.
- Kill anyone works on people in god mode. Your first hit takes their
  protection off and counts. Turn it off and they get it back.
- Hands, knocked-out arms and seizures move more smoothly.

ALSO INCLUDED FROM 7.5.4

- B cancels a pending reaction test. Closing the menu discards any test
  shortcut pressed while the menu was open. A still selects Run test.
- Fewer repeated crowd and camera checks. Cleanup of old NPC records is
  spread across updates. Untouched bystanders keep their movement and tasks.
- If someone drops when you press B, turn on Main > Log hits and try
  again. Look for "Controller B / Back" in vise.log. A line starting
  with "Reaction test started via" tells you what started a test.
  Turn Log hits off again when you're done.

ALSO INCLUDED FROM 7.5.3

- Near a Fight Club ring, open F1 > Main. Look for Blood only and the name
  of the venue. Agii can add facial blood and drops. Fight Club controls
  the health bar, knockdowns and recovery. Leave the area for normal play.
- A green confirmation appears after your character loads. An amber notice
  means Fight Club has not loaded yet or Agii is off. The menu also shows
  the new value when you change a setting.
- In free roam, keep Better fist fights, Ground fight, Knockouts and Fist
  knockouts on. When the game puts you on top of your opponent, keep
  pressing R2. Each sequence takes 6 to 11 connected punches on Standard and
  9 to 15 on Brutal, fewer when you hit them before. Walking off early or
  taking a 2.5-second break ends the sequence. The game controls when the
  animation ends.
- A completed finish keeps the opponent down while Agii tracks them.
  Fights > Mounted fatal chance starts at 10% and applies once at the end.
  Set it to 0% if you only want knockouts.
- Standard uses 46% body shot damage and 38% arm and leg damage. Shots >
  Standard shot damage puts those two back, and every gun's Body damage.
  Your other settings stay.

SETTINGS AND SAVES

Your current settings and named saves stay in scripts/.data/agiis_euphoria.json.
In Save, use Save as... to name a setup before trying a preset. The menu
keeps up to 12 saves. Choose Standard (defaults), Realistic, Cinematic or
Brutal for a full setup. Save now checks that VISE kept your changes.

Every named save is also a file, in mods/AgiisEuphoria/Saves in the game
folder. To share one, send that file. To use one you got, put it in the same
folder and choose Save > Look for new files, or start the game again. It
shows up under Your saves. Your own settings stay as they are until you load
it. Old .ragdoll files work too.
mods/AgiisEuphoria/settings.json is always a copy of your settings as they
are now. If the file in scripts/.data is ever lost, the mod reads these again.

CONFLICTS

- In GoreVI, turn off duplicate blood pools and slow motion in one mod.
- Enhanced Gore can stab people on the ground too. Switch it off in one mod.
- With BrutalFistfightsVI, turn off Better fist fights in Agii.
- Avoid other damage and ragdoll mods, trainer one-hit kills, NPC godmode
  and damage multipliers.

TROUBLESHOOTING

If the mod seems off, look at the Euphoria row in F1 > Main. It says Paused
during missions and cutscenes. If it says that while you just walk around, set
Main > In missions to Stay on and let us know.

If F1 does nothing, look for the message "Agii's Euphoria is ready" a few
seconds after you're in the game.
- You see it: the mod runs. Many laptops need Fn + F1. On a controller, hold R1
  and press D-pad Up. If it names another key, that's the one set in Main.
- You see an amber message: it says what's wrong, like a file that is missing.
- You see nothing: the mod isn't running. Close the game and check these.
  1. vise_core.dll is in the game folder and vise-luau.asi in its plugins
     folder. If that one is gone, look under Protection history in Windows
     Security. Get the newest VISE, and only from its own page:
     https://github.com/letilav0/VISE/releases
  2. All four Agii files are in the folder with vise_core.dll, not in a folder
     inside it like scripts/scripts.
  3. If you use a launcher, VISE and agiis_euphoria are switched on in it.
  4. vise.log gets new lines each time you play. If it doesn't, another mod
     pack or loader has probably replaced VISE's xinput1_4.dll.
Still nothing? Send us vise.log and say if you saw a message.

If Blood > Works here says "old plugin file" or "plugin missing", copy
plugins/AgiisCompatibility.asi from the ZIP as well.

If the menu flickers, try tick_hz = 240 in vise.ini.

If Fight Club is installed, Main should show Auto. If it shows Default
zones, check the detector in plugins. Restart after changing Fight Club's
mods/FightClub/venues.txt. Agii uses the three standard venues as a fallback.

To remove or roll back, close the game. Remove only the four Agii files
listed above or restore your backups. Keep VISE and your other mods.
Keep the settings file if you want to use those saves again. The folder
mods/AgiisEuphoria holds only copies of your settings and saves.

CREDITS

Made by Agnar, with some help from Claude.
Thanks to GigaChud for reporting the knives, the grabs and the people nobody
could kill, and for asking for the game's disabled state.
Thanks to LonelyStar for asking for stabbing people on the ground and cutting up
bodies any time, to ChuangHoward902, whose open mod Enhanced Gore shows which
moves the stabs are, and to VI-Katana, whose open notes show where the game's 10
seconds sit.
Thanks to Boben and YEX for reporting problems fixed in 7.6.0.
Thanks to Ddsuave, joykrissa and ViceLord for reporting what 7.5.6 fixes.
Thanks to KaptenJ4F for reporting the missed shots and the raised arm.
Thanks to Dual_Elites for reporting the Xbox B button issue.
Thanks to ShattForte for the four commits in pull request #2.
The detector uses the VISE SDK. See VISE-SDK-LICENSE.txt.
Please ask Agnar before re-uploading or reusing this mod. See LICENSE.txt.

Full changelog
https://github.com/Agnaren/agiis-euphoria/blob/main/CHANGELOG.md
