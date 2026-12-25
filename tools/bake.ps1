param([string]$What='Snd')
$here=Split-Path -Parent $MyInvocation.MyCommand.Path; $out=(Resolve-Path "$here\..\game\sound").Path
$cp=New-Object System.CodeDom.Compiler.CompilerParameters; $cp.CompilerOptions='/optimize+'; $cp.GenerateInMemory=$true
[void]$cp.ReferencedAssemblies.AddRange(@('System.dll','System.Core.dll'))
Add-Type -TypeDefinition (Get-Content "$here\$What.cs" -Raw) -CompilerParameters $cp
if($What -eq 'Mus'){ [Mus]::Run($out) } else { [Snd]::Run($out) }
