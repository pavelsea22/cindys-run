extends Level
## Feel-test room: placeholder blocks on a one-block grid, for tuning and recording replays.
## Same controls as every level (see Level); the tuning panel starts open here.

const MAP: Array[String] = [
	"#                                                                              #",
	"#                                                                              #",
	"#                                                                              #",
	"#                                                                              #",
	"#                                                                              #",
	"#                                                                              #",
	"#                                                                              #",
	"#                                                                              #",
	"#                                                                              #",
	"#                                                          === #####           #",
	"#                                                                              #",
	"#                                                      ===                     #",
	"#                                                                     #######  #",
	"#                 ###                              ===                         #",
	"#  1 2         #########                                                       #",
	"############################  ####   ####    ###################################",
	"############################  ####   ####    ###################################",
]


func _ready() -> void:
	level_name = "Test room"
	debug_readout = true
	super()
	_panel.visible = not (_touch and _touch.shown)  # on a phone the panel would cover the game


func _build() -> void:
	var built := AsciiLevel.build(PackedStringArray(MAP))
	var backdrop := GridBackdrop.new()
	backdrop.area = built.size
	add_child(backdrop)
	add_child(built.root)
	bounds = Rect2(Vector2.ZERO, built.size)
	spawns = built.spawns
