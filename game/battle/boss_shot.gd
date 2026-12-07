class_name BossShot
extends Node2D
## Something a boss throws or breathes. Moved by BossBattle on physics ticks; no physics body.


func step(_dt: float) -> void:
	pass


## Does it hurt a player centered here?
func hits(_player_center: Vector2) -> bool:
	return false


## Does a carrot here destroy it? (If so, BossBattle calls burst().)
func broken_by(_carrot_at: Vector2) -> bool:
	return false


## It touched a player or was broken. Returns true when it can be removed at once.
func burst() -> bool:
	return true


## Finished, apart from running off the arena.
func is_spent() -> bool:
	return false


func _overlaps(size: Vector2, player_center: Vector2) -> bool:
	return Rect2(position - size / 2.0, size).intersects(
			Rect2(player_center - PlayerController.HITBOX / 2.0, PlayerController.HITBOX))
