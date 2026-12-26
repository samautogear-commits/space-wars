# the icon of Galactic Overrun: a ringed world between a teal and a red bolt.  Writes icon.png and icon.ico into the game
Add-Type -AssemblyName System.Drawing
$game=(Resolve-Path "$PSScriptRoot\..\game").Path; $S=1024
$b=New-Object Drawing.Bitmap $S,$S; $g=[Drawing.Graphics]::FromImage($b); $g.SmoothingMode='AntiAlias'
function C($a,$r,$q,$d){[Drawing.Color]::FromArgb($a,$r,$q,$d)}
function Pts($l){,[Drawing.PointF[]]@(for($i=0;$i -lt $l.Count;$i+=2){New-Object Drawing.PointF $l[$i],$l[$i+1]})}
function Fade($x0,$y0,$x1,$y1,$c0,$c1){New-Object Drawing.Drawing2D.LinearGradientBrush (New-Object Drawing.PointF $x0,$y0),(New-Object Drawing.PointF $x1,$y1),$c0,$c1}
function Glow($x,$y,$r,$c){$p=New-Object Drawing.Drawing2D.GraphicsPath;$p.AddEllipse($x-$r,$y-$r,2*$r,2*$r);$q=New-Object Drawing.Drawing2D.PathGradientBrush $p;$q.CenterColor=$c;$q.SurroundColors=@((C 0 $c.R $c.G $c.B));$g.FillPath($q,$p)}
function Hex($r){$l=@();for($i=0;$i -lt 6;$i++){$a=[math]::PI/3*$i+[math]::PI/6;$l+=512+$r*[math]::Cos($a);$l+=512+$r*[math]::Sin($a)};Pts $l}
$g.FillPolygon((Fade 0 0 0 1024 (C 255 214 232 240) (C 255 70 96 116)),(Hex 505))
$g.FillPolygon((Fade 0 0 0 1024 (C 255 30 46 62) (C 255 120 150 168)),(Hex 474))
$in=Hex 452; $g.FillPolygon((Fade 0 60 0 964 (C 255 9 26 52) (C 255 3 5 14)),$in)
$cl=New-Object Drawing.Drawing2D.GraphicsPath; $cl.AddPolygon($in); $g.SetClip($cl)
Glow 300 330 460 (C 120 20 130 190); Glow 760 760 460 (C 130 190 30 30)
$r=New-Object Random 7; for($i=0;$i -lt 110;$i++){$z=2+$r.NextDouble()*5;$g.FillEllipse((New-Object Drawing.SolidBrush (C (90+$r.Next(160)) 225 240 255)),[single]($r.NextDouble()*1024),[single]($r.NextDouble()*1024),[single]$z,[single]$z)}
function Ring($front){ $st=$g.Save(); $g.TranslateTransform(512,512); $g.RotateTransform(-22)
  foreach($q in @(@(372,96,34,(C 235 246 214 150)),@(326,82,22,(C 220 214 160 96)),@(410,108,12,(C 200 255 236 190)))){ $pen=New-Object Drawing.Pen $q[3],$q[2]; if($front){$g.DrawArc($pen,-$q[0],-$q[1],2*$q[0],2*$q[1],0,180)}else{$g.DrawArc($pen,-$q[0],-$q[1],2*$q[0],2*$q[1],180,180)} }
  $g.Restore($st) }
Ring $false
Glow 512 512 300 (C 150 70 170 230)
$p=New-Object Drawing.Drawing2D.GraphicsPath; $p.AddEllipse(292,292,440,440); $q=New-Object Drawing.Drawing2D.PathGradientBrush $p; $q.CenterPoint=New-Object Drawing.PointF 410,390
$bl=New-Object Drawing.Drawing2D.ColorBlend 4; $bl.Colors=@((C 255 2 8 22),(C 255 12 52 96),(C 255 44 140 190),(C 255 206 244 255)); $bl.Positions=@(0,0.34,0.72,1); $q.InterpolationColors=$bl; $g.FillPath($q,$p)
Ring $true
function Bolt($x0,$y0,$x1,$y1,$c,$w){ $dx=$x1-$x0;$dy=$y1-$y0;$l=[math]::Sqrt($dx*$dx+$dy*$dy);$nx=-$dy/$l;$ny=$dx/$l
  foreach($k in @(@(3.4,40),@(2.3,80),@(1.5,190))){ $ww=$w*$k[0]; $g.FillPolygon((New-Object Drawing.SolidBrush (C $k[1] $c.R $c.G $c.B)),(Pts @($x0,$y0,($x0+$dx*.7+$nx*$ww),($y0+$dy*.7+$ny*$ww),($x1+$dx/$l*$ww),($y1+$dy/$l*$ww),($x0+$dx*.7-$nx*$ww),($y0+$dy*.7-$ny*$ww)))) }
  $g.FillPolygon([Drawing.Brushes]::White,(Pts @(($x0+$dx*.12),($y0+$dy*.12),($x0+$dx*.72+$nx*$w*.75),($y0+$dy*.72+$ny*$w*.75),$x1,$y1,($x0+$dx*.72-$nx*$w*.75),($y0+$dy*.72-$ny*$w*.75)))) }
Bolt 150 850 800 235 (C 255 40 220 255) 24
Bolt 874 850 224 235 (C 255 255 56 36) 24
$g.ResetClip(); $g.Dispose()
$out=New-Object IO.MemoryStream; $w=New-Object IO.BinaryWriter $out; $sz=256,128,64,48,32,24,16; $im=@()
foreach($z in $sz){ $n=New-Object Drawing.Bitmap $z,$z; $h=[Drawing.Graphics]::FromImage($n); $h.InterpolationMode='HighQualityBicubic'; $h.PixelOffsetMode='HighQuality'; $h.DrawImage($b,0,0,$z,$z); $h.Dispose(); $m=New-Object IO.MemoryStream; $n.Save($m,[Drawing.Imaging.ImageFormat]::Png); $im+=,$m.ToArray(); if($z -eq 256){$n.Save("$game\icon.png")}; $n.Dispose() }
$w.Write([int16]0);$w.Write([int16]1);$w.Write([int16]$sz.Count); $o=6+16*$sz.Count
for($i=0;$i -lt $sz.Count;$i++){ $w.Write([byte]($sz[$i]%256));$w.Write([byte]($sz[$i]%256));$w.Write([int16]0);$w.Write([int16]1);$w.Write([int16]32);$w.Write([int]$im[$i].Length);$w.Write([int]$o);$o+=$im[$i].Length }
foreach($x in $im){$w.Write($x)}; [IO.File]::WriteAllBytes("$game\icon.ico",$out.ToArray()); "icon done"
