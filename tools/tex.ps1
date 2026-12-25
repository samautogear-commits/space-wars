# paints the surfaces (tools/Tex.cs) into shots/paint; then run tools/texpack.gd.  usage: tex2.ps1 [-Only 3,16]
param([string]$Only='')
$here=Split-Path -Parent $MyInvocation.MyCommand.Path; $out="$here\..\shots\paint"; New-Item -ItemType Directory -Force $out | Out-Null
$cp=New-Object System.CodeDom.Compiler.CompilerParameters; $cp.CompilerOptions='/optimize+'; $cp.GenerateInMemory=$true
[void]$cp.ReferencedAssemblies.AddRange(@('System.dll','System.Core.dll','System.Drawing.dll'))
Add-Type -TypeDefinition (Get-Content "$here\Tex.cs" -Raw) -CompilerParameters $cp
[SciTex]::Go((Resolve-Path $out).Path,$Only)
