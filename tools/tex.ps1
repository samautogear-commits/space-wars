# paints all surfaces, 1024 x 1024: natural ones (TexN.cs, first made for Drakvarn) and the sci-fi ones (Tex.cs) into shots/paint; then run texpack.gd
param([string]$Nat='0,1,2,3,4,5,6,7,8,11,12,15,27,62,46,56,54,55,32,36,30,37,51,38',[string]$Sci='0,1,2,3,4,5,6,7,8,9,10,11,12,13')
$here=Split-Path -Parent $MyInvocation.MyCommand.Path; $out="$here\..\shots\paint"; New-Item -ItemType Directory -Force $out | Out-Null; $out=(Resolve-Path $out).Path
(Get-Process -Id $PID).PriorityClass='BelowNormal'; $t=Get-Date
foreach($f in 'TexN','Tex'){ $cp=New-Object System.CodeDom.Compiler.CompilerParameters; $cp.CompilerOptions='/optimize+'; $cp.GenerateInMemory=$true
[void]$cp.ReferencedAssemblies.AddRange(@('System.dll','System.Core.dll','System.Drawing.dll')); Add-Type -TypeDefinition (Get-Content "$here\$f.cs" -Raw) -CompilerParameters $cp }
if($Nat){[Tex2]::Go($out,$Nat)}; if($Sci){[SciTex]::Go($out,$Sci)}; "seconds: $([int]((Get-Date)-$t).TotalSeconds)"
