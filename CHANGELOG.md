# Changelog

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
