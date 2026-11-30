param([string]$Exe)
$ErrorActionPreference = 'Stop'
Add-Type -AssemblyName System.Drawing
Add-Type @'
using System;
using System.Runtime.InteropServices;
public static class Capture {
 [DllImport("user32.dll")] public static extern bool PrintWindow(IntPtr h,IntPtr dc,uint flags);
 [DllImport("user32.dll")] public static extern bool GetWindowRect(IntPtr h,out RECT r);
 [DllImport("user32.dll")] public static extern IntPtr SendMessage(IntPtr h,uint m,IntPtr w,IntPtr l);
 [StructLayout(LayoutKind.Sequential)] public struct RECT { public int Left,Top,Right,Bottom; }
}
'@
$p = Start-Process $Exe -PassThru
try {
  $h = [IntPtr]::Zero
  for($i=0;$i -lt 30;$i++){Start-Sleep -Milliseconds 500;$p.Refresh();$h=$p.MainWindowHandle;if($h -ne 0){break}}
  if($h -eq 0){throw 'No native window'}
  New-Item -ItemType Directory -Force screenshots | Out-Null
  $tabs = @('screen','schedule','settings')
  for($i=0;$i -lt 3;$i++){
    [void][Capture]::SendMessage($h,0x111,[IntPtr]($i+2),[IntPtr]::Zero)
    Start-Sleep -Milliseconds 500
    $r = New-Object Capture+RECT
    [void][Capture]::GetWindowRect($h,[ref]$r)
    $bmp = New-Object System.Drawing.Bitmap(($r.Right-$r.Left),($r.Bottom-$r.Top))
    $g = [System.Drawing.Graphics]::FromImage($bmp);$dc=$g.GetHdc()
    $ok=[Capture]::PrintWindow($h,$dc,2);$g.ReleaseHdc($dc);$g.Dispose()
    if(-not $ok){$bmp.Dispose();throw 'PrintWindow failed'}
    $bmp.Save((Join-Path (Get-Location) "screenshots/win32-$($tabs[$i]).png"),[System.Drawing.Imaging.ImageFormat]::Png);$bmp.Dispose()
  }
} finally {Stop-Process -Id $p.Id -Force -ErrorAction SilentlyContinue}
