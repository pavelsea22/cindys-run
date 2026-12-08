class_name MonkeyTuning
extends Resource
## The coconut-throwing monkeys, in game/tuning/monkey.tres. Pixels (one block = 32) and seconds.

## How far to the side a monkey will throw.
@export_range(64.0, 640.0, 8.0) var throw_range: float = 260.0
## Time between throws at someone in range.
@export_range(1.0, 10.0, 0.1) var interval: float = 2.8
## The warning: how long it lifts the coconut before letting go.
@export_range(0.3, 3.0, 0.1) var windup: float = 0.9
## How long a coconut is in the air.
@export_range(0.5, 3.0, 0.1) var flight_seconds: float = 1.1
