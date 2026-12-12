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
