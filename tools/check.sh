# finds errors in all scripts without opening a window
cd "$(dirname "$0")/../game"; G=$HOME/Documents/Codex/2026-12-20/okay-2/work/Godot_console.exe
export APPDATA="$(cd .. && pwd -W)/shots/prof_check"
timeout 90 $G --headless --path . --import > ../shots/import.log 2>&1
timeout 50 $G --headless --path . --audio-driver Dummy -- --qa=none 2>&1 | grep -A1 "Parse Error\|Compile Error\|SHADER" | grep -v "^--\|depended scripts" | cut -c1-220 | awk '!s[$0]++' | head -${1:-40}
