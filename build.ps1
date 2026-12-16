$ErrorActionPreference='Stop'
Set-Location $PSScriptRoot
$engine=Join-Path $PSScriptRoot '.tools/Godot_v4.5.1-stable_win64_console.exe'
New-Item -ItemType Directory -Force dist/Windows,dist/Linux | Out-Null
Set-Content dist/.gdignore ''
& $engine --headless --log-file .tools/import.log --editor --import
if ($LASTEXITCODE) {throw 'Import failed'}
foreach ($os in 'Windows','Linux') {
    $platform=if($os -eq 'Windows'){'Windows Desktop'}else{'Linux'}
    & $engine --headless --log-file ".tools/export-$os.log" --export-release $platform
    if ($LASTEXITCODE) {throw "Export $os failed"}
    Copy-Item GODOT*.txt "dist/$os/"
    if (Test-Path README.md) {Copy-Item README.md "dist/$os/"}
}
