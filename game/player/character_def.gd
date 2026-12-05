class_name CharacterDef
extends RefCounted
## Who a player is: name, placeholder look, and movement tuning.

enum Ears { LONG, ROUND }

var display_name: String
var body_color: Color
var ear_color: Color
var ears: Ears
var tuning: MovementTuning


static func cindy() -> CharacterDef:
	var d := CharacterDef.new()
	d.display_name = "Cindy"
	d.body_color = Color(0.96, 0.93, 0.95)
	d.ear_color = Color(1.0, 0.72, 0.82)
	d.ears = Ears.LONG
	d.tuning = load("res://game/tuning/cindy.tres") as MovementTuning
	return d


static func baby_bear() -> CharacterDef:
	var d := CharacterDef.new()
	d.display_name = "Baby Bear"
	d.body_color = Color(0.62, 0.42, 0.26)
	d.ear_color = Color(0.45, 0.29, 0.17)
	d.ears = Ears.ROUND
	d.tuning = load("res://game/tuning/baby_bear.tres") as MovementTuning
	return d
