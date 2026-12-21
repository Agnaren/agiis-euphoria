**Brutal, dramatic ragdoll and injury reactions for GTA VI.**
Made by **Agnar**, with some help from Claude.

You can back out of the menu with **B** without setting off a queued reaction.
Agii also does less work on busy streets and leaves bystanders to get on with their day.

### Install

1. Close the game. If you're updating, back up `scripts/.data/agiis_euphoria.json`.
2. Download **Agiis-Euphoria-v7.5.4.zip** below. Copy **both** `scripts` and `plugins`
   into your game folder. Merge the folders and replace all four matching Agii files.
3. Start the game and press **F1** or **R1 + L1 + Up**.

Use **VISE 0.9.0** with its `scripts/lib` folder. Both Luau libraries are required.
The included `AgiisCompatibility.asi` detects Fight Club VI. Fight Club itself is optional.

### New in 7.5.4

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

Older changes are in [CHANGELOG.md](https://github.com/Agnaren/agiis-euphoria/blob/main/CHANGELOG.md).
