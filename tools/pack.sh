# build the finished game, put guide and source beside it, zip it.  usage: pack.sh 1.0.0
cd "$(dirname "$0")/../game"; V=$1; D=../dist/stage/GalacticOverrun; H=../dist/GalacticOverrun-$V; Z=../dist/GalacticOverrun-$V.zip; G=${GODOT:-$HOME/Documents/Codex/2026-12-20/okay-2/work/Godot_console.exe}
{ [ -e "$Z" ] || [ -e "$H" ]; } && { echo "$Z exists, not overwritten"; exit 1; }
rm -rf ../dist/stage; mkdir -p $D/source/game $D/source/tools
"$G" --headless --path . --export-release "Windows Desktop" $D/GalacticOverrun.exe > ../shots/export.log 2>&1; echo "build errors: $(grep -c 'ERROR:' ../shots/export.log)"
powershell.exe -NoProfile -ExecutionPolicy Bypass -File ../tools/desktop.ps1 $V -IconOnly
cp ../GUIDE.txt ../CREDITS.txt $D/; cp ../README.md $D/source/
tar cf - --exclude=.godot --exclude='*.log' . | tar xf - -C $D/source/game; cp ../tools/* $D/source/tools/
echo "private details: $(grep -rlisE "users.${USERNAME}|@gmail" $D/source ../tools ../game --exclude-dir=.godot --exclude=pack.sh | tr '\n' ' ')"
(cd ../dist/stage && powershell.exe -NoProfile -Command "Add-Type -A System.IO.Compression.FileSystem; [IO.Compression.ZipFile]::CreateFromDirectory((Resolve-Path 'GalacticOverrun').Path,(Join-Path (Get-Location) '../GalacticOverrun-$V.zip'),'Fastest',\$true)")
mv $D "$H" && rmdir ../dist/stage; ls -la "$Z" "$H" | cut -c20-
