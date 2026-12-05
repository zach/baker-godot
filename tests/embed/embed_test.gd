## The game's C++ and the `Baker` autoload share one Baker (tests/embed.sh).
extends Node

var failures := 0


func check(ok: bool, what: String) -> void:
	print(("ok   " if ok else "FAIL ") + what)
	if not ok:
		failures += 1


func _ready() -> void:
	var probe: Node = ClassDB.instantiate("GameProbe")
	add_child(probe)
	check(Baker is BakerRuntime, "the addon's autoload runs on the game's extension")
	check(probe.has_config(), "the game's C++ has the autoload's Config")
	var height: float = Baker.get_value("player.jump.height", 0.0)
	check(height > 0.0 and probe.read("player.jump.height", -1.0) == height,
			"and reads the value the autoload reads: %s" % height)
	check(probe.read("player.jump.no_such_value", -1.0) == -1.0, "a path the data lacks is its fallback")

	# A layer pushed through the autoload is what the game's C++ reads next.
	var before: int = probe.epoch()
	Baker.push_layer_text("embed", "(player (jump (height 123)))")
	check(probe.read("player.jump.height", -1.0) == 123.0, "a layer the autoload pushes is read by the game's C++")
	check(probe.epoch() > before, "and its Config's epoch advanced")
	Baker.remove_layer("embed")
	check(probe.read("player.jump.height", -1.0) == height, "removed, the value is back")

	print("%d failure(s)" % failures)
	get_tree().quit(failures)
