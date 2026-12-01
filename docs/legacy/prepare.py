"""Build the immutable native v2.0.0 source with the last Go runtime for Windows 7/8.
Only the disposable legacy copy is changed. Keep the normal release untouched.
"""
from pathlib import Path
import shutil

root=Path.cwd()
src=root/'apps/windows'
out=root/'legacy-work'
if out.exists():
    raise RuntimeError("legacy-work already exists; use a clean workspace")
shutil.copytree(src,out)
def replace(path,old,new):
    file=out/path
    text=file.read_text(encoding='utf-8')
    if text.count(old)!=1:
        raise RuntimeError(f"Unexpected source: {path}: {old[:90]}")
    file.write_text(text.replace(old,new),encoding='utf-8')

replace('go.mod','go 1.23','go 1.20')
replace('advanced.go','max(0,min(4,cfg.Accent))','legacyAccentIndex(cfg.Accent)')
replace('ui.go','func enableDPI(){p:=u.NewProc("SetProcessDpiAwarenessContext");if p.Find()==nil{p.Call(^H(3))};q:=u.NewProc("GetDpiForSystem");if q.Find()==nil{d,_,_:=q.Call();if d>=96&&d<=480{uiDPI=int32(d)}}}', '''func enableDPI(){
 p:=u.NewProc("SetProcessDpiAwarenessContext")
 aware:=false
 if p.Find()==nil{v,_,_:=p.Call(^H(3));aware=v!=0}
 if !aware{
  shcore:=syscall.NewLazyDLL("shcore.dll").NewProc("SetProcessDpiAwareness")
  if shcore.Find()==nil{v,_,_:=shcore.Call(2);aware=v==0}
 }
 if !aware{q:=u.NewProc("SetProcessDPIAware");if q.Find()==nil{q.Call()}}
 uiDPI=legacyDPI(0)
}''')
replace('ui.go','func initWindowScale(){q:=u.NewProc("GetDpiForWindow");if q.Find()==nil{d,_,_:=q.Call(hwnd);if d>=96&&d<=480{uiDPI=int32(d)}};fitInitialWindow()}','func initWindowScale(){uiDPI=legacyDPI(hwnd);fitInitialWindow()}')
replace('advanced.go','q:=u.NewProc("GetDpiForWindow");base:=int32(96);if q.Find()==nil{v,_,_:=q.Call(hwnd);if v>=96&&v<=480{base=int32(v)}}','base:=legacyDPI(hwnd)')
# Modern DWM attributes may return E_INVALIDARG on old Windows; unsupported
# decoration is non-essential and must never prevent the window from opening.
replace('ui.go','func styleTitle(){val:=uint32(0);','func styleTitle(){if dwm.NewProc("DwmSetWindowAttribute").Find()!=nil{return};val:=uint32(0);')
# PowerShell 3+ supports ConvertTo-Json; avoid PS5-only constructor syntax.
replace('app_picker.go','[Console]::OutputEncoding=[System.Text.UTF8Encoding]::new($false)','[Console]::OutputEncoding=New-Object System.Text.UTF8Encoding -ArgumentList $false')
# 32-bit PowerShell on WOW64 cannot reliably read paths for 64-bit processes.
# Use native system PowerShell for discovery, graceful close and suspend.
replace('app_picker.go','exec.CommandContext(ctx,"powershell.exe"','exec.CommandContext(ctx,legacyPowerShell()')
replace('main.go','case 1:c=exec.Command("powershell.exe"','case 1:c=exec.Command(legacyPowerShell()')
replace('main.go','case 3:c=exec.Command("powershell.exe"','case 3:c=exec.Command(legacyPowerShell()')
# Distinguish this preview in the UI/debug report without changing settings paths.
replace('diagnostics.go','const appVersion="2.0.0"','const appVersion="2.0.0-legacy.1"')
file=out/'main.go'
file.write_text(file.read_text(encoding='utf-8').replace('NATIVE  /  2.0.0','LEGACY  /  2.0.0'),encoding='utf-8')
(out/'legacy_compat.go').write_text('''//go:build windows
package main
import("os";"path/filepath";"runtime")

func legacyPowerShell() string {
 root:=os.Getenv("SystemRoot")
 if root==""{root=os.Getenv("WINDIR")}
 if runtime.GOARCH=="386" {
  p:=filepath.Join(root,"Sysnative","WindowsPowerShell","v1.0","powershell.exe")
  if info,err:=os.Stat(p);err==nil&&!info.IsDir(){return p}
 }
 return filepath.Join(root,"System32","WindowsPowerShell","v1.0","powershell.exe")
}

func legacyAccentIndex(n int) int {if n<0{return 0};if n>4{return 4};return n}
func legacyDPI(window H) int32 {
 if window!=0{
  p:=u.NewProc("GetDpiForWindow")
  if p.Find()==nil{v,_,_:=p.Call(window);if v>=96&&v<=480{return int32(v)}}
 }
 p:=u.NewProc("GetDpiForSystem")
 if p.Find()==nil{v,_,_:=p.Call();if v>=96&&v<=480{return int32(v)}}
 dc:=call(u,"GetDC",0)
 if dc!=0{
  v:=call(g,"GetDeviceCaps",dc,88)
  call(u,"ReleaseDC",0,dc)
  if v>=60&&v<=480{return int32(v)}
 }
 return 96
}
''',encoding='utf-8')
(out/'legacy_compat_test.go').write_text('''//go:build windows
package main
import("testing";"os";"os/exec";"runtime";"strings";"syscall")
func TestLegacyNativePowerShell(t *testing.T){
 c:=exec.Command(legacyPowerShell(),"-NoProfile","-NonInteractive","-Command","[IntPtr]::Size")
 c.SysProcAttr=&syscall.SysProcAttr{HideWindow:true}
 b,err:=c.Output();if err!=nil{t.Fatal(err)}
 want:="4";if runtime.GOARCH=="amd64"||os.Getenv("PROCESSOR_ARCHITEW6432")!=""{want="8"}
 if got:=strings.TrimSpace(string(b));got!=want{t.Fatalf("wrong PowerShell bitness %s; expected %s",got,want)}
 t.Logf("Native PowerShell: %s (%s bytes)",legacyPowerShell(),want)
}
func TestLegacyFallbacks(t *testing.T){
 for _,v:=range []struct{in,want int}{{-1,0},{0,0},{2,2},{4,4},{99,4}}{
  if got:=legacyAccentIndex(v.in);got!=v.want{t.Fatalf("accent %d: %d",v.in,got)}
 }
 if d:=legacyDPI(0);d<60||d>480{t.Fatalf("invalid DPI %d",d)}
}
''',encoding='utf-8')
print("Prepared independent Go 1.20 legacy source.")
