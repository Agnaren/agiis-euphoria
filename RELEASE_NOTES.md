**Brutal, dramatic ragdoll and injury reactions for GTA VI.**
Made by **Agnar**, with some help from Claude.

In the ring, Agii handles the blood and Fight Club VI decides who goes down.
Back on the street, ground fights last longer and people can take a few more shots on Standard.

### Install

1. Close the game. If you're updating, back up `scripts/.data/agiis_euphoria.json`.
2. Download **Agiis-Euphoria-v7.5.3.zip** below. Copy **both** `scripts` and `plugins`
   into your game folder. Merge the folders and replace the matching Agii files.
3. Start the game and press **F1** or **R1 + L1 + Up**.

Use **VISE 0.9.0** with its `scripts/lib` folder. Both new Luau libraries are required.
The included `AgiisCompatibility.asi` detects Fight Club VI. Fight Club itself is optional.

### New in 7.5.3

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

Older changes are in [CHANGELOG.md](https://github.com/Agnaren/agiis-euphoria/blob/main/CHANGELOG.md).
