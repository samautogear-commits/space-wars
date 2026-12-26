# Galactic Overrun: keeps the internet list of open lobbies running on this PC, through a Cloudflare tunnel.
# The tunnel hides this PC's own internet address; no router or firewall setting is changed.
# The window shows how it is going. Closing the window stops the server and the tunnel.
param([string]$Game="$PSScriptRoot\..\dist\server\GalacticOverrun.exe",[string]$Tunnel="$PSScriptRoot\..\..\work\server-run\cloudflared.exe",[string]$Repo='samautogear-commits/space-wars')
$env:Path+=";$env:ProgramFiles\GitHub CLI;$env:LOCALAPPDATA\Programs\GitHub CLI"
$Host.UI.RawUI.WindowTitle='Galactic Overrun Server'
$ErrorActionPreference='Continue'
$run="$PSScriptRoot\..\dist\server"; $log="$run\host.log"; $out="$run\tunnel.log"
function Write-Line($t){ Write-Host "  $(Get-Date -Format 'HH:mm')  $t"; "$(Get-Date -Format 'yyyy-MM-dd HH:mm:ss')  $t" | Add-Content $log -Encoding utf8 }
# Only one copy at a time.
$first=$false; $lock=New-Object Threading.Mutex($true,'Local\GalacticOverrunHost',[ref]$first); if(-not $first){ Write-Host "`n  The server is already running in another window."; Start-Sleep 6; return }
function Publish-Address($url){
  # Posts where the server is on its own small branch, under the public no-reply name.
  $env:GH_PROMPT_DISABLED='1'
  gh api "repos/$Repo/git/ref/heads/server" --silent 2>$null
  if($LASTEXITCODE){
    $sha=gh api "repos/$Repo/git/ref/heads/main" -q .object.sha
    gh api "repos/$Repo/git/refs" -f ref=refs/heads/server -f sha=$sha --silent
  }
  $id=gh api "users/$($Repo.Split('/')[0])" -q .id; $who=$Repo.Split('/')[0]; $mail="$id+$who@users.noreply.github.com"
  $body=[Convert]::ToBase64String([Text.Encoding]::UTF8.GetBytes((@{url=$url;since=(Get-Date).ToUniversalTime().ToString('s')+'Z'} | ConvertTo-Json -Compress)))
  $a=@('-X','PUT',"repos/$Repo/contents/address.json",'-f','branch=server','-f','message=Server address','-f',"content=$body",'-f',"committer[name]=$who",'-f',"committer[email]=$mail",'-f',"author[name]=$who",'-f',"author[email]=$mail",'--silent')
  $old=gh api "repos/$Repo/contents/address.json?ref=server" -q .sha 2>$null
  if(-not $LASTEXITCODE -and $old){ $a+=@('-f',"sha=$old") }
  gh api @a
  return ($LASTEXITCODE -eq 0)
}
# Both programs belong to this window: Windows ends them when it closes, however it closes.
Add-Type -TypeDefinition @'
using System;using System.Runtime.InteropServices;
public static class Leash{
[DllImport("kernel32.dll",CharSet=CharSet.Unicode)]static extern IntPtr CreateJobObject(IntPtr a,string n);
[DllImport("kernel32.dll")]static extern bool SetInformationJobObject(IntPtr j,int c,IntPtr i,uint l);
[DllImport("kernel32.dll")]static extern bool AssignProcessToJobObject(IntPtr j,IntPtr p);
static IntPtr job=Make();
static IntPtr Make(){var j=CreateJobObject(IntPtr.Zero,null);int n=IntPtr.Size==8?144:112;var m=Marshal.AllocHGlobal(n);for(int i=0;i<n;i++)Marshal.WriteByte(m,i,0);Marshal.WriteInt32(m,16,0x2000);SetInformationJobObject(j,9,m,(uint)n);Marshal.FreeHGlobal(m);return j;}
public static bool Tie(IntPtr p){return AssignProcessToJobObject(job,p);}
}
'@
Write-Host "`n  GALACTIC OVERRUN SERVER`n  Keep this window open while you play. Closing it turns the server off.`n"
$world=$null; $pipe=$null; $said=''
try{
  while($true){
    if($null -eq $world -or $world.HasExited){
      $world=Start-Process $Game -ArgumentList '--headless','--','--server' -WindowStyle Hidden -PassThru; [void][Leash]::Tie($world.Handle); Write-Line 'List started'
      Start-Sleep 3
    }
    if($null -eq $pipe -or $pipe.HasExited){
      Remove-Item $out -ErrorAction SilentlyContinue
      $pipe=Start-Process $Tunnel -ArgumentList 'tunnel','--no-autoupdate','--url','http://127.0.0.1:47630','--logfile',"`"$out`"" -WindowStyle Hidden -PassThru; [void][Leash]::Tie($pipe.Handle); Write-Line 'Opening the connection for players outside'
      $url=''; for($i=0;$i -lt 40 -and -not $url;$i++){ Start-Sleep 1; if(Test-Path $out){ $m=[regex]::Match((Get-Content $out -Raw),'https://([a-z0-9-]+\.trycloudflare\.com)'); if($m.Success){ $url="wss://$($m.Groups[1].Value)" } } }
      if(-not $url){ Write-Line 'No tunnel address yet, trying again'; Stop-Process -Id $pipe.Id -ErrorAction SilentlyContinue; $pipe=$null; Start-Sleep 20; continue }
      $said=''
    }
    if($url -ne $said){ if(Publish-Address $url){ $said=$url; Write-Line 'Online. Open lobbies are now seen by everybody' } else { Write-Line 'Could not post the address, trying again' } }
    Start-Sleep 15
  }
} finally { foreach($p in $pipe,$world){ if($p -and -not $p.HasExited){ Stop-Process -Id $p.Id } }; $lock.ReleaseMutex() }
