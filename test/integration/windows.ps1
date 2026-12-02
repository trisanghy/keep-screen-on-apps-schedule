$ErrorActionPreference='Stop'
$root=(Get-Location).Path
$work=Join-Path $root 'integration-work'
$report=Join-Path $root 'integration-results'
New-Item -ItemType Directory -Force $work,$report | Out-Null
$exe=(Resolve-Path 'download/Keep-Screen-On-2.0.1-amd64-Portable.exe').Path
$fixture=Join-Path $work 'ScheduleFixture.exe'
go build -ldflags="-H windowsgui" -o $fixture test/integration/windows-fixture/main.go
if($LASTEXITCODE -ne 0){throw 'fixture build failed'}
$cfgDir=Join-Path $env:APPDATA 'KeepScreenOnNative'
$cfg=Join-Path $cfgDir 'settings.json'
if(Test-Path $cfg){throw 'Refusing to overwrite existing config; use a fresh CI runner'}
New-Item -ItemType Directory -Force $cfgDir | Out-Null
$openAt=[DateTimeOffset]::UtcNow.AddSeconds(12)
$closeAt=$openAt.AddSeconds(18)
$data=@{Lang=1;VietnameseDefaultV1=$true;Theme=0;Login=$false;Tasks=@(@{ID='open';Action=0;Path=$fixture;At=$openAt.ToString('o');Repeat=0},@{ID='close';Action=1;Path=$fixture;At=$closeAt.ToString('o');Repeat=0});History=@()}
[IO.File]::WriteAllText($cfg,($data|ConvertTo-Json -Depth 5),[Text.UTF8Encoding]::new($false))
function Wait-Marker($p,$deadline){while(!(Test-Path $p)){if([DateTimeOffset]::UtcNow -gt $deadline){throw "Missing marker: $p"};Start-Sleep -Milliseconds 250};return [DateTimeOffset]::Parse((Get-Content $p -Raw))}
$p=$null
try {
 $p=Start-Process $exe -PassThru
 $actualOpen=Wait-Marker (Join-Path $work 'fixture-opened.txt') ($openAt.AddSeconds(15))
 if($actualOpen -lt $openAt.AddSeconds(-1) -or $actualOpen -gt $openAt.AddSeconds(15)){throw "Open timing out of range: $actualOpen"}
 Write-Host "PASS open: $actualOpen (scheduled $openAt)"
 while([DateTimeOffset]::UtcNow -lt $closeAt.AddSeconds(-2)){Start-Sleep -Milliseconds 250}
 if(Test-Path (Join-Path $work 'fixture-closed.txt')){throw 'Closed before cancellation window'}
 if(!(Get-Process ScheduleFixture -ErrorAction SilentlyContinue)){throw 'Fixture no longer running during countdown'}
 Write-Host 'PASS remains running during cancellation window'
 $actualClose=Wait-Marker (Join-Path $work 'fixture-closed.txt') ($closeAt.AddSeconds(10))
 if($actualClose -lt $closeAt.AddSeconds(-0.5) -or $actualClose -gt $closeAt.AddSeconds(80)){throw "Close timing out of range: $actualClose"}
 Start-Sleep -Seconds 2
 if(Get-Process ScheduleFixture -ErrorAction SilentlyContinue){throw 'Fixture still running after graceful close'}
 $state=Get-Content $cfg -Raw|ConvertFrom-Json
 if($state.Lang -ne 1 -or $state.VietnameseDefaultV1 -ne $true){throw 'Explicit fixture language was not preserved'}
 if($state.Tasks.Count -ne 0){throw 'One-time tasks remain'}
 if(!($state.History | Where-Object {$_ -match 'Open app.*Requested'}) -or !($state.History | Where-Object {$_ -match 'Close app.*Requested'})){throw 'Expected history missing'}
 @{platform='Windows x64';version='v2.0.1';result='PASS';openScheduled=$openAt.ToString('o');openActual=$actualOpen.ToString('o');closeScheduled=$closeAt.ToString('o');closeActual=$actualClose.ToString('o');openDelaySeconds=($actualOpen-$openAt).TotalSeconds;closeDelaySeconds=($actualClose-$closeAt).TotalSeconds;gracefulExit=$true;history=$state.History;oneTimeTasksRemaining=$state.Tasks.Count}|ConvertTo-Json -Depth 5|Set-Content (Join-Path $report 'windows.json')
 Write-Host "PASS graceful close: $actualClose (scheduled $closeAt; warning before deadline)"
} finally {
 if(Test-Path $cfg){Copy-Item $cfg (Join-Path $report 'windows-state.json')}
 if($p){Stop-Process -Id $p.Id -Force -ErrorAction SilentlyContinue}
 Get-Process ScheduleFixture -ErrorAction SilentlyContinue|Stop-Process -Force -ErrorAction SilentlyContinue
 Remove-Item $cfg -Force -ErrorAction SilentlyContinue
}
