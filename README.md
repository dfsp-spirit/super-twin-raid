# super-twin-raid
Super Twin Raid


## About

Super Twin Raid is a work-in-progress, side-scrolling, 2D shoot-em up video game with asymmetrical local coop support for PC. It's inspired by classics like Silkworm for the Amiga 500.

Technically, Super Twin Raid is build using the [Godot Engine](https://godotengine.org/) and the final version will be based on sprites rendered from 3D models hand-built by the developer in Blender. Early prototypes will come with placeholders based on my fearsome drawing skills. Don't say you haven't been warned.

## Running the prototype

Requires Godot 4.8 or newer.

```bash
godot -e --path .   # open the project in the editor
godot --path .      # run the prototype
```

The game starts in a menu. `New Game`/`Resume` starts or returns to the game; `Highscores` shows the per-vehicle tables; `Settings` holds `Controls` (full keyboard/gamepad reference), `Game Options` (`FPS Cap`: Unlimited/60/75/90/120/144/240, applied via `Engine.max_fps`) and `Audio` (`SFX Volume` 0–100% in 10% steps, applied to the `SFX` bus and muted at 0%). Values on those pages adjust with left/right or `Enter`/`A` and persist in `user://settings.cfg`. In-game the menu also offers `Quit to Main Menu` (ends the run and returns to a fresh boot menu); `Exit to Desktop` is available from both. Navigate with the arrow keys/left stick/D-pad, confirm with `Enter`/`A` or by left-clicking an entry (hovering highlights it with the mouse), go back with `Esc`/`B`. `Esc` or the controller's `Start` button opens the menu in-game; at the top level it resumes, while deeper levels it goes one level up.

Prototype controls (both players share one keyboard):

* Jeep: `A`/`D` drive, `W` or `Space` jump, `Shift`/`Ctrl` or `R`/`F` aim cannon up/down, `<`, `M` or `T` fire, `S` toggle auto-fire
* Helicopter: arrow keys fly, right `Ctrl` fire, right `Shift` toggle auto-fire

The `<` key is the one between left `Shift` and `Y` on ISO (e.g. German) keyboards.

Player shots and enemy unguided missiles disappear when they reach the ground; homing missiles explode with the usual explosion on ground impact.

The prototype has three levels driven by `scripts/level.gd`. Level 1 (green, steep hills) has a fixed ~82 second timeline of waves and ends with the Large Heli Boss; level 2 (yellow desert, gentle dunes) mixes randomized waves and pickups for ~82 seconds and ends with the Large Tank Boss; level 3 (seascape with a wooden pier, light blue sea and gentle waves) has longer, denser randomized waves for 90 seconds including attack jet squads and a Snake Heli sub-boss around 40 s, and ends with the Large Heli Boss. Beating a level carries scores, lives (an out player is revived with 1 life), continues used/left, kills and stats into the next one; beating level 3 shows the victory results screen. Squads of 4–6 red kamikaze helicopters (2 hits, 20 points) fly straight at the helicopter, ground turrets stay fixed relative to the scrolling ground (3 hits, 15 points) and fire indestructible shells straight to the left along the ground at fixed 2 second intervals regardless of where the players are (the jeep can jump over them), and teal missile turrets are described below (3 hits, 25 points). Yellow `Power Shot`, white shield and green `+1` extra-life pickups are placed on the timeline, alternating between a low ground pickup for the jeep and an airborne one for the helicopter; an extra-life pickup grants one additional life and is counted in the end-of-run stats. Collecting a power shot doubles the jeep's cannon (a second stream angled 6° upward from the main one) or adds a parallel front stream to the helicopter (the 45° gun is unchanged); picking one up while already upgraded awards a 100 point bonus instead. The upgrade is lost when the vehicle is hit; the HUD shows which vehicle currently has it. White shield pickups have 14 HP and get redder as they take bullet damage; shooting one down flashes the screen white and deals 5 damage to enemies on screen without harming players or other pickups. Collecting a shield grants temporary invulnerability (shown as a bubble around the vehicle), and an active shield damages enemies it touches every 0.2 seconds. Enemy helicopters occasionally telegraph and fire a small, slow, straight-flying missile (indestructible by your shots) at the helicopter (70%) or jeep (30%), with randomized firing windows once fully on screen and again late in their pass. The teal missile turret is also ground-fixed, but has a launcher pointing straight up: after it has fully entered the screen it waits about 2 seconds, then fires slow destructible homing missiles (1 hit, 5 points) straight up every 2 seconds. Homing missiles follow the helicopter whenever it is present, otherwise the jeep; they have a limited turn rate, so they can end up circling a close target instead of hitting it. Four more enemy archetypes appear in both levels (randomly mixed into level 2):

* **Strafer** (4 hits, 40 points): a dark low-flying heli (y = 36, reachable by a jumping jeep) that does nothing until the middle of the screen; it then accelerates and sprays a continuous stream of destructible missiles down-left at 45° (3 points each, destroyed by any player shot, explode on the ground).
* **Ground mines** (10 points): flat obstacles on the ground the jeep must jump over. Destructible ones can be shot (mostly by the heli's 45° gun; the jeep cannon can't angle low enough); indestructible steel-spiked ones cannot be destroyed at all (bullets pass over them) and only need to be jumped.
* **Air mines** (10 points): free-floating mines drifting left with the world at heli altitudes. Destructible orange ones (2 hits) and indestructible grey ones (untouchable); touching either kills a player.
* **Air-dropped crash tank** (5 hits, 30 points): enters high from the right on a parachute, drifting left. The canopy is shootable — one hit cuts it and the tank drops much faster. On landing it accelerates left along the ground; the jeep must jump over it if it isn't destroyed first.
* **Underground missile silo**: a ground pit that is harmless to drive over. After fully entering the screen it waits 1.2 s and then launches a big, slow, destructible missile straight up every 2.2 s (3 hits, 15 points). The heli must dodge or shoot them; driving over the pit while a missile is emerging is deadly.
* **Charged missile battery** (4 hits, 40 points): ground turret that visibly charges for 1.2 s (yellow glow, barrel swiveling up from horizontal to 45°), then fires a volley of 3 fast (320 px/s) indestructible missiles aimed at the helicopter; 2.2 s cooldown, repeat. Priority target for the heli.
* **Laser-guided FLAK** (4 hits, 45 points): ground turret that tracks the helicopter for 1 s with a red targeting laser and rotating barrel, then fires a burst of 12 fast (520 px/s) indestructible gatling bullets with slight spread; 1.8 s cooldown, repeat. Priority target for the heli.
* **Attack heli, unguided** (3 hits, 30 points): steel-blue heli flying slowly across the screen; once fully visible it fires an indestructible unguided missile at the current position of the helicopter or jeep (alternating) every 1.7 s.
* **Attack heli, guided** (3 hits, 35 points): purple heli variant that instead fires destructible homing missiles (115 px/s) at both players (alternating) every 2 s.
* **Attack tank, unguided** (5 hits, 40 points): ground tank drifting with the world, its turret tracking and firing an indestructible unguided missile at both players (alternating) every 1.8 s.
* **Attack tank, guided** (5 hits, 45 points): variant firing destructible homing missiles at both players every 2 s.
* **Spinner** (8 hits, 80 points): slow, dark heli that once fully on screen fires 8 indestructible rockets all at once in evenly spaced directions every 2.2 s. Dangerous; spawns alone.
* **Attack Jet** (2 hits, 25 points): very fast (540 px/s), sleek, non-shooting crash variant that flies straight across the screen; appears in level 3's random wave pool as squads of 4–6, aimed at the helicopter.
* **Snake Heli (Sub-Boss)** (50 hits, 200 points shared between both players): appears once in level 3 around the 40 second mark. It flies in from the right while five parts (body, head/cockpit, tail, rotor, missile pod) fly in one by one and assemble over ~2 s; it is already vulnerable during assembly, and it hovers/weaves gently once assembled. It fires bursts of 4 indestructible unguided missiles (0.14 s apart, then 1.6 s idle) at both players alternately. Its glowing belly weak spot below the hull takes double damage and is easy for the jeep to hit from below. It does not count as a level boss.

Enemies explode when destroyed. Each level ends with a boss:

* **Large Heli Boss** (level 1 and 3; 80 HP, 500 points shared): enters from the right, then hovers near the left side of the screen weaving slowly up/down and left/right while alternating bursts of 4 indestructible unguided missiles and 3 destructible homing missiles, aimed at both players alternately.
* **Large Tank Boss** (level 2; phase 1 60 HP, 300 shared points; phase 2 40 HP, 500 shared points): drives in from the right and holds position on the ground while alternating bursts of 4 unguided and 3 homing missiles at both players. When its upper launcher is destroyed it becomes a wreck (upper part hidden, darker hull) that speeds left along the ground — the jeep must jump over it. The wreck still takes damage; killing it before it leaves the screen is rare but awards the full 500 points and boss kill credit; if it escapes off-screen left the level still completes.

Each vehicle has its own pool of 3 lives. Touching an enemy or enemy missile kills the player unless shielded or invulnerable; the enemy itself survives the collision. After a short delay the player respawns where they died, destroys basic enemies in a medium radius around the respawn point, and stays invulnerable for a few seconds (blinking). Dying also removes any active power shot or shield. Killing an enemy awards its score to the player whose shot landed the killing blow (only one player gets it; boss scores and boss kills are shared). When one player runs out of lives they sit out and the other continues solo. There is a shared fixed pool of 2 continues. Nothing pauses for this: the level keeps running. Losing the last life plays a low "player out" sound and shows a brief flashing red banner at the top (`JEEP IS OUT — PRESS FIRE TO CONTINUE`, or just `JEEP IS OUT` when no continues remain), and the out player's HUD entry keeps flashing `FIRE TO CONTINUE` in red. Pressing their fire button (it must be released once first, and auto-fire does not count) spends a continue, revives them in place with full lives and resets their score to 0. The run ends only when both players are out and no one continues: if both are out while continues remain, the game gives a 5 second grace window for someone to press fire, then shows the results screen. The HUD is a single subtle row at the top edge showing lives, score, and active state (`POWER`, `SHIELD`, `INVULN`, `RESPAWN`, `OUT`, or the flashing continue prompt) for each vehicle.

Finishing level 1 or 2 shows a level-complete screen: `LEVEL N COMPLETE`, the completed level's name (e.g. `GREEN HILLS`), that level's per-player stats (score earned, lives lost, bonus lives collected, kills per enemy type, continues used during the level) and at the bottom `Now approaching: <next level name>` plus `PRESS ANY KEY TO CONTINUE`. Any key/button dismisses it and loads the next level.

When the run ends, a `YOU ARE DEAD` screen appears showing both total scores, kills per enemy type, lives lost, bonus lives collected and continues used; any key returns to the main menu. Beating the final level shows `YOU BEAT THE GAME` with the same run totals; any key returns to the main menu. Both screens save positive scores to per-vehicle highscores (no names, just score and date/time, top 10 each, stored in `user://highscores.json`), shown side by side from the main menu's `Highscores` option.

## Placeholder audio

All current SFX are procedurally generated placeholders (no third-party assets): `assets/audio/sfx/*.wav`, produced by `dev_tools/audio/generate_sfx.py` using numpy/scipy. Re-run `python3 dev_tools/audio/generate_sfx.py` after tweaking recipes; Godot needs a reimport afterwards. The `Sfx` autoload (`scripts/audio.gd`) plays them through a pooled set of `AudioStreamPlayer`s on a dedicated `SFX` bus (routed to `Master`), with per-sound base volumes and slight pitch randomization. Hooked up for player fire, enemy missile launches, explosions, player-out sting, shield/power-up/extra-life pickups, shield break/contact ticks, and menu navigation plus game over/victory/continue.

With gamepads (Xbox layout), pad 1 drives the jeep and pad 2 the heli, so connect the jeep's controller first:

* Jeep pad: left stick/D-pad move, `A`/left trigger/D-pad up jump, `LB`/`RB` or the right stick's vertical axis for cannon up/down, right trigger or `X` fire, `Y` auto-fire
* Heli pad: left stick/D-pad fly, right trigger or `X` fire, `Y` auto-fire

While playing, `F1` assigns the first connected pad to the heli (and the second, if present, to the jeep); `F2` assigns the first pad to the jeep. `F3` forces the jeep back to keyboard-only, `F4` does the same for the heli; pressing `F1`/`F2` clears the matching keyboard-only flag. With a single pad, the other vehicle stays on keyboard.

On Linux, Xbox One controllers work out of the box through the kernel `xpad` driver — check with `lsusb` or `evtest` if one is not detected.