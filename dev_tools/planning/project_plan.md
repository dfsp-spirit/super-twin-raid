# Project Plan for Super Twin Raid (STR)

## Goals: Develop a Silkworm-like 2D shmup for PC, with support for local coop (PvE).

## Properties:

* The entire game consists of 2D sprites, it is not 2.5D and has no support for displaying meshes or other 3D assets, no dynamic lighting, etc.
* It should be easy to generate distribution-ready versions for PC (x86, x64). If feasible without much extra effort, a web-based version would be a nice extra.
* The game is a hobby project, and it is a priority to get to a testable prototype version early, to prevent lots of wasted effort with developing too many complex systems too early that may turn out not to be fun and may need to get replaced
* It should use an established game engine, like Godot
* We do not intend to invest (lots of) money into store assets or other things. We prefer to make our own, simple assets (sprites, sounds). For the prototype, using placeholders like art with an open license is fine, but in the end we want a consisten art style, not a collection of random assets. Looks are important to us.


## Required Features:

* Auto-scrolling game world in 2D, it never stops, not even at bosses.
* Asymmetrical gameplay option: one can play in helicopter or jeep, and in coop, one of each. The levels are designed in a way that it is possible to finish them alone and the jeep or the helicopter. We may need to mark enemies as coop-only to adjust difficulty, maybe even heli-only or jeep-only in single-player later. Or adapt difficulty in other ways, e.g., scale enemy health. Vehicle is fixed for entire run once selected.
* Player Movement:
    - Both the heli and the jeep can move left and right (forward and backwards, from their own perspective) within the moving field of view.
    - The heli can also move up and down (including 45 degrees down/up)
    - The jeep can jump, allowing it to evade rockets and jump over fast suicide-car style enemies or anti-vehicle mines
    - The ground is always completely flat, so there is no need for terrain following for the jeep.
    - The jump high of the jeep is low, and the heli has a minimal height, so actually they cannot even overlap / collide. Whether you play alone or in coop also thus does not affect the space you have to dodge enemy attacks in any way.
* Enemy movement:
    - Enemies can just go off-screen or stay on screen forever, depending on enemy type (like suicide cars trying to hit jeep player, or fixed stuff like ground turrets, they will just leave screen if not destroyed).
    - Some enemies (air only) may linger around for a limited and defined time, i.e., fly/drive backwards (from their perspective) with scroll speed, i.e., just stand still relative to the pixel position on the monitor. (But they can only hang out in this way at the right part of screen, near their entry point: neither of the players can shoot backwards) if not destroyed. In any case, it never happens that screen/world is stuck while the game waits for player to clear a wave or for other reasons, not even on death.
    Note that the level design must make sure lingering enemies do not overlap with the next enemies spawning during linger time.
    - Bosses always linger, without any time limit.
* Player death: the player respawns quickly (the world keeps scrolling), causing damage that destroys basic enemies in a medium area around it, and is invulnerable for a few seconds after respawning. They respawn where they died.
* In coop, both players see the SAME screen all the time: its not split-screen, its shared screen.
* Player weapons that enable a single player to still complete the maps:
    - the Heli has a powerful weapon that shoots straight forward (a line of missiles, or with upgrade 2 lines, that acts almost like a beam: its missile after missile) AND a small gun that fires down and forward at a fixed 45 degree angle
    - the Jeep has a single cannon in the back that should a similar stream of bullets (2 streams with powerup). But using 2 keys for gun-up and gun-down, the weapon can be aimed: from straight up to parallel to the ground, in front of the jeep. Planned change: also allow aiming backwards behind the jeep (sweeping from straight up through forward to backward).
    - For the heli, the powerup just adds a parallel stream of front missiles, and does not affect the 45 degrees gun. for the jeep, the powerup adds a 2nd stream of bullets to the aimable gun, however not in parallel, but with a slight angle of about 5 to 10 degrees, so the jeep can cover a slighlty whider area with the upgrade (to make aiming at trash targets easier), but the angle is low so that larger, powerful enemies like bosses can still be hit with both streams of bullets at once.
* Input support: Game controllers (e.g., Xbox One controller for PC), and alternatively keyboard. It should be possible to play with 2 people on one keyboard for people who do own any controllers.
* Pre-made levels, with hard-coded positions for enemies (including rows of them flying in typical shmup patterns).
* Upgrades: only during a run: upgrades like double-shot that are lost on hit
* Different enemy types, similar to SW:
    - different helicopters, fighter jets, tanks, jeeps, mines, obstacles
    - enemies attack with:
        * no weapons at all (like fast jets, mines, large rockets going straight up from the ground out of missile tubes, ground obstacles which are a threat mainly because you can crash into them)
        * guided missiles, that can be destroyed by player fire
        * unguided missiles, that cannot be destroyed by player fire
