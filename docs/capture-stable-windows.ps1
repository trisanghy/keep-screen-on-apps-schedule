param([Parameter(Mandatory=$true)][string]$Exe,[Parameter(Mandatory=$true)][string]$Output)
$ErrorActionPreference='Stop'
$Exe=(Resolve-Path $Exe).Path
New-Item -ItemType Directory -Force $Output | Out-Null
$Output=(Resolve-Path $Output).Path
Add-Type -AssemblyName System.Drawing
Add-Type @'
using System;
using System.Runtime.InteropServices;
public static class StableCapture {
 [DllImport("user32.dll")] public static extern bool PrintWindow(IntPtr h,IntPtr dc,uint flags);
 [DllImport("user32.dll")] public static extern bool GetWindowRect(IntPtr h,out RECT r);
 [DllImport("user32.dll")] public static extern bool SetWindowPos(IntPtr h,IntPtr after,int x,int y,int cx,int cy,uint flags);
 [DllImport("user32.dll")] public static extern IntPtr SendMessage(IntPtr h,uint m,IntPtr w,IntPtr l);
 [StructLayout(LayoutKind.Sequential)] public struct RECT {public int Left,Top,Right,Bottom;}
}
'@
$previous=$env:APPDATA
$isolated=Join-Path $env:RUNNER_TEMP ('kso-docs-'+[guid]::NewGuid())
New-Item -ItemType Directory $isolated | Out-Null
$p=$null
try {
  $env:APPDATA=$isolated
  $p=Start-Process $Exe -PassThru
  $h=[IntPtr]::Zero
  for($i=0;$i -lt 40;$i++){
    Start-Sleep -Milliseconds 500
    $p.Refresh()
    if($p.HasExited){throw 'Stable app exited before capture'}
    $h=$p.MainWindowHandle
    if($h -ne 0){break}
  }
  if($h -eq 0){throw 'No native window'}
  foreach($layout in @('compact','wide')){
    if($layout -eq 'wide'){
      if(-not [StableCapture]::SetWindowPos($h,[IntPtr]::Zero,10,10,1440,900,0x14)){throw 'SetWindowPos failed'}
    }else{
      if(-not [StableCapture]::SetWindowPos($h,[IntPtr]::Zero,10,10,790,900,0x14)){throw 'SetWindowPos failed'}
    }
    Start-Sleep -Milliseconds 500
    $tabs=@('screen','schedule','settings')
    for($i=0;$i -lt 3;$i++){
      [void][StableCapture]::SendMessage($h,0x111,[IntPtr]($i+2),[IntPtr]::Zero)
      Start-Sleep -Milliseconds 700
      $r=New-Object StableCapture+RECT
      if(-not [StableCapture]::GetWindowRect($h,[ref]$r)){throw 'GetWindowRect failed'}
      $width=$r.Right-$r.Left;$height=$r.Bottom-$r.Top
      if($layout -eq 'wide' -and ($width -lt 1180 -or $height -lt 710)){throw "Wide viewport not reached: $width x $height"}
      $bmp=New-Object System.Drawing.Bitmap($width,$height)
      try{
        $g=[System.Drawing.Graphics]::FromImage($bmp)
        try{
          $dc=$g.GetHdc()
          try{$ok=[StableCapture]::PrintWindow($h,$dc,2)}finally{$g.ReleaseHdc($dc)}
        }finally{$g.Dispose()}
        if(-not $ok){throw 'PrintWindow failed'}
        $name="stable-2.0.0-windows-$layout-$($tabs[$i]).png"
        $bmp.Save((Join-Path $Output $name),[System.Drawing.Imaging.ImageFormat]::Png)
        Write-Host "Captured $name $width x $height from released executable"
      }finally{$bmp.Dispose()}
    }
  }
}finally{
  if($p -and -not $p.HasExited){Stop-Process -Id $p.Id -Force -ErrorAction SilentlyContinue}
  $env:APPDATA=$previous
  Remove-Item -LiteralPath $isolated -Recurse -Force -ErrorAction SilentlyContinue
}
