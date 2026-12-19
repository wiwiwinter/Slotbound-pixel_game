# Single-source version bumper for SLOTBOUND (P2-2).
# Updates project.godot config/version and both presets in export_presets.cfg.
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

Write-Host "Updated SLOTBOUND version to $VersionName (code $VersionCode) in project.godot and export_presets.cfg."
