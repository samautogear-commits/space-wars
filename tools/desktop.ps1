# a fresh desktop icon for every version, the older ones of this game go away.  usage: desktop.ps1 1.1.0
param([Parameter(Mandatory)][string]$V,[switch]$IconOnly)
Add-Type -AssemblyName System.Drawing
$d=@("stage\GalacticOverrun","GalacticOverrun-$V") | ForEach-Object { "$PSScriptRoot\..\dist\$_" } | Where-Object { Test-Path $_ } | Select-Object -First 1; $d=(Resolve-Path $d).Path; $src=[Drawing.Image]::FromFile((Resolve-Path "$PSScriptRoot\..\game\icon.png").Path); $ico="$d\GalacticOverrun-$V.ico"
$hue=([version]$V).Major*70+([version]$V).Minor*47+([version]$V).Build*23   # another colour for every version
function Get-Hue([double]$h){ $h=($h%360)/60; $x=[int](255*(1-[math]::Abs($h%2-1))); switch([math]::Floor($h)){0{$c=255,$x,0}1{$c=$x,255,0}2{$c=0,255,$x}3{$c=0,$x,255}4{$c=$x,0,255}default{$c=255,0,$x}}; [Drawing.Color]::FromArgb(255,[int]($c[0]*.8+40),[int]($c[1]*.8+40),[int]($c[2]*.8+40)) }
$col=Get-Hue $hue; $png=@()
foreach($n in 256,128,64,48,32,16){
  $b=New-Object Drawing.Bitmap $n,$n; $g=[Drawing.Graphics]::FromImage($b); $g.SmoothingMode='AntiAlias'; $g.InterpolationMode='HighQualityBicubic'; $g.TextRenderingHint='AntiAliasGridFit'
  $g.DrawImage($src,0,0,$n,$n); $w=[single]($n*.05); $g.DrawRectangle((New-Object Drawing.Pen $col,$w),$w/2,$w/2,$n-$w,$n-$w)
  if($n -ge 32){ $h=$n*.30; $g.FillRectangle((New-Object Drawing.SolidBrush $col),0,$n-$h,$n,$h); $f=New-Object Drawing.Font 'Segoe UI',([single]($h*.78)),([Drawing.FontStyle]::Bold),([Drawing.GraphicsUnit]::Pixel); $s=New-Object Drawing.StringFormat; $s.Alignment='Center'; $s.LineAlignment='Center'; $g.DrawString($V,$f,[Drawing.Brushes]::Black,(New-Object Drawing.RectangleF 0,($n-$h),$n,$h),$s) }
  $m=New-Object IO.MemoryStream; $b.Save($m,[Drawing.Imaging.ImageFormat]::Png); $png+=,$m.ToArray(); if($n -eq 256){ $b.Save("$PSScriptRoot\..\shots\icon_new.png") } }
$o=New-Object IO.MemoryStream; $w=New-Object IO.BinaryWriter $o; $w.Write([uint16]0); $w.Write([uint16]1); $w.Write([uint16]6); $at=6+16*6; $i=0
foreach($n in 256,128,64,48,32,16){ $w.Write([byte]($n%256)); $w.Write([byte]($n%256)); $w.Write([uint16]0); $w.Write([uint16]1); $w.Write([uint16]32); $w.Write([uint32]$png[$i].Length); $w.Write([uint32]$at); $at+=$png[$i].Length; $i++ }
foreach($p in $png){ $w.Write([byte[]]$p) }; [IO.File]::WriteAllBytes($ico,$o.ToArray()); if($IconOnly){ return }
$desk=[Environment]::GetFolderPath('Desktop'); $l=Join-Path $desk "Galactic Overrun $V.lnk"; $sh=New-Object -ComObject WScript.Shell
$s=$sh.CreateShortcut($l); $s.TargetPath="$d\GalacticOverrun.exe"; $s.WorkingDirectory=$d; $s.IconLocation="$ico,0"; $s.Description="Galactic Overrun $V"; $s.Save()
if(Test-Path $l){ Get-ChildItem $desk -Filter 'Galactic Overrun*.lnk' | Where-Object { $_.FullName -ne $l -and $sh.CreateShortcut($_.FullName).TargetPath -like "$(Split-Path $d)\*" } | ForEach-Object { Remove-Item $_.FullName; "deleted old icon: $($_.Name)" } }
& "$env:SystemRoot\System32\ie4uinit.exe" -show; "on the desktop: $(Get-ChildItem $desk -Filter 'Galactic Overrun*.lnk' | ForEach-Object Name) -> $($s.TargetPath)"
