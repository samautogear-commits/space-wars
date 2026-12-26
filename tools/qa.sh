# several test scenes side by side, far off the screen, each with its own profile.  usage: qa.sh scene [scene ...]   env T seconds, R size, P how many at once, EXE=1 the finished game
cd "$(dirname "$0")/../game"; ROOT="$(cd .. && pwd -W)"; G=$HOME/Documents/Codex/2026-12-20/okay-2/work/Godot_console.exe; T=${T:-60}; export SHOTS="$ROOT/shots"
one(){ s=$1; mkdir -p "$ROOT/shots/prof_$s"; L=../shots/$s.log; if [ -n "$EXE" ]; then set -- "../dist/${DIR:-GalacticOverrun}/GalacticOverrun.exe" --audio-driver Dummy; else set -- "$G" --path . --audio-driver Dummy; fi
 APPDATA="$ROOT/shots/prof_$s" "$@" --audio-driver Dummy --windowed --position 6000,200 --resolution ${R:-1280x720} -- --qa=$s > $L 2>&1 & p=$!
 for ((i=0;i<T*2;i++)); do kill -0 $p 2>/dev/null || break; grep -q "SCRIPT ERROR: Parse Error\|Failed to load script\|SHADER ERROR" $L && { sleep 1; kill $p; break; }; sleep 0.5; done; kill $p 2>/dev/null && echo "$s STOPPED"
 echo "== $s"; grep -A2 "SCRIPT ERROR\|FAIL\|INFO\|QA DONE\|SHADER\|hader error\|Parse\|Compile" $L | grep -v "^--\|GDScript backtrace\|PASS\|SHOT" | cut -c1-230 | awk '!s[$0]++' | head -${N:-30}; echo "passes $(grep -c PASS $L)"; }
for s in "$@"; do one $s & while [ $(jobs -r | wc -l) -ge ${P:-2} ]; do sleep 0.3; done; done; wait
