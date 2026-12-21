Agii's Euphoria v7.5.4 for GTA VI
Made by Agnar

Brutal, dramatic ragdoll and injury reactions, as a VISE script.
https://github.com/Agnaren/agiis-euphoria

INSTALL OR UPDATE

Use VISE 0.9.0 for Windows x64, including the scripts/lib folder that comes
with it. Fight Club VI is optional.

1. Close the game. If updating, back up your existing Agii files and
   scripts/.data/agiis_euphoria.json outside the game folder.
2. Copy both scripts and plugins into the game folder containing
   vise_core.dll. Merge the folders. Replace the matching Agii files
   and keep the other VISE files. Check that you have all four.

   scripts/agiis_euphoria.luau
   scripts/lib/agiis_euphoria_reactions.luau
   scripts/lib/agiis_euphoria_compat.luau
   plugins/AgiisCompatibility.asi

3. Start the game and press F1 or R1 + L1 + Up.

The two libraries are required even if you do not use Fight Club.
AgiisCompatibility.asi detects Fight Club. The mod itself runs in Luau.
Leave the VISE file size limit alone.

CONTROLS

F1 or R1 + L1 + Up opens the menu. Change these in Main.
Use the arrow keys or D-pad to move. Press Enter or A to choose.
Use Q and E or the shoulder buttons to change tabs. Space shows more
information where available. Backspace or B closes the menu.
Ctrl+Shift+R switches the mod on or off.
Hold Ctrl and Shift, then tap T in gameplay to run the selected reaction.
Pressing B or closing the menu cancels any pending shortcut.

NEW IN 7.5.4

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
  pressing R2. Each sequence takes 15 to 40 connected punches. Walking off
  early or taking a 2.5-second break ends the sequence. The game controls
  when the animation ends.
- A completed finish keeps the opponent down while Agii tracks them.
  Fights > Mounted fatal chance starts at 10% and applies once at the end.
  Set it to 0% if you only want knockouts.
- Standard uses 46% body shot damage and 38% arm and leg damage. Select
  Shots > Standard shot damage to change just those two settings.

SETTINGS AND SAVES

Your current settings and named saves stay in scripts/.data/agiis_euphoria.json.
In Save, use Save as... to name a setup before trying a preset. The menu
keeps up to 12 saves. Choose Standard (defaults), Realistic, Cinematic or
Brutal for a full setup. Save now checks that VISE kept your changes.

To share a named setup, close the game, put Share-Settings(OPTIONAL).bat in
the game folder and run it. It can export a .ragdoll file or import one as
a named save. The mod works without this tool.

CONFLICTS

- In GoreVI, turn off duplicate blood pools and slow motion in one mod.
- With BrutalFistfightsVI, turn off Better fist fights in Agii.
- Avoid other damage and ragdoll mods, trainer one-hit kills, NPC godmode
  and damage multipliers. Leave Kill anyone off during missions.

TROUBLESHOOTING

If F1 does nothing, check vise.log for "Agii's Euphoria v7.5.4" and
"agiis_euphoria". If a library is missing or mismatched, copy all four
files again from the same ZIP. Check Main > Menu key if you rebound F1.
If the menu flickers, try tick_hz = 240 in vise.ini.

If Fight Club is installed, Main should show Auto. If it shows Default
zones, check the detector in plugins. Restart after changing Fight Club's
mods/FightClub/venues.txt. Agii uses the three standard venues as a fallback.

To remove or roll back, close the game. Remove only the four Agii files
listed above or restore your backups. Keep VISE and your other mods.
Keep the settings file if you want to use those saves again.

CREDITS

Made by Agnar, with some help from Claude.
Thanks to Dual_Elites for reporting the Xbox B button issue.
Thanks to ShattForte for the four commits in pull request #2.
The detector uses the VISE SDK. See VISE-SDK-LICENSE.txt.
Please ask Agnar before re-uploading or reusing this mod. See LICENSE.txt.

Full changelog
https://github.com/Agnaren/agiis-euphoria/blob/main/CHANGELOG.md
