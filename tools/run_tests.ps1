# Runs all headless Godot test suites under test/test_*.gd and reports a summary.
param(
	[string]$GodotExe = "godot",
	[string]$Filter = "test_*.gd"
)

$ErrorActionPreference = "Continue"
$testFiles = Get-ChildItem -Path "test" -Filter $Filter | Sort-Object Name
$passed = 0
$failed = 0
$failedList = @()

Write-Host "=== DEVIL'S GAMBLE Test Runner ($($testFiles.Count) suites) ==="
foreach ($file in $testFiles) {
	$resPath = "res://test/$($file.Name)"
	Write-Host "== Running $resPath"
	& $GodotExe --headless --path . --script $resPath
	if ($LASTEXITCODE -eq 0) {
		$passed++
	} else {
		Write-Host "FAILED ($LASTEXITCODE): $($file.Name)" -ForegroundColor Red
		$failed++
		$failedList += $file.Name
	}
}

Write-Host ""
Write-Host "=== SUMMARY: $passed passed, $failed failed ==="
if ($failed -gt 0) {
	Write-Host ("Failed suites: " + ($failedList -join ", ")) -ForegroundColor Red
	exit 1
}
exit 0
