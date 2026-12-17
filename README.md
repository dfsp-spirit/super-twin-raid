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

The game starts in a menu. `New Game`/`Resume` starts or returns to the game, `Settings` holds `Controls`, `Game Options` and `Audio` (placeholders for now). In-game the menu also offers `Quit to Main Menu` (ends the run and returns to a fresh boot menu); `Exit to Desktop` is available from both. Navigate with the arrow keys/left stick/D-pad, confirm with `Enter`/`A` or by left-clicking an entry (hovering highlights it with the mouse), go back with `Esc`/`B`. `Esc` or the controller's `Start` button opens the menu in-game; at the top level it resumes, while deeper levels it goes one level up.

Prototype controls (both players share one keyboard):

* Jeep: `A`/`D` drive, `W` or `Space` jump, `Shift`/`Ctrl` or `R`/`F` aim cannon up/down, `<`, `M` or `T` fire, `S` toggle auto-fire
* Helicopter: arrow keys fly, right `Ctrl` fire, right `Shift` toggle auto-fire

The `<` key is the one between left `Shift` and `Y` on ISO (e.g. German) keyboards.

A placeholder spawner currently sends three enemy types at you: red kamikaze helicopters flying straight at the helicopter (2 hits to destroy), ground turrets that stay fixed relative to the scrolling ground (3 hits), and teal missile turrets described below. It also drops a yellow `Power Shot` pickup every few seconds, alternating between a low ground pickup for the jeep and an airborne one for the helicopter. Collecting it doubles the jeep's cannon (a second stream angled 6° upward from the main one) or adds a parallel front stream to the helicopter (the 45° gun is unchanged). The upgrade is lost when the vehicle is hit; the HUD shows which vehicle currently has it. White shield pickups have 14 HP and get redder as they take bullet damage; shooting one down flashes the screen white and deals 5 damage to enemies on screen without harming players or other pickups. Collecting a shield grants temporary invulnerability (shown as a bubble around the vehicle). Enemy helicopters occasionally telegraph and fire a small, slow, straight-flying missile (indestructible by your shots) at the helicopter (70%) or jeep (30%), with randomized firing windows once fully on screen and again late in their pass. The teal missile turret is also ground-fixed, but has a launcher pointing straight up: after it has fully entered the screen it waits about 2 seconds, then fires slow destructible homing missiles (1 hit) straight up every 2 seconds. Homing missiles follow the helicopter whenever it is present, otherwise the jeep; they have a limited turn rate, so they can end up circling a close target instead of hitting it. Enemies explode when destroyed, and touching one destroys it while the player briefly blinks. Lives and respawning are not implemented yet.

With gamepads (Xbox layout), pad 1 drives the jeep and pad 2 the heli, so connect the jeep's controller first:

* Jeep pad: left stick/D-pad move, `A`/left trigger/D-pad up jump, `LB`/`RB` or the right stick's vertical axis for cannon up/down, right trigger or `X` fire, `Y` auto-fire
* Heli pad: left stick/D-pad fly, right trigger or `X` fire, `Y` auto-fire

While playing, `F1` assigns the first connected pad to the heli (and the second, if present, to the jeep); `F2` assigns the first pad to the jeep. `F3` forces the jeep back to keyboard-only, `F4` does the same for the heli; pressing `F1`/`F2` clears the matching keyboard-only flag. With a single pad, the other vehicle stays on keyboard.

On Linux, Xbox One controllers work out of the box through the kernel `xpad` driver — check with `lsusb` or `evtest` if one is not detected.