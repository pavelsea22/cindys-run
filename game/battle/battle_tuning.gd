class_name BattleTuning
extends Resource
## Every number that shapes a boss fight: game/tuning/dragon_battle.tres, snowman_battle.tres
## and gorilla_battle.tres.
## Distances are in pixels (one block = 32 px), times in seconds.

@export_group("Life")
## Hits a player can take before dying.
@export_range(1, 20) var player_health: int = 5
## Carrot hits it takes to beat the boss.
@export_range(1, 100) var boss_health: int = 20
## On: the boss stays hurt after a player dies. Off: he heals when nobody is left fighting.
@export var boss_keeps_damage: bool = true
## After a hit, a player can't be hit again for this long (they blink).
@export_range(0.0, 5.0, 0.1) var safe_time: float = 1.5

@export_group("Carrots")
## Time between throws while the throw button is held.
@export_range(0.1, 3.0, 0.05) var throw_cooldown: float = 0.6

@export_group("Shots")
## Time from one shot to the next.
@export_range(1.0, 10.0, 0.1) var attack_interval: float = 2.6
## The warning: how long the boss winds up before the shot comes out.
@export_range(0.2, 3.0, 0.1) var attack_windup: float = 0.8
@export_range(50.0, 500.0, 5.0) var shot_speed: float = 170.0

## Snowman and gorilla: how long a lob is in the air.
@export_range(0.5, 3.0, 0.1) var lob_seconds: float = 1.1

@export_group("Flying")
## The dragon only. Chance that a jump in the arena makes him take off. 0 = he never flies.
@export_range(0.0, 1.0, 0.05) var fly_chance: float = 0.5
## How long he stays up, and the least time on the ground before he can take off again.
@export_range(0.5, 10.0, 0.1) var fly_seconds: float = 3.5
@export_range(0.0, 10.0, 0.1) var fly_rest: float = 2.5
## He follows the jumper's height, between these.
@export_range(0.0, 200.0, 5.0) var fly_min_height: float = 40.0
@export_range(0.0, 250.0, 5.0) var fly_max_height: float = 110.0
## How fast he climbs and sinks.
@export_range(20.0, 500.0, 5.0) var fly_speed: float = 140.0
