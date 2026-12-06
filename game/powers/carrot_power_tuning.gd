class_name CarrotPowerTuning
extends Resource
## Every number that shapes carrot power. Lives in game/tuning/carrot_power.tres.

@export_group("Power")
## Seconds the power lasts after eating a carrot.
@export_range(1.0, 20.0, 0.5) var duration: float = 6.0
## Jump height while powered, as a multiple of the character's normal jump.
@export_range(1.0, 3.0, 0.05) var jump_height_multiplier: float = 1.8
## Holding jump while falling floats down no faster than this (px/s). 0 turns floating off.
@export_range(0.0, 300.0, 5.0) var float_fall_speed: float = 60.0

@export_group("Carrot")
## Seconds until an eaten carrot grows back.
@export_range(1.0, 30.0, 0.5) var regrow_time: float = 8.0


func save_explicit(path: String = resource_path) -> Error:
	return TuningIO.save_explicit(self, path)
