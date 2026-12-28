# Single-source version bumper for Devil's Gamble.
# Updates project.godot, export_presets.cfg, README.md, RELEASE_CHECKLIST.md, and main_menu.gd fallback.
param(
	[Parameter(Mandatory=$true)][string]$VersionName,
	[Parameter(Mandatory=$true)][int]$VersionCode
)

$proj = Get-Content "project.godot" -Raw
$proj = [regex]::Replace($proj, 'config/version="[^"]+"', ('config/version="' + $VersionName + '"'))
Set-Content "project.godot" -Value $proj -NoNewline

$exp = Get-Content "export_presets.cfg" -Raw
$exp = [regex]::Replace($exp, 'version/code=\d+', ('version/code=' + $VersionCode))
$exp = [regex]::Replace($exp, 'version/name="[^"]+"', ('version/name="' + $VersionName + '"'))
Set-Content "export_presets.cfg" -Value $exp -NoNewline

if (Test-Path "README.md") {
	$rm = Get-Content "README.md" -Raw
	$rm = [regex]::Replace($rm, 'Version: `[^`]+`', ('Version: `' + $VersionName + '`'))
	Set-Content "README.md" -Value $rm -NoNewline
}

if (Test-Path "RELEASE_CHECKLIST.md") {
	$rc = Get-Content "RELEASE_CHECKLIST.md" -Raw
	$rc = [regex]::Replace($rc, "# Devil's Gamble Android Release Checklist \(`v[^`]+`, Version Code `\d+`\)", ("# Devil's Gamble Android Release Checklist (`v" + $VersionName + '`, Version Code `' + $VersionCode + '`)'))
	$rc = [regex]::Replace($rc, '- \*\*Version:\*\* `[^`]+` \(`version/code = \d+`\)', ('- **Version:** `' + $VersionName + '` (`version/code = ' + $VersionCode + '`)'))
	$rc = [regex]::Replace($rc, '-VersionName "[^"]+" -VersionCode \d+', ('-VersionName "' + $VersionName + '" -VersionCode ' + $VersionCode))
	Set-Content "RELEASE_CHECKLIST.md" -Value $rc -NoNewline
}

if (Test-Path "scripts/ui/main_menu.gd") {
	$mm = Get-Content "scripts/ui/main_menu.gd" -Raw
	$mm = [regex]::Replace($mm, 'get_setting\("application/config/version", "[^"]+"\)', ('get_setting("application/config/version", "' + $VersionName + '")'))
	Set-Content "scripts/ui/main_menu.gd" -Value $mm -NoNewline
}

Write-Host "Updated Devil's Gamble version to $VersionName (code $VersionCode) across project.godot, export_presets.cfg, README.md, RELEASE_CHECKLIST.md, and main_menu.gd."
