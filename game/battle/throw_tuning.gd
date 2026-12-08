class_name ThrowTuning
extends Resource
## Throwing at snakes and monkeys, in game/tuning/throw.tres. Pixels (one block = 32) and seconds.
## (Boss fights have their own numbers, in each boss's BattleTuning.)

## An enemy this close to the side can be thrown at.
@export_range(64.0, 480.0, 8.0) var range_x: float = 240.0
## ... and no higher than this above the thrower (monkeys sit up high), or lower than range_down.
@export_range(32.0, 320.0, 8.0) var range_up: float = 208.0
@export_range(0.0, 320.0, 8.0) var range_down: float = 96.0
## Time between throws while the button is held.
@export_range(0.2, 3.0, 0.05) var cooldown: float = 0.6
## Longer flights make a higher arc.
@export_range(0.3, 1.2, 0.05) var min_flight: float = 0.5
@export_range(0.3, 1.5, 0.05) var max_flight: float = 0.8
