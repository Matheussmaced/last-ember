# Importa o projeto, regenera ícones, interface, chão e dados, e roda os testes.
# Uso: .\tools\smoke.ps1 -Godot C:\caminho\Godot_console.exe
param([Parameter(Mandatory=$true)][string]$Godot)
$proj = Split-Path $PSScriptRoot
& $Godot --headless --path $proj --import | Out-Null
foreach ($g in 'generate_art', 'generate_ui', 'generate_ground', 'generate_data') {
	& $Godot --headless --path $proj --script "res://tools/$g.gd"
}
& $Godot --headless --path $proj --import | Out-Null
& $Godot --headless --path $proj res://tests/test_runner.tscn
exit $LASTEXITCODE
