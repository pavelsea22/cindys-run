class_name CharacterDef
extends RefCounted
## Who a player is: name, look (sprite sheet, or placeholder shapes), and movement tuning.

enum Ears { LONG, ROUND }

## Stable id used in saved files ("cindy", "baby_bear").
var id: String
var display_name: String
var body_color: Color
var ear_color: Color
var ears: Ears
var tuning: MovementTuning
## 8-frame sheet made by tools/make_sprites.py; null draws the placeholder shapes.
var sprite_sheet: Texture2D
## Collapse-and-angel sheet (see Ascension) for losing the dragon fight; null = a tombstone.
var angel_sheet: Texture2D


static func cindy() -> CharacterDef:
	var d := CharacterDef.new()
	d.id = "cindy"
	d.display_name = "Cindy"
	d.body_color = Color(0.96, 0.93, 0.95)
	d.ear_color = Color(1.0, 0.72, 0.82)
	d.ears = Ears.LONG
	d.tuning = load("res://game/tuning/cindy.tres") as MovementTuning
	d.sprite_sheet = load("res://assets/characters/cindy.png") as Texture2D
	d.angel_sheet = load("res://assets/characters/cindy_angel.png") as Texture2D
	return d


static func baby_bear() -> CharacterDef:
	var d := CharacterDef.new()
	d.id = "baby_bear"
	d.display_name = "Baby Bear"
	d.body_color = Color(0.62, 0.42, 0.26)
	d.ear_color = Color(0.45, 0.29, 0.17)
	d.ears = Ears.ROUND
	d.tuning = load("res://game/tuning/baby_bear.tres") as MovementTuning
	d.sprite_sheet = load("res://assets/characters/baby_bear.png") as Texture2D
	d.angel_sheet = load("res://assets/characters/baby_bear_angel.png") as Texture2D
	return d


static func by_id(character_id: String) -> CharacterDef:
	match character_id:
		"cindy":
			return cindy()
		"baby_bear":
			return baby_bear()
	push_error("Unknown character id: %s" % character_id)
	return cindy()
