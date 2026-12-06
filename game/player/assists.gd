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


## The three settings a player steps through (1 / 2 keys, or the touch Easy buttons).
enum Mode { NORMAL, EASY, WALK }
const MODE_NAMES := ["Normal", "Easy", "Walk"]


func mode() -> Mode:
	if not enabled:
		return Mode.NORMAL
	return Mode.WALK if auto_walk else Mode.EASY


func set_mode(m: Mode) -> void:
	enabled = m != Mode.NORMAL
	auto_walk = m == Mode.WALK


static func next_mode(m: Mode) -> Mode:
	return (m + 1) % Mode.size() as Mode


func coyote_bonus() -> float:
	return extra_coyote_time if enabled else 0.0


func walks() -> bool:
	return enabled and auto_walk


func fall_scale() -> float:
	return fall_speed_scale if enabled else 1.0
