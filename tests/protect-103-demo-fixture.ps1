param([string]$Source)
$ErrorActionPreference='Stop'
. "$Source/State.ps1"
. "$Source/Inventory.ps1"
. "$Source/Commercial.ps1"
Add-Type @'
using System.Linq;
using System.Threading;
using System.Threading.Tasks;
public static class ProtectNetwork {
  public static bool Fail;
  public class Scan { public Task<string[]> Work; }
  public static Scan Start(int i,string ip,string[] targets,CancellationToken t,int max) {
    if (Fail) throw new System.InvalidOperationException("fixture router failure");
    string[] entries={"192.168.1.1 00-00-00-00-00-01","192.168.1.2 00-00-00-00-00-02","192.168.1.3 00-00-00-00-00-03"};
    return new Scan {Work=Task.FromResult(entries.Where(s=>targets.Contains(s.Split(' ')[0])).ToArray())};
  }
}
'@
function Get-NetIPConfiguration {
  @{NetAdapter=@{Status='Up'}; IPv4Address=@{IPAddress='192.168.1.33'}; IPv4DefaultGateway=@{NextHop='192.168.1.1'}}
}
function Invoke-RestMethod([string]$Uri,[string]$Method,[switch]$UseBasicParsing,[int]$MaximumRedirection,[int]$TimeoutSec,$Headers,[string]$ContentType,[string]$Body) {
  $parsed = ConvertFrom-Json $Body
  if ($parsed.action -eq 'start') {
    $fixture.requests += $parsed.request_id
    if ($fixture.requests.Count -eq 1) { throw 'fixture response lost' }
    if ($fixture.mode -eq 'cancel') { $fixture.cancel.CancelAfter(500) }
    if ($fixture.mode -eq 'technical') { [ProtectNetwork]::Fail=$true }
    return @{result='started'; session_id=$parsed.request_id; duration_seconds=$(if ($fixture.mode -eq 'expire') { 1 } else { 600 })}
  }
  $fixture.finish=$parsed
  return @{result=$(if ($fixture.mode -eq 'expire') { 'demo_expired' } else { 'ended' })}
}
$app = New-Item -ItemType Directory -Path (Join-Path $env:RUNNER_TEMP 'MonitorIAProtectApp')
Copy-Item "$Source/*.ps1" $app.FullName
$api='https://monitoria.cam/api/protect/installation'
Set-Content (Join-Path $app.FullName 'commercial-api.txt') $api -Encoding ASCII
foreach ($mode in @('cancel','technical','expire')) {
  [ProtectNetwork]::Fail=$false
  $fixture=@{mode=$mode; requests=@(); finish=$null; cancel=[Threading.CancellationTokenSource]::new()}
  $env:LOCALAPPDATA=Join-Path $env:RUNNER_TEMP "test-demo-$mode"
  $data=New-Item -ItemType Directory -Force -Path (Join-Path $env:LOCALAPPDATA 'MonitorIAProtect')
  $net=@{index=7; ip='192.168.1.33'; gateway='192.168.1.1'; prefix=24; gatewayMac='00-00-00-00-00-01'}
  $one=New-ProtectDevice $net '00-00-00-00-00-02' '192.168.1.2' 'Fixture A'
  $two=New-ProtectDevice $net '00-00-00-00-00-03' '192.168.1.3' 'Fixture B'
  Add-ProtectDevices $data.FullName @($one,$two)
  Save-ProtectCommercialBinding @{installation_id=[guid]::NewGuid().ToString(); token=('mtp_'+('x'*43))} $api (Join-Path $data.FullName 'commercial-pairing.json')
  $progress=[hashtable]::Synchronized(@{demo=''})
  $stopped=$false
  try { & "$($app.FullName)/Protect.ps1" -Mode Demo -DeviceId $one.device -Progress $progress -Cancellation $fixture.cancel.Token }
  catch { $stopped=$true; $fixtureError=$_.Exception.GetBaseException().GetType().Name; $fixtureLine=$_.InvocationInfo.ScriptLineNumber; $fixtureFrame=[regex]::Match($_.ScriptStackTrace,'(?i)Protect\.ps1: line \d+').Value }
  $history=@(Get-Content (Join-Path $data.FullName 'demo-history.jsonl') | ForEach-Object { ConvertFrom-Json $_ })
  $expected=if ($mode -eq 'cancel') {'cancelled'} elseif ($mode -eq 'technical') {'technical_error'} else {'expired'}
  Write-Host "DEMO_CHECK mode=$mode stopped=$stopped error=$fixtureError line=$fixtureLine frame=$fixtureFrame requests=$($fixture.requests.Count) same=$($fixture.requests[0] -eq $fixture.requests[1]) finished=$([bool]$fixture.finish) complete=$($fixture.finish.completed) reason=$($history[-1].reason) visible=$($progress.demoStates.Count) devices=$(@(Read-ProtectDevices $data.FullName).Count)"
  if ($stopped -ne ($mode -ne 'expire') -or $fixture.requests.Count -ne 2 -or $fixture.requests[0] -ne $fixture.requests[1] -or $fixture.finish.completed -ne $false -or
     $fixture.finish.session_id -ne $fixture.requests[0] -or $history[-1].reason -ne $expected -or $progress.demoStates.Count -ne 2 -or
     @(Read-ProtectDevices $data.FullName).Count -ne 2) { throw 'Demo runtime fixture failed.' }
  if (@($history | Where-Object kind -eq 'demo_authorized')[0].elapsedSeconds -lt 3) { throw 'Presence was not confirmed twice before the lease.' }
  if ($mode -eq 'expire' -and ($progress.demoOutcome -ne 'expired' -or @($history | Where-Object kind -eq 'demo_backend_unavailable').Count)) {
    throw 'Normal expiry must not be reported as a communication failure.'
  }
  $fixture.cancel.Dispose()
}
Write-Host 'Two devices, lost start response, voluntary cancellation and technical interruption and normal expiry passed.'
