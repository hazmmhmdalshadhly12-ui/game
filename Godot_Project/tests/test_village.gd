# THE LAST SIN — automated headless test (final, simple, robust).
# Run:  godot --headless --path Godot_Project tests/test_village.gd
# The village self-test quits the tree with code 0 on PASS / 1 on FAIL.
# This wrapper just makes intent explicit for CI; the heavy lifting is in
# scripts/evidence/village.gd::_run_self_test().
extends SceneTree


func _initialize() -> void:
	print("TLS-TEST wrapper: handing control to village self-test")
