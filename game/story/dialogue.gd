class_name Dialogue
extends RefCounted
## A conversation script and where we are in it. Pure: no scene tree, so it is unit tested.
##
## Scripts are JSON (game/story/*.json), easy to edit by hand:
##   "start": id of the first line
##   "lines": id -> either {"piggy": "text", "next": id}         (Piggy speaks; jump goes on)
##                  or     {"choices": [{"say": "text", "next": id, "once": true}, ...]}
##                                                                (the player picks an answer)
## A "next" of "@pass" ends the conversation and lets the players by. A choice marked "once"
## disappears after it is picked (an answered question), so picking the first choice every
## time always gets to the end: questions run out and "Let me pass" moves to the top.

const END_PREFIX := "@"
const PASS := "pass"

var lines: Dictionary = {}
var start_id := ""
## Id of the line showing now; "" when the conversation is over.
var current := ""
## How it ended ("pass"), or "" while it is going on.
var outcome := ""
var _asked: Dictionary = {}  # "line_id/choice index" -> true


static func load_file(path: String) -> Dialogue:
	var data: Variant = JSON.parse_string(FileAccess.get_file_as_string(path))
	if not (data is Dictionary):
		push_error("Dialogue: %s is not a JSON object" % path)
		data = {}
	return from_data(data)


static func from_data(data: Dictionary) -> Dialogue:
	var d := Dialogue.new()
	d.lines = data.get("lines", {})
	d.start_id = str(data.get("start", ""))
	return d


func start() -> void:
	outcome = ""
	current = start_id


func is_over() -> bool:
	return current == ""


func is_choice() -> bool:
	return not is_over() and (lines[current] as Dictionary).has("choices")


## Piggy's words on a spoken line ("" on a choice line).
func text() -> String:
	return "" if is_over() else str((lines[current] as Dictionary).get("piggy", ""))


## The answers the player can pick now, in order.
func options() -> PackedStringArray:
	var out := PackedStringArray()
	for i in _open_choices():
		out.append(str(_choices()[i].get("say", "")))
	return out


## Goes on from a spoken line.
func advance() -> void:
	if not is_over() and not is_choice():
		_go(str(lines[current].get("next", END_PREFIX + PASS)))


## Picks the index-th of options().
func choose(index: int) -> void:
	var open := _open_choices()
	if not is_choice() or index < 0 or index >= open.size():
		return
	var choice: Dictionary = _choices()[open[index]]
	if choice.get("once", false):
		_asked["%s/%d" % [current, open[index]]] = true
	_go(str(choice.get("next", END_PREFIX + PASS)))


func _choices() -> Array:
	return (lines[current] as Dictionary).get("choices", [])


func _open_choices() -> Array[int]:
	var out: Array[int] = []
	if not is_choice():
		return out
	var all := _choices()
	for i in all.size():
		if not _asked.has("%s/%d" % [current, i]):
			out.append(i)
	return out


func _go(next_id: String) -> void:
	if next_id.begins_with(END_PREFIX):
		outcome = next_id.substr(END_PREFIX.length())
		current = ""
	else:
		current = next_id


## Mistakes in a script (missing lines, dead ends), for tests. Empty when the script is fine.
static func problems(data: Dictionary) -> PackedStringArray:
	var out := PackedStringArray()
	var all: Dictionary = data.get("lines", {})
	if not all.has(str(data.get("start", ""))):
		out.append("start line '%s' doesn't exist" % data.get("start", ""))
	for id in all:
		var line: Dictionary = all[id]
		var nexts: Array = []
		if line.has("choices"):
			if (line.choices as Array).is_empty():
				out.append("%s: no choices" % id)
			for c in line.choices:
				if str(c.get("say", "")) == "":
					out.append("%s: a choice with no text" % id)
				nexts.append(c.get("next", ""))
		elif line.has("piggy"):
			nexts.append(line.get("next", ""))
		else:
			out.append("%s: needs \"piggy\" or \"choices\"" % id)
		for n in nexts:
			var s := str(n)
			if not s.begins_with(END_PREFIX) and not all.has(s):
				out.append("%s: goes to '%s', which doesn't exist" % [id, s])
	return out
