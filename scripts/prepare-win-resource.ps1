param([Parameter(Mandatory=$true)][ValidateSet('amd64','arm64')][string]$Arch)
$ErrorActionPreference='Stop'
$repo=(Resolve-Path (Join-Path $PSScriptRoot '..')).Path
$icon=Join-Path $repo 'assets/icon.png'
$dir=Join-Path $repo "assets/build-reuse/windows-$Arch"
$out=Join-Path $repo "apps/windows/rsrc_windows_$Arch.syso"
$key=(Get-FileHash $icon -Algorithm SHA256).Hash.ToLowerInvariant() + ':go-winres-v0.3.3:' + $Arch
$manifest=Join-Path $dir 'manifest.json'
$obj=Join-Path $dir 'resource.syso'
$valid=$false
if((Test-Path $manifest) -and (Test-Path $obj)){
  try{
    $m=Get-Content $manifest -Raw | ConvertFrom-Json
    $valid=($m.key -ceq $key) -and ($m.sha256 -ceq (Get-FileHash $obj -Algorithm SHA256).Hash.ToLowerInvariant()) -and ((Get-Item $obj).Length -gt 0)
  }catch{$valid=$false}
}
if($valid){
  Copy-Item $obj $out -Force
  Write-Host "SOURCE HIT: Windows resource $Arch"
  exit 0
}
go install github.com/tc-hib/go-winres@v0.3.3
if($LASTEXITCODE -ne 0){exit $LASTEXITCODE}
$tool=Join-Path (go env GOPATH) 'bin/go-winres.exe'
if(-not (Test-Path $tool)){throw 'Missing go-winres tool'}
$tmp=Join-Path ([System.IO.Path]::GetTempPath()) ([guid]::NewGuid().ToString())
New-Item -ItemType Directory -Path $tmp | Out-Null
try{
  Push-Location $tmp
  try{
    & $tool simply --icon $icon --arch $Arch
    if($LASTEXITCODE -ne 0){throw 'Resource generation failed'}
    $files=@(Get-ChildItem -Filter '*.syso' -File)
    if($files.Count -ne 1 -or $files[0].Length -le 0){throw 'Expected one native resource object'}
    Copy-Item $files[0].FullName $out -Force
  }finally{Pop-Location}
  New-Item -ItemType Directory -Force -Path $dir | Out-Null
  Copy-Item $out $obj -Force
  @{key=$key;sha256=(Get-FileHash $obj -Algorithm SHA256).Hash.ToLowerInvariant()} | ConvertTo-Json -Compress | Set-Content $manifest -Encoding utf8
}finally{Remove-Item $tmp -Recurse -Force}
