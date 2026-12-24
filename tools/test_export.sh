#!/bin/sh
# Exporta um executável temporário cuja cena inicial são os testes e roda as suítes em paralelo.
# Uso: sh tools/test_export.sh <godot_console.exe> <pasta temporária vazia (caminho com letra de unidade)>
set -e
cd "$(dirname "$0")/.."
G="$1"; T="$2"; mkdir -p "$T"
cp export_presets.cfg "$T/presets.bak"; cp project.godot "$T/project.bak"
trap 'cp "$T/presets.bak" export_presets.cfg; cp "$T/project.bak" project.godot' EXIT
sed -i 's|art_src/\*, capturas/\*, tests/\*, tools/\*, docs/\*|art_src/*, tools/*, docs/*|' export_presets.cfg
sed -i 's|run/main_scene="res://scenes/main.tscn"|run/main_scene="res://tests/test_runner.tscn"|' project.godot
"$G" --headless --path . --export-release "${PRESET:-Windows}" "$T/t.exe" >/dev/null 2>&1
for s in data village night boss defeat save explore ui stress hero life sound bugs herois vivo demo auditoria demo_noite montaria hud v08; do
	("$T/t.exe" --headless --log-file "$T/log_$s.txt" -- $s >/dev/null 2>&1 || true) &
done
wait
grep -hE "FALHOU|RESULTADO|SCRIPT ERROR" "$T"/log_*.txt
