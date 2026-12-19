$ErrorActionPreference='Stop'
$ProgressPreference='SilentlyContinue'
[Net.ServicePointManager]::SecurityProtocol=[Net.SecurityProtocolType]::Tls12
if(-not [Environment]::Is64BitOperatingSystem){throw 'For 32-bit Windows, use the documented Legacy release.'}
function Stop-RunningKeepScreenOn {
 $running=@(Get-Process -Name KeepScreenOn -ErrorAction SilentlyContinue)
 foreach($process in $running){if(-not $process.HasExited){try{[void]$process.CloseMainWindow()}catch{}}}
 $deadline=(Get-Date).AddSeconds(15)
 do{
  $remaining=@(Get-Process -Name KeepScreenOn -ErrorAction SilentlyContinue)
  if($remaining.Count -eq 0){return}
  Start-Sleep -Milliseconds 250
 }while((Get-Date) -lt $deadline)
 foreach($process in $remaining){try{Stop-Process -Id $process.Id -Force -ErrorAction SilentlyContinue}catch{}}
 Start-Sleep -Milliseconds 500
 if(@(Get-Process -Name KeepScreenOn -ErrorAction SilentlyContinue).Count -gt 0){throw 'Keep Screen On could not be closed for the update.'}
}
Stop-RunningKeepScreenOn
$repo='trisanghy/keep-screen-on-apps-schedule'
$headers=@{'User-Agent'='Open-Awake-Installer';'Cache-Control'='no-cache'}
$r=Invoke-RestMethod -Uri "https://api.github.com/repos/$repo/releases/latest" -Headers $headers
if($r.draft -or $r.prerelease -or $r.tag_name -notmatch '^v\d+\.\d+\.\d+$'){throw 'No Stable release.'}
$arch=if($env:PROCESSOR_ARCHITECTURE -eq 'ARM64' -or $env:PROCESSOR_ARCHITEW6432 -eq 'ARM64'){'arm64'}else{'amd64'}
$name="Keep-Screen-On-$($r.tag_name.Substring(1))-$arch-Setup.exe"
$assets=@($r.assets | Where-Object {$_.name -eq $name -and $_.size -gt 0})
if($assets.Count -ne 1){throw 'Stable installer missing.'}
$a=$assets[0]
if($a.digest -notmatch '^sha256:[a-fA-F0-9]{64}$' -or $a.browser_download_url -ne "https://github.com/$repo/releases/download/$($r.tag_name)/$name"){throw 'Unexpected release metadata.'}
$tmp=Join-Path ([IO.Path]::GetTempPath()) ('awake-'+[guid]::NewGuid().ToString('N'))
New-Item -ItemType Directory -Path $tmp | Out-Null
try{
 $setup=Join-Path $tmp $name
 Invoke-WebRequest -UseBasicParsing -Uri $a.browser_download_url -OutFile $setup
 if((Get-Item -LiteralPath $setup).Length -ne [long]$a.size -or (Get-FileHash -LiteralPath $setup -Algorithm SHA256).Hash -ne $a.digest.Substring(7)){throw 'SHA-256 or size mismatch.'}
 $sig=Get-AuthenticodeSignature -FilePath $setup
 if($sig.Status -notin @('Valid','NotSigned')){throw "Invalid signature: $($sig.Status)"}
 $dir=Join-Path $env:LOCALAPPDATA 'Programs\KeepScreenOn'
 $menu=Join-Path ([Environment]::GetFolderPath('Programs')) 'Keep Screen On\Keep Screen On.lnk'
 $ws=New-Object -ComObject WScript.Shell
 if(Test-Path -LiteralPath $menu){
  $old=$ws.CreateShortcut($menu).TargetPath
  if($old -and (Test-Path -LiteralPath $old -PathType Leaf) -and [IO.Path]::GetFileName($old) -eq 'KeepScreenOn.exe'){$dir=Split-Path -Parent $old}
 }
 $p=Start-Process -FilePath $setup -ArgumentList "/S /D=$dir" -Wait -PassThru
 if($p.ExitCode -ne 0){throw "Installer exit code $($p.ExitCode)."}
 $app=Join-Path $dir 'KeepScreenOn.exe'
 if(-not (Test-Path -LiteralPath $app -PathType Leaf)){throw 'Installed executable not found.'}
 $desktop=[Environment]::GetFolderPath('DesktopDirectory')
 if($desktop -and (Test-Path -LiteralPath $desktop)){
  $link=Join-Path $desktop 'Open Awake.lnk'
  $shortcut=$ws.CreateShortcut($link)
  if((Test-Path -LiteralPath $link) -and $shortcut.TargetPath -ne $app){Write-Warning 'Existing desktop shortcut preserved.'}
  else{$shortcut.TargetPath=$app;$shortcut.WorkingDirectory=$dir;$shortcut.IconLocation="$app,0";$shortcut.Save()}
 }
 Start-Process -FilePath $app
 Write-Host "Installed Stable $($r.tag_name) : $app"
}finally{Remove-Item -LiteralPath $tmp -Recurse -Force -ErrorAction SilentlyContinue}
