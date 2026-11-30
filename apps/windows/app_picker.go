//go:build windows
package main
import("context";"encoding/json";"os";"os/exec";"path/filepath";"sort";"strings";"syscall";"time";"fmt")
type AppEntry struct{Name string;Path string;Running bool}
type appScanResult struct{Entries []AppEntry;Err string}
var pickerApps,pickerFiltered []AppEntry
var pickerRunning,pickerLoading,pickerLoaded bool
var pickerResults=make(chan appScanResult,1)
var appIcons=map[string]H{}
const appScanScript = `
$ErrorActionPreference='SilentlyContinue'
[Console]::OutputEncoding=[System.Text.UTF8Encoding]::new($false)
$items=@{}
function Add-App([string]$name,[string]$path,[bool]$running){
 if(!$path){return}
 $path=[Environment]::ExpandEnvironmentVariables($path.Trim().Trim('"'))
 if([IO.Path]::GetExtension($path) -ne '.exe'){return}
 if(!(Test-Path -LiteralPath $path -PathType Leaf)){return}
 $key=$path.ToLowerInvariant()
 if($items.ContainsKey($key)){if($running){$items[$key].Running=$true};return}
 if(!$name){$name=[IO.Path]::GetFileNameWithoutExtension($path)}
 $items[$key]=[pscustomobject]@{Name=$name;Path=$path;Running=$running}
}
$ws=New-Object -ComObject WScript.Shell
foreach($root in @([Environment]::GetFolderPath('Programs'),[Environment]::GetFolderPath('CommonPrograms'))){
 if(!$root){continue}
 Get-ChildItem -LiteralPath $root -Filter '*.lnk' -Recurse -File | ForEach-Object {
  $link=$ws.CreateShortcut($_.FullName)
  if(!$link.Arguments){Add-App $_.BaseName $link.TargetPath $false}
 }
}
foreach($root in @('HKCU:\Software\Microsoft\Windows\CurrentVersion\App Paths','HKLM:\Software\Microsoft\Windows\CurrentVersion\App Paths','HKLM:\Software\WOW6432Node\Microsoft\Windows\CurrentVersion\App Paths')){
 Get-ChildItem -LiteralPath $root | ForEach-Object{
  $path=$_.GetValue('')
  if($path){Add-App ([IO.Path]::GetFileNameWithoutExtension($_.PSChildName)) $path $false}
 }
}
Get-Process | Where-Object {$_.MainWindowHandle -ne 0} | ForEach-Object{Add-App $_.Description $_.Path $true}
ConvertTo-Json -InputObject @($items.Values) -Compress -Depth 3
`
func scanApps()appScanResult{
 ctx,cancel:=context.WithTimeout(context.Background(),25*time.Second);defer cancel()
 cmd:=exec.CommandContext(ctx,"powershell.exe","-NoProfile","-NonInteractive","-Command",appScanScript);cmd.SysProcAttr=&syscall.SysProcAttr{HideWindow:true}
 b,e:=cmd.Output();if e!=nil{return appScanResult{Err:e.Error()}}
 var entries []AppEntry;if e=json.Unmarshal(b,&entries);e!=nil{return appScanResult{Err:e.Error()}}
 return appScanResult{Entries:normalizeApps(entries)}
}
func normalizeApps(entries []AppEntry)[]AppEntry{
 out:=[]AppEntry{};seen:=map[string]int{}
 for _,a:=range entries{
  a.Path=filepath.Clean(strings.TrimSpace(a.Path));if !strings.EqualFold(filepath.Ext(a.Path),".exe")||!filepath.IsAbs(a.Path){continue}
  if info,e:=os.Stat(a.Path);e!=nil||info.IsDir(){continue}
  key:=strings.ToLower(a.Path);if i,ok:=seen[key];ok{out[i].Running=out[i].Running||a.Running;continue}
  if strings.TrimSpace(a.Name)==""{a.Name=strings.TrimSuffix(filepath.Base(a.Path),filepath.Ext(a.Path))}
  seen[key]=len(out);out=append(out,a)
 }
 sort.SliceStable(out,func(i,j int)bool{return strings.ToLower(out[i].Name)<strings.ToLower(out[j].Name)})
 return out
}
func searchApps(entries []AppEntry,q string,running bool)[]AppEntry{
 q=strings.ToLower(strings.TrimSpace(q));out:=[]AppEntry{}
 for _,a:=range entries{if running&&!a.Running{continue};hay:=strings.ToLower(a.Name+" "+a.Path);ok:=true;for _,word:=range strings.Fields(q){if !strings.Contains(hay,word){ok=false;break}};if ok{out=append(out,a)}}
 return out
}
func setupPicker(){
 label(300,3,"Chọn ứng dụng","Select application","选择应用",42,154,682,26);send(300,0x30,sectionFont,1)
 label(310,3,"Tìm theo tên ứng dụng hoặc đường dẫn EXE","Search by application name or EXE path","按应用名称或 EXE 路径搜索",42,184,682,22);send(310,0x30,smallFont,1)
 control(301,3,"EDIT",[3]string{},42,214,682,36,0x10000|0x80);send(301,0xD3,3,0x00080008);send(301,0x1501,0,w(tx("Tìm ứng dụng…","Search apps…","搜索应用…")))
 button(303,3,"Tất cả ứng dụng","All apps","所有应用",42,260,231,40)
 button(304,3,"Đang chạy","Running","正在运行",281,260,231,40)
 button(308,3,"Làm mới","Refresh","刷新",520,260,204,40)
 control(302,3,"LISTBOX",[3]string{},42,310,682,278,1|0x10000|0x150|0x100);send(302,0x1A0,0,H(scale(48)))
 label(312,3,"Đang tải danh sách ứng dụng…","Loading applications…","正在加载应用…",42,390,682,30);center(312);send(312,0x30,sectionFont,1);button(311,3,"","","",180,438,406,10);call(u,"EnableWindow",controls[311],0);label(313,3,"Đang quét ứng dụng đã cài","Scanning installed applications","正在扫描已安装的应用",42,462,682,24);center(313);send(313,0x30,smallFont,1);label(309,3,"","","",42,595,682,24);send(309,0x30,smallFont,1)
 button(306,3,"Duyệt EXE…","Browse EXE…","浏览 EXE…",42,631,218,40)
 button(307,3,"Hủy","Cancel","取消",268,631,218,40)
 button(305,3,"Chọn ứng dụng","Select application","选择应用",494,631,230,40)
}
func chooseApp(){pickerRunning=false;set(301,"");showTab(3);loadApps(false);filterApps();call(u,"SetFocus",controls[301])}
func loadApps(force bool){if pickerLoading||pickerLoaded&&!force{return};pickerLoading=true;set(309,tx("Đang tải danh sách ứng dụng…","Loading applications…","正在加载应用…"));h:=hwnd;go func(){pickerResults<-scanApps();call(u,"PostMessageW",h,0x8002,0,0)}()}
func consumeApps(){select{case result:=<-pickerResults:
 pickerLoading=false;pickerLoaded=result.Err==""
 if pickerLoaded{for _,ico:=range appIcons{if ico!=0{call(u,"DestroyIcon",ico)}};appIcons=map[string]H{};pickerApps=result.Entries}
 filterApps();if result.Err!=""{set(309,tx("Không tải được danh sách. Thử lại hoặc duyệt EXE.","Could not load apps. Retry or browse EXE.","无法加载应用，请重试或浏览 EXE。"))}
 default:}}
