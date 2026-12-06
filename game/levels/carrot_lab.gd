extends Level
## Carrot power prototype room (twist candidate). Eat a carrot for a big jump and a slow
## float (hold jump while falling). Carrots grow back, so both players can get one.
## Obstacles: a 4-block wall, a 6-block gap, a 4-block-high plank, and a last wall with
## a single carrot for two players. The tuning panel starts open on "Carrot power".

const MAP: Array[String] = [
	"#                                                          #",
	"#                                                          #",
	"#                                                          #",
	"#                                                          #",
	"#                                                          #",
	"#                                                          #",
	"#                                                          #",
	"#                                                          #",
	"#                                                          #",
	"#                                                          #",
	"#                                       c                  #",
	"#              ##                     ====            ##   #",
	"#              ##                                     ##   #",
	"#              ##                                     ##   #",
	"#  1 2   c     ##     c                           c   ##   #",
	"###########################      ###########################",
	"###########################      ###########################",
]


func _ready() -> void:
	level_name = "Carrot lab"
	debug_readout = true
	super()
	_panel.visible = not (_touch and _touch.shown)  # on a phone the panel would cover the game
	_panel._picker.select(_panel._resources.size() - 1)
	_panel._on_character_picked(_panel._resources.size() - 1)


func _build() -> void:
	var built := AsciiLevel.build(PackedStringArray(MAP))
	var backdrop := GridBackdrop.new()
	backdrop.area = built.size
	add_child(backdrop)
	add_child(built.root)
	bounds = Rect2(Vector2.ZERO, built.size)
	spawns = built.spawns
