# the desktop icon "Space Wars"
$d=(Resolve-Path "$PSScriptRoot\..\dist\SpaceWars").Path; $l=Join-Path ([Environment]::GetFolderPath('Desktop')) 'Space Wars.lnk'
Copy-Item "$PSScriptRoot\..\game\icon.ico" "$d\SpaceWars.ico" -Force
$s=(New-Object -ComObject WScript.Shell).CreateShortcut($l); $s.TargetPath="$d\SpaceWars.exe"; $s.WorkingDirectory=$d; $s.IconLocation="$d\SpaceWars.ico"; $s.Description='Space Wars'; $s.Save()
& "$env:SystemRoot\System32\ie4uinit.exe" -show; "on the desktop: $(Test-Path $l) -> $($s.TargetPath)"