* Shields that give temporary invulnerability, but can also alternatively be shot with a few hits to explode, dealing massive damage to all enemies on screen.
* Collisions kill the player, unless they have a shield active, in which case the player deals high damage in short time intervalls to enemies they touch. In coop, the heli and jeep cannot collide (due to different space/heli min flying height) or hurt each other
* Killing enemies increases ones score
* Players have their own limited number of lives (per player, also in coop), and a shared, fixed number of continues (not configurable in settings, so highscores stay comparable). When a player runs out of lives they are out, and the remaining player can finish the level solo; the game ends only when both players are out and no one continues. An out player can use a continue immediately while the level keeps running: their HUD flashes "FIRE TO CONTINUE" in red, and pressing fire (must have been released first; auto-fire does not count) spends one continue, revives them in place with full lives, and resets their score to 0. Score never gives extra lifes, it is just a score. We may introduce an extra life as a collectable item.
* Powerups must be placed on screen so that either jeep or heli can pick them up (their area of service is distinct, so that is the case automatically), and that one player cannot take both.
* The game should prevent the annoying shmup trap where a player is lost because they were hit once and now do not have the double-shot (or other powerups) anymore, and this lack of firepower leads to inevitable death later. Preventing such issues can be achieved, for example, by providing again the double-shot power-up before bosses or hard parts of a map. Picking up a power-up you already have should give a score bonus instead.
* It would be very nice to have an easy-to-use level editor, maybe even campaign editor (just a list of levels with ordering).
* One should be able to unlock something by finishing levels. Not permanent upgrades, but maybe a different skin for your vehicle or something? Need to think about this a bit more.
* Amount of content:
    - 5 levels: Greenish/temperate area, seascape, yellow desert, brown desert, night in the mountains.
    - Each has a few minutes of play time and they introduce new harder enemies (but older enemies also can occur, so variety also increases).
    - Each level features a boss at the end.
* Scoring: in coop, the player who gets the last hit (killing blow) on an enemy gets the score, except for bosses its always shared.
* HUD: minimal, at the top of screen only, not over the play area. Shows number of lifes, score, shield/invulnerability state, upgrades (double-shor or not). The shields are also clearly visible in-game as a cloud around player, and the double-shot from seeing your shots, so the HUD is only very rarely consulted by players.
* Pause button.
* Game speed independent of frame rate. Frame rate cap to save power/noise/heat, in menu.
* Controls, with the following defaults:
    - Keyboard:
        * Jeep:
            * a: move left
            * d: move right
            * w: jump
            * left shift: cannon angle up
            * left ctrl: cannon angle down
            * <|> (the key between left shift and y): shoot
            * b: alternative for cannon angle up
            * n: alternative for cannon angle down
            * m: alternative for shoot
            * s: toggle auto-fire on/off
        * Helicopter
            * arrow-up: fly up
            * arrow-down: fly down
            * arrow-left: fly left
            * arrow-right: fly right (combinations like up+right = 45 degrees up are possible)
            * right control: shoot
            * right shift: toggle auto-fire on/off
        * General:
            * pause key: pause/continue
            * ESC: open menu (pauses as well)
            * menu controls:
                * wasd and arrow keys possible. the 2 middle keys navigate up/down in menu.
                * the right-most key (right-arrow/d) is confirm/enter menu level (alternative key: Enter)
                * the left-most key (left-arrow/a) is leave menu level (alternative key: escape)
                * if paused, the menu has a continue button
    - Game Controller
        * Jeep
            * left DPAD or left stick: move left/right.
            * right trigger or X (left-most of the 4 buttons on the right): shoot
            * A (lower of the 4 buttons on the right): jump
            * left/right shoulder button: change cannon angle (left: up, right: down/to front)
            * Y (top of the 4 buttons on the right): toggle auto-fire on/off
        * Helicopter:
            * left DPAD or left stick: move
            * right trigger or X (left of the 4 buttons on the right): shoot
            * Y (top of the 4 buttons on the right): toggle auto-fire on/off
        * General:
            * menu button: menu
            * pause: pause

## Sprite and Asset Workflow

### General sprite conventions

