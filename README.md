# Agii's Euphoria for GTA VI

**Brutal, dramatic ragdoll and injury reactions, as a VISE script.**

Made by **Agnar**, with help from Claude Opus 5.5 (an AI by Anthropic).

People react to bullets, punches and cars like people: they stagger, grab their wounds, freeze in
shock, fight to stay on their feet, crawl away, bleed, beg, pass out, and die slowly, or live. Fist
fights last long and end in knockouts and concussions.

## Download

Get **Agiis-Euphoria-v7.5.2.zip** from the [Releases](../../releases/latest) page.

## What it does

- **Shots:** head, neck, heart, chest, belly, spine, arms and legs all play out differently. Many
  live through a headshot: dazed, stumbling, seizing or crawling. Every wound makes it worse: a limp,
  a worse aim, groaning, until they go down or pass out.
- **Guns:** pistols, SMGs, rifles, shotguns and snipers each have their own deadliness, damage,
  knockdown and bleeding.
- **Snipers:** a headshot drops them dead where they stand, and no sniper hit throws anyone. A body
  hit puts them down on the spot, or into a wall or car close behind them: they stumble back into
  it, hold themselves up a moment, slide down and sit there dying. Works at any range.
- **Panic and shock:** someone you shoot may run off screaming, drop the gun and charge at you,
  wander off crying for help, or freeze with a hand on the wound.
- **Fist fights:** long fights, fighter types, stamina, jelly legs, sucker punches, grabbing a car or
  a wall, giving up, round two, a beaten face that drips.
- **Knockouts:** out cold, the arms rise slowly and lock stiff, then a seizure, then still. Many wake
  up later and walk around hurt.
- **Head reflex:** a head hit makes the hands snap to the head, even on the dying and the just-killed.
- **Blood:** wounds bleed, drip as people move, and people bleed out. Blood on the ground is kept
  light so the game runs well on any PC (turn it up in the Blood tab).
- **Cars:** what happens to someone you hit depends on how fast you were going.
- **Falls:** a fall from a height hurts by how high it was: a broken leg that gives way, a broken
  arm held to the body, lying there crying until they pass out, or out cold at once. Nobody dies on
  impact, but some wake up screaming and die slowly. Falls into water are safe.
- **No limits (optional, off at first):** take the game's protection off people who can't be
  killed (nightclub staff, for example), your own group too, and an experimental try at guns where
  the game blocks them.
- **In-game menu (F1, or R1 + L1 + Up on a controller):** every setting explained in plain words,
  named saves, ready-made setups (Realistic, Cinematic, Brutal), the same settings in a window in
  VISE's own overlay, and an optional tool to swap settings with friends.

## Requirements

GTA VI with **VISE 0.5.2 or newer**, including the `scripts/lib` folder that comes with it.

## Install

1. Close the game.
2. Copy the `scripts` folder from the zip into your game folder (the one that already has
   `scripts/lib`). You should now have `scripts/agiis_euphoria.luau`.
3. Optional, only for sharing your saves with friends: copy `Share-Settings(OPTIONAL).bat` into the
   same folder. The mod doesn't need it.
4. Start the game and press **F1** (or R1 + L1 + Up on a controller).

Controls, saves, sharing, conflicts and troubleshooting are in `README.txt` inside the zip.

## If F1 does nothing

Look in `vise.log` in your game folder. If it gets no new lines while you play, VISE itself isn't
starting: another mod pack or loader has probably replaced VISE's `xinput1_4.dll`. Put VISE's file
back, or ask that loader's author how to load VISE next to it. If the log has lines starting with
`agiis_euphoria`, the mod is running: check that the key wasn't changed in Main > Menu key.

The first time you open the menu after starting the game, the game stops for a moment while VISE
builds the game's font for its menus. That happens once.

## Don't use it together with

- **GoreVI**'s blood pools and slow motion (turn them off in one of the two mods)
- **BrutalFistfightsVI** (or turn off "Better fist fights" in this mod)
- Other ragdoll or damage mods
- Trainer one-hit kills, NPC godmode or damage multipliers
- Mod packs or loaders that replace VISE's `xinput1_4.dll` with their own: VISE (and every Luau
  script) stops starting

## Is it safe?

- [`source/agiis_euphoria.luau`](source/agiis_euphoria.luau) is the full, readable source. The
  zip has the same code with the comments and indentation taken out, because the game only loads
  scripts up to 256 KB.
- The script only uses VISE's own functions: game natives, keyboard and pad input, drawing the menu,
  `vise.log`, and VISE's settings storage. It has no file access of its own, no network, and nothing
  to download.
- [`source/Share-Settings.bat`](source/Share-Settings.bat) (named `Share-Settings(OPTIONAL).bat` in
  the zip) is plain text too: a short batch header starts PowerShell on the rest of the same file.
  It only reads and writes the mod's settings file and `.ragdoll` files you pick, makes a backup
  before every import, and refuses to run while the game is open. Windows may say "Windows
  protected your PC" the first time you run it, because it came from the internet: click
  **More info**, then **Run anyway**.

## Credits

- **Agnar**: the idea, the design, and hours of testing in game.
- **Claude Opus 5.5** (Anthropic): helped write the code.

## Permissions

Copyright (c) 2026 Agnar. You may download and use this mod, read the source to check it, and share
the link to this page. Please don't re-upload it or reuse its code elsewhere without asking Agnar
first. See [LICENSE.txt](LICENSE.txt).

Not made by or affiliated with NaturalMotion (the makers of the euphoria engine), Rockstar Games or
Take-Two.
