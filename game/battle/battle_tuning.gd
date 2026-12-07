class_name BattleTuning
extends Resource
## Every number that shapes the dragon fight, in game/tuning/dragon_battle.tres.
## Distances are in pixels (one block = 32 px), times in seconds.

@export_group("Life")
## Fireball hits a player can take before dying.
@export_range(1, 20) var player_health: int = 5
## Carrot hits it takes to beat the dragon.
@export_range(1, 100) var dragon_health: int = 20
## On: the dragon stays hurt after a player dies. Off: he heals when nobody is left fighting.
@export var dragon_keeps_damage: bool = true
## After a hit, a player can't be hit again for this long (they blink).
@export_range(0.0, 5.0, 0.1) var safe_time: float = 1.5

@export_group("Carrots")
## Time between throws while the throw button is held.
@export_range(0.1, 3.0, 0.05) var throw_cooldown: float = 0.6

@export_group("Fire")
## Time from one fireball to the next.
@export_range(1.0, 10.0, 0.1) var fire_interval: float = 2.6
## The warning: how long he opens his mouth before the fireball comes out.
@export_range(0.2, 3.0, 0.1) var fire_windup: float = 0.8
@export_range(50.0, 500.0, 5.0) var fireball_speed: float = 170.0