* All gameplay sprites are exported at the native `640x360` viewport pixel size and displayed 1:1 (the project uses nearest-neighbour filtering, no mipmaps). Avoid non-integer engine scaling.
* One entity/vehicle gets one folder under `assets/sprites/...` with `snake_case` names. Source concept sheets stay in `dev_tools/concept_art/` and are never imported into Godot as-is; only processed RGBA PNGs go into `assets/sprites/`.
* Frames belonging to the same vehicle/state set share the exact same canvas size and the same anchor/pivot offset. Trim the set once to its union bounding box; never trim each frame independently.
* If multiple frames are stored in one fixed-grid sheet/strip, every cell has the same size, frames are placed at exact positions (e.g. `x = frame_index * cell_width`), and the anchor stays at the same pixel offset inside every cell. 0 px spacing is fine for a fixed grid with nearest filtering at 1:1 scale; use 2 px transparent padding around cells if sprites are packed into an atlas or ever rotated/scaled. Avoid arbitrary variable gaps without rect metadata.
* Detached transient effects (shell casings, launched projectiles, smoke) are separate effect sprites, not baked into vehicle frames. Muzzle flashes attached to the weapon may stay in the firing frame.
* Gameplay-relevant anchors (vehicle origin, turret pivot, muzzle offsets) are stored explicitly in the scene/script or in a small metadata file.

### Player vehicle sprites

* Heli states: `idle`, `fire_forward` (front cannon only), `fire_both` (front cannon + 45-degree gun). In current gameplay every shot fires both guns, so `fire_both` is the firing frame and `fire_forward` is reserved for a possible future weapon split. Firing is event/cooldown driven, not a looping animation: show the firing frame for a short flash time after each shot, then return to `idle`.
* The Jeep is split into a static hull sprite and a separate rotating turret sprite (gun housing + barrel) drawn pointing right at 0 degrees. A fixed roof mount/pedestal can stay with the hull. The concept sheet's three turret columns are source/reference for separating and cleaning up the hull and turret, not runtime states.
* The Jeep turret rotates continuously in-engine to match the actual aim direction; do not snap between two or three fixed poses. Aim arc: `[-180°, 0°]` in Godot rotation convention, i.e. `0°` forward/right, `-90°` straight up, `-180°` backward/left (planned extension of the current forward-only arc). The turret pivot sits at the roof mount and the muzzle marker at the barrel tip in turret-local coordinates, so bullet spawning stays aligned at all angles.
* Runtime rotation with nearest filtering is acceptable for the prototype. For final 3D-rendered art, either keep runtime rotation if it looks clean or pre-render the turret at fine angle steps (e.g. 24-32) and snap to the nearest one.
* Heli concept sheet: only the middle row is a true side profile; top and bottom rows are 3/4 view and are not used. Jeep concept sheet: all rows are side profile; pick one chassis row and use all three turret columns to recover the roof pixels hidden behind the gun and to isolate the turret.
* When replacing the placeholder `Polygon2D` visuals with sprites, re-check and retune collision shapes, sprite offsets and muzzle offsets; the new sprites are larger than the current placeholder shapes.

### Concept art processing

* Work from the full-resolution JPEGs. Key out all saturated magenta pixels globally, including enclosed holes (between roll-cage bars, wheel spokes), not only border-connected background.
* Despill/neutralize magenta cast in a 3-4 px band around cut edges; otherwise JPEG chroma bleed leaves pink halos on dark backgrounds.
* Use hard alpha, remove isolated noise specks, and crop each vehicle's state set to a common union canvas.
* Downscale with premultiplied alpha to the per-vehicle target size, then harden alpha and save lossless RGBA PNGs. Choose sizes relative to the `640x360` viewport and gameplay readability; the two concept sheets are not at consistent relative scale. Starting targets from the current art: Heli about `128x61`; Jeep about `112x80` with the vertical-turret frame sharing the canvas, or about `112x61` for the hull alone.
* In Godot, import as lossless PNG with nearest filtering and mipmaps disabled (project default `default_texture_filter=0` is already nearest).

### Godot wiring

* Replace placeholder `Polygon2D` vehicle visuals with `Sprite2D` (or `AnimatedSprite2D`/`SpriteFrames` if a state set grows). Keep the gameplay origin/collision shapes, and align sprites via offset so e.g. Jeep wheels touch the ground.
* Jeep scene structure: hull sprite behind, `TurretPivot` at the roof mount containing the rotating turret sprite and `MuzzleMarker`. Keep draw order sensible relative to the shield bubble/aura.
* Keep vehicle-specific constants (aim speed, aim limits, sprite offsets, muzzle offsets) close to the corresponding script/scene.

## Prototype
* 1 level (hand-built), with placeholder graphics and sounds
* Default key / control layout only
* key questions to answer:
    - Is jeep aiming fun?
    - Does jeep have to many keys?
    - Is the screen still readbale in coop?
    - Can the heli#s weak 45 degrees cannon damage cope with ground threats?

## Required only at late stage in development
* More complex goose miniboss with animation that gets constructed in the air out of several flying parts
* Proper sounds, music, etc. But we need some placeholder sounds for the prototype.
* Level editor
* Rebindable controls


## Explicitely out of scope:

