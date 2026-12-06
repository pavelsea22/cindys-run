class_name Assists
extends RefCounted
## Easy-mode settings for one player. Only movement and the level read these.

var enabled: bool = false
## Added to the character's coyote time.
var extra_coyote_time: float = 0.10
## Multiplies max fall speed (below 1 = slower, easier to steer landings).
var fall_speed_scale: float = 0.6
## Walk assist (easy mode's second step): walks on its own and stops at pits; jump is the only
## button needed. See AutoWalk.
var auto_walk: bool = false
## Later: no damage from enemies or hazards.
var invulnerable: bool = true
## Later: respawn next to the other player instead of at a checkpoint.
var respawn_near_partner: bool = true


func coyote_bonus() -> float:
	return extra_coyote_time if enabled else 0.0


func walks() -> bool:
	return enabled and auto_walk


func fall_scale() -> float:
	return fall_speed_scale if enabled else 1.0
