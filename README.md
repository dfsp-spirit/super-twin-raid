# super-twin-raid
Super Twin Raid


## About

Super Twin Raid is a work-in-progress, side-scrolling, 2D shoot-em up video game with asymmetrical local coop support for PC. It's inspired by classics like Silkworm for the Amiga 500.

Technically, Super Twin Raid is build using the [Godot Engine](https://godotengine.org/) and the final version will be based on sprites rendered from 3D models hand-built by the developer in Blender. Early prototypes will come with placeholders based on my fearsome drawing skills. Don't say you haven't been warned.

## Running the prototype

Requires Godot 4.8 or newer. You just need the standard Godot version that comes with support for Godot script. You should **not** install the `.Net` version of Godot with C# support, and you do **not** need to install a `.Net` runtime.

Install Godot for your operating system and make sure the `godot` binary is on the PATH. Then:

Only once, clone the repo:

```bash
git clone https://github.com/dfsp-spirit/super-twin-raid.git
cd super-twin-raid/
```

In the local directory that contains your copy of the git repository:

```bash
godot -e --path .   # open the project in the editor
godot --path .      # run the prototype
```


## Level editor

Open the project with `godot -e --path .`; the enabled `STR Level Editor` plugin adds **Level Editor** and **Campaign Editor** tabs in the bottom panel. It edits JSON level files in `levels/` and campaign files in `campaigns/`, and has a Playtest button for launching a level. Level and campaign JSON files must be included in export presets (`*.json` include filter); exclude `addons/level_editor/` from game exports.

Player-created campaigns can be placed as zip files in `user://custom_campaigns/` (or `res://custom_campaigns/`). See `DESCRIPTION.md` for the zip layout.
