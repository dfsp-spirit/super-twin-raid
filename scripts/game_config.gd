extends RefCounted

## Horizontal scroll speed of the camera in pixels per second. Anything that
## should stay fixed relative to the ground drifts left at this speed in
## playfield (screen) coordinates.
const SCROLL_SPEED := 120.0

## Playfield-local y of the ground surface (top of the floor collider).
const GROUND_Y := 120.0

## Display names for the levels, in order.
const LEVEL_NAMES := ["Green Hills", "Yellow Desert", "Seascape"]

## Lives per player (each player has their own pool).
const START_LIVES := 3
## Shared continue pool for both players (fixed; not configurable in the menu).
const CONTINUES := 2
## Seconds an out player has to press fire and spend a continue.
const CONTINUE_WINDOW := 10.0

const RESPAWN_DELAY := 0.9
const RESPAWN_INVULNERABLE := 3.0
## Respawn clears basic enemies in this radius around the death position.
const RESPAWN_BLAST_RADIUS := 110.0
const RESPAWN_BLAST_DAMAGE := 3

## Score awarded when picking up a power shot the player already owns.
const POWER_SHOT_BONUS := 100

## An active shield damages touching enemies in this interval.
const SHIELD_CONTACT_INTERVAL := 0.2
const SHIELD_CONTACT_DAMAGE := 2