* Non-local multiplayer over the internet
* Rogue-lite progression with permanent upgrades
* 2.5D or 3D, support for meshes, lighting, etc. It's strictly a 2D sprite-based game.
* Floor as curves, and the thus the need for the jeep to follow special terrain. The ground is always flat.


## List of enemy attack types and enemies

* There are only a very limited number of enemy attack types, and each of them is used by several different enemy types
* one enemy model always uses only one fixed attack type, so players know what attack to expect when seeing the enemy
* In later maps, there are variations of enemies which act the same as other enemies but have a different model and may be slightly more dangeours, e.g., have higher fire rate or their ammo flies a bit faster

### Enemy attack types

* Unguided missiles (see feature list above): fired at current player position (heli or jeep). Fly in straight line. Indestructible, so player has to move to avoid.
* Guided missiles (see feature list above): slightly homing, destructible.
* Collision: the player takes damage when he collides with enemies. Some enemies, like ground mines, do not shoot, and the risk of collision is their only danger.

### Enemy types

Many enemies spawn not alone, but as a squad of identical enemies that follow an identical path on the screen. Typically 4 to 8 of them. In the extreme case, it may only 1, but we should in general think of enemies as squads.

* Fast crash heli: fast helis that do not shoot but the heli player must avoid crashing into them
* Attack jet: very fast, late-game variant of the fast crash heli.
* Attack heli unguided: slower heli that shoots at both players with Unguided Missiles
* Attack heli guided: slower heli that shoots at both players with Guided Missiles
* Tank guided
* Tank unguided
* Ground-based attack turret guided
* Ground-based attack turret unguided
* Ground mine, indestructible. Jeep needs to jump over it.
* Ground mine, destructible. Jeep needs to jump over it. Jeep cannot shoot it due to the cannon not being able to go low enough to hit it (its very flat), but heli can help jeep by shooting it with 45 degree weak cannon. Use sparingly: people may play jeep only!
* Air mine, destructible.
* Air mine, indestructible.
* Underground missile silo: hole in ground that periodically releases large, destructible, unguided missiles that move straight up at constant speed. Jeep need to drive over silo at a time when no missile is coming out of it. There is no need to jump over it, as long as there is no missile coming out, simply driving over it does not damage jeep. Heli can shoot missiles unless they are directly below or already behind it, then the only option is to avoid. Jeep can shoot backwards after driving over heli to shoot them and help heli.
* Spinner: Slow heli firing indestructible rockets, all at once, in 8 directions at regular intervals. Very dangerous, therefore typically alone, not in larger squads.
* Strafer: Heli that flies very low, at a height jeep can jump to. At first it does nothing. WHen reaching ~ middle of screen, it accelerates and starts shooting a dangerous and continuous stream of destructible missiles down at a 45 degrees angle towards jeep, until it leaves screen on left or is destroyed. Priority target, major threat for jeep.
* Charged missile batterie: ground based turret that has a setup animation, e.g., moving barrel from horizontal to 45 degrees up. When done, it fires a fast volley of indestructible, unguided missiles at heli. Priority target, high threat for heli.
* Laser-guided FLAK: Similar to charged missile batterie but fires indestructible, fast gatling gun, similar to the one used by players, with spread at heli. Points a targeting laser at heli during setup animation. Priority target, high threat for heli.
* Air-dropped crash tank: tank-like thing without cannon, dropping from sky into the screen on a parachute. Parachute can be shot, then it drops faster. After hitting ground, it accelerates to the left, the jeep needs to jump over it if not killed in time. Often used in groups. Dangerous to jeep. The heli only needs to take care to not be too much on the right side of screen in the beginning, or he risks being hit by one from above.


#### Sub-Bosses and Bosses

Early levels end with 1 boss, later levels typically also feature a sub-boss roughly at the middle. Last levels may have 2 sub bosses.

* Sub-Boss: Snake Heli: a larger heli that consists of several parts that have a longer animation in which they are assembled, during which it is already vulnerable. once assembled, shoots indestructible unguided missiles at players un burst. has a weakspot underneath, the jeep can hit it rather easily, on which it takes double damage. high health.
* Large Heli Boss: Large heli that shoots both desctructible and indestructible missiles in separate bursts at both players. Flies slowly up and down, and slightly left and right. Especially dangerous for jeep when very low and close to jeep (farthest on left).
* Large Tank Boss: Large tank that fires both desctructible and indestructible missiles in separate bursts at both players. When damaged enough, upper part with rl gets destroyed, and it speeds to the left out of screen, the jeep has to jump over it. It is not indestructible in that state, but still has so much health that both players need to hit almost every shot (or need special damage like shooting a shield) to kill it. Killing 2nd form is rare.