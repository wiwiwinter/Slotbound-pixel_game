class_name HapticsHelper
extends RefCounted

static var enabled: bool = true


static func _vibrate(duration_ms: int) -> void:
	if not enabled or DisplayServer.get_name() == "headless":
		return
	if OS.has_feature("mobile"):
		Input.vibrate_handheld(duration_ms)


static func tap() -> void:
	_vibrate(12)


static func hit() -> void:
	_vibrate(28)


static func heavy() -> void:
	_vibrate(55)


static func win(tree: SceneTree = null) -> void:
	_vibrate(24)
	if tree == null or not enabled or DisplayServer.get_name() == "headless" or not OS.has_feature("mobile"):
		return
	tree.create_timer(0.08).timeout.connect(func() -> void:
		_vibrate(32)
	)


static func jackpot(tree: SceneTree = null) -> void:
	_vibrate(30)
	if tree == null or not enabled or DisplayServer.get_name() == "headless" or not OS.has_feature("mobile"):
		return
	tree.create_timer(0.09).timeout.connect(func() -> void:
		_vibrate(40)
	)
	tree.create_timer(0.20).timeout.connect(func() -> void:
		_vibrate(65)
	)