func filterApps(){if controls[302]==0{return};pickerFiltered=searchApps(pickerApps,get(301),pickerRunning);send(302,0x184,0,0);for _,a:=range pickerFiltered{send(302,0x180,0,w(a.Name))};if len(pickerFiltered)>0{send(302,0x186,0,0)};if pickerLoading{set(309,tx("Đang tải danh sách ứng dụng…","Loading applications…","正在加载应用…"))}else{set(309,fmt.Sprintf("%d %s",len(pickerFiltered),tx("ứng dụng","apps","个应用")))};pickerSelection();syncPickerLoading();refreshScrolls();redraw()}
func pickerSelection(){i:=int(send(302,0x188,0,0));call(u,"EnableWindow",controls[305],map[bool]H{true:1,false:0}[!pickerLoading&&i>=0&&i<len(pickerFiltered)])}
func acceptApp(){i:=int(send(302,0x188,0,0));if pickerLoading||i<0||i>=len(pickerFiltered){return};appPath=pickerFiltered[i].Path;updateAppPicker();showTab(1)}
func appIcon(path string)H{if ico,ok:=appIcons[path];ok{return ico};var large H;call(sh,"ExtractIconExW",w(path),0,ptr(&large),0,1);appIcons[path]=large;return large}
func drawAppRow(d *DrawItem){r:=d.R;dc:=d.DC;fill(dc,r,panel());if d.Item==0xffffffff||int(d.Item)>=len(pickerFiltered){return};a:=pickerFiltered[d.Item];if d.State&1!=0{q:=r;q.Left+=2;q.Right-=2;q.Top+=2;q.Bottom-=2;rounded(dc,q,soft(),border(),12)};ico:=appIcon(a.Path);if ico!=0{call(u,"DrawIconEx",dc,H(r.Left+scale(10)),H(r.Top+scale(8)),ico,H(scale(28)),H(scale(28)),0,0,3)}else{svgIcon(dc,Rect{r.Left+scale(8),r.Top,r.Left+scale(40),r.Bottom},"monitor",fg())};q:=r;q.Left+=scale(49);q.Right-=scale(12);q.Bottom=q.Top+scale(26);name:=a.Name;if a.Running{name+="  •  "+tx("Đang chạy","Running","正在运行")};drawText(dc,q,name,fg(),font,0x24|0x8000);q.Top=q.Bottom;q.Bottom=r.Bottom-scale(3);drawText(dc,q,a.Path,muted(),smallFont,0x24|0x8000);}
