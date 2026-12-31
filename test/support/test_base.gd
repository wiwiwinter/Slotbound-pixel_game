extends SceneTree
class_name DevilsGambleTestBase

var failures: Array[String] = []
var evidence: Array[String] = []
var suite_name: String = "TEST"


func _init() -> void:
	call_deferred("_execute_suite")


func _execute_suite() -> void:
	await run_tests()
	_finish_suite()


func run_tests() -> void:
	pass


func assert_true(cond: bool, msg: String) -> void:
	if not cond:
		failures.append(msg)
		push_error("%s ASSERT FAILED: %s" % [suite_name, msg])


func assert_eq(actual: Variant, expected: Variant, msg: String) -> void:
	if actual != expected:
		var detail := "%s (expected=%s, actual=%s)" % [msg, str(expected), str(actual)]
		failures.append(detail)
		push_error("%s ASSERT FAILED: %s" % [suite_name, detail])


func record_evidence(line: String) -> void:
	evidence.append(line)


func _finish_suite() -> void:
	print("=== %s EVIDENCE ===" % suite_name)
	for line in evidence:
		print("PASS: " + line)
	if failures.is_empty():
		print("=== ALL %s PASSED (0 failures) ===" % suite_name)
		call_deferred("quit", 0)
	else:
		print("=== %s FAILURES: %d ===" % [suite_name, failures.size()])
		for f in failures:
			print("FAIL: " + f)
		call_deferred("quit", 1)
