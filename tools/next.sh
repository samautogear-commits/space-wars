# build the finished game into its own folder dist/next, for tests while the real one is open
cd "$(dirname "$0")/../game"; mkdir -p ../dist/next; G=${GODOT:-$HOME/Documents/Codex/2026-12-20/okay-2/work/Godot_console.exe}
"$G" --headless --path . --export-release "Windows Desktop" ../dist/next/GalacticOverrun.exe > ../shots/export.log 2>&1; echo "build errors: $(grep -c 'ERROR:' ../shots/export.log)"
