# One-off probe: instantiate the player test scene, wait, dump tree.
extends SceneTree


func _initialize() -> void:
	var ps: PackedScene = load("res://tests/test_player_movement.tscn")
	var inst := ps.instantiate()
	root.add_child.call_deferred(inst)


func _process(_delta: float) -> bool:
	# first frame after deferred add
	if root.has_node("TestPlayerMovement"):
		var player := root.get_node("TestPlayerMovement/EdmundVale")
		print("player script: ", player.get_script())
		print("children of EdmundVale:")
		for c in player.get_children():
			print("  - ", c.name, " (", c.get_class(), ")")
		var ap := player.get_node_or_null("AnimationPlayer")
		print("AP via get_node_or_null: ", ap)
		quit(0)
	return false
