//go:build windows
package main
import("fmt";"os";"path/filepath";"regexp";"runtime";"strings";"syscall";"time";"unsafe")
const appVersion="2.0.0-beta.22"
var powr=syscall.NewLazyDLL("powrprof.dll")
type powerGUID struct{A uint32;B,C uint16;D [8]byte}
var videoGroup=powerGUID{0x7516b95f,0xf776,0x4464,[8]byte{0x8c,0x53,0x06,0x16,0x7f,0x40,0xcc,0x99}}
var videoIdle=powerGUID{0x3c0bc021,0xc8a8,0x4e07,[8]byte{0xa9,0x73,0x6b,0x14,0xcb,0xcb,0x2b,0x7e}}
var sleepGroup=powerGUID{0x238c9fa8,0x0aad,0x41ed,[8]byte{0x83,0xf4,0x97,0xbe,0x24,0x2c,0x8f,0x20}}
var sleepIdle=powerGUID{0x29f6c1db,0x86da,0x48c5,[8]byte{0x9f,0xdb,0xf2,0xb6,0x7b,0x1f,0x44,0xda}}
var hibernateIdle=powerGUID{0x9d7815a6,0x7ee4,0x497e,[8]byte{0x88,0x88,0x51,0x5a,0x05,0xf0,0x23,0x64}}
type timeoutPair struct{AC,DC int64}
type powerSnapshot struct{Display,Sleep,Hibernate timeoutPair;Source byte;Error string}
type systemPower struct{AC,BatteryFlag,Percent,Saver byte;Remaining,Full uint32}
var powerState powerSnapshot
var powerReadAt time.Time
func readPower()powerSnapshot{
 unknown:=timeoutPair{-1,-1};p:=powerSnapshot{Display:unknown,Sleep:unknown,Hibernate:unknown,Source:255}
 var status systemPower;if call(k,"GetSystemPowerStatus",ptr(&status))!=0{p.Source=status.AC}
 var scheme H;if n:=call(powr,"PowerGetActiveScheme",0,ptr(&scheme));n!=0||scheme==0{p.Error=fmt.Sprintf("PowerGetActiveScheme=%d",n);return p};defer call(k,"LocalFree",scheme)
 read:=func(group,setting *powerGUID)timeoutPair{pair:=unknown;for _,ac:=range []bool{true,false}{var seconds uint32;fn:="PowerReadDCValueIndex";if ac{fn="PowerReadACValueIndex"};res:=call(powr,fn,0,scheme,ptr(group),ptr(setting),ptr(&seconds));if res==0{if ac{pair.AC=int64(seconds)}else{pair.DC=int64(seconds)}}};return pair}
 p.Display=read(&videoGroup,&videoIdle);p.Sleep=read(&sleepGroup,&sleepIdle);p.Hibernate=read(&sleepGroup,&hibernateIdle);return p
}
func timeoutText(n int64)string{if n<0{return tx("Không rõ","Unknown","未知")};if n==0{return tx("Không bao giờ","Never","从不")};if n%60==0{return fmt.Sprintf("%d %s",n/60,tx("phút","min","分钟"))};return fmt.Sprintf("%ds",n)}
func powerLine(name string,p timeoutPair)string{return name+": "+tx("Sạc","AC","接电")+" "+timeoutText(p.AC)+"  ·  "+tx("Pin","Battery","电池")+" "+timeoutText(p.DC)}
func nextShutdown()string{var at time.Time;for _,t:=range cfg.Tasks{if t.Action==2&&t.At.After(time.Now())&&(at.IsZero()||t.At.Before(at)){at=t.At}};if manualPending!=nil&&manualPending.Action==2&&(at.IsZero()||manualUntil.Before(at)){at=manualUntil};if at.IsZero(){return tx("Chưa đặt lịch trong app","None scheduled in app","应用内无计划")};return at.Format("2006-01-02 15:04")}
func refreshPower(force bool){
 if controls[352]==0{return};if force||time.Since(powerReadAt)>15*time.Second{powerState=readPower();powerReadAt=time.Now();if powerState.Error!=""{debugTrace(powerState.Error)}}
 source:=tx("Không rõ","Unknown","未知");if powerState.Source==1{source=tx("Cắm sạc","Plugged in","接电")}else if powerState.Source==0{source=tx("Dùng pin","On battery","使用电池")}
 if active{source+=" · "+tx("App đang giữ sáng","App is keeping awake","应用保持亮屏")}
 set(352,powerLine(tx("Tắt màn hình","Display off","关闭屏幕"),powerState.Display));set(353,powerLine(tx("Tự ngủ","Sleep","睡眠"),powerState.Sleep));set(354,tx("Tắt máy (lịch app)","Shutdown (app schedule)","关机（应用计划）")+": "+nextShutdown());set(355,source)
}
var diagnosticTrace []string
func redactDebug(s string)string{for _,key:=range []string{"APPDATA","LOCALAPPDATA","TEMP","TMP","USERPROFILE"}{if path:=os.Getenv(key);len(path)>3{re:=regexp.MustCompile("(?i)"+regexp.QuoteMeta(path));s=re.ReplaceAllStringFunc(s,func(string)string{return "%"+key+"%"})}};return s}
func debugTrace(s string){diagnosticTrace=append(diagnosticTrace,time.Now().Format("15:04:05.000")+" "+redactDebug(s));if len(diagnosticTrace)>150{diagnosticTrace=diagnosticTrace[len(diagnosticTrace)-150:]}}
type processError struct{Task Task;Error string}
var processErrors=make(chan processError,64)
func drainProcessErrors(){for{select{case e:=<-processErrors:log(e.Task,"Error: "+redactDebug(e.Error));default:return}}}
func buildDebug()string{
 var b strings.Builder;fmt.Fprintf(&b,"Keep Screen On debug\nVersion: %s\nOS: %s/%s | Go %s\nTime: %s\nDPI: %d | UI: %dx%d | wide=%t | tab=%d | zoom=%d\nKeep awake: %t | end: %s\n",appVersion,runtime.GOOS,runtime.GOARCH,runtime.Version(),time.Now().Format(time.RFC3339),uiDPI,frameW,frameH,wideLayout,activeTab,cfg.Zoom,active,end.Format(time.RFC3339))
 fmt.Fprintf(&b,"Power AC/DC (seconds; -1=unknown, 0=never): display=%+v sleep=%+v hibernate=%+v source=%d error=%s\n",powerState.Display,powerState.Sleep,powerState.Hibernate,powerState.Source,powerState.Error)
 fmt.Fprintf(&b,"Schedules: %d | picker loaded=%t loading=%t apps=%d | transition=%s\n",len(cfg.Tasks),pickerLoaded,pickerLoading,len(pickerApps),transitionDuration)
 if pending!=nil{fmt.Fprintf(&b,"Pending: action=%d app=%s due=%s\n",pending.Action,filepath.Base(pending.Path),pendingUntil.Format(time.RFC3339))}
 for _,t:=range cfg.Tasks{fmt.Fprintf(&b,"Task: action=%d app=%s at=%s repeat=%d\n",t.Action,filepath.Base(t.Path),t.At.Format(time.RFC3339),t.Repeat)}
 b.WriteString("\nRecent history:\n");for _,s:=range cfg.History{b.WriteString(redactDebug(s)+"\n")};b.WriteString("\nDiagnostic trace:\n");for _,s:=range diagnosticTrace{b.WriteString(s+"\n")};return b.String()
}
func clipboardText(s string)bool{data:=syscall.StringToUTF16(s);if call(u,"OpenClipboard",hwnd)==0{return false};defer call(u,"CloseClipboard");if call(u,"EmptyClipboard")==0{return false};mem:=call(k,"GlobalAlloc",2,H(len(data)*2));if mem==0{return false};p:=call(k,"GlobalLock",mem);if p==0{call(k,"GlobalFree",mem);return false};copy(unsafe.Slice((*uint16)(unsafe.Pointer(p)),len(data)),data);call(k,"GlobalUnlock",mem);if call(u,"SetClipboardData",13,mem)==0{call(k,"GlobalFree",mem);return false};return true}
func copyDebug(){refreshPower(true);if clipboardText(buildDebug()){set(351,tx("Đã sao chép debug","Debug copied","已复制调试信息"))}else{message(tx("Không thể sao chép debug","Could not copy debug","无法复制调试信息"))}}
var scheduleFormCollapsed bool
func setupDiagnostics(){
 button(351,1,"Sao chép debug","Copy debug","复制调试信息",42,690,682,29)
 button(356,1,"Thu gọn","Collapse","收起",590,151,132,30)
 for _,id:=range []int{352,353,354,355}{label(id,0,"","","",42,620,680,20);send(id,0x30,smallFont,1)}
}
func toggleScheduleForm(){scheduleFormCollapsed=!scheduleFormCollapsed;if scheduleFormCollapsed{set(356,tx("Mở tạo lịch","Expand form","展开"))}else{set(356,tx("Thu gọn","Collapse","收起"))};beginUI();layoutFrame();syncTabVisibility();redraw();endUI()}
func syncFormVisibility(){if controls[356]==0{return};for _,id:=range []int{23,24,26,57,22,25,65,27,64,110,111,112,113,114}{setVisible(id,activeTab==1&&!scheduleFormCollapsed)};setVisible(55,activeTab==1&&wideLayout&&!scheduleFormCollapsed);setVisible(66,activeTab==1&&editingID!=""&&!scheduleFormCollapsed);setVisible(19,false);if p,ok:=panels["power"];ok{setVisible(355,activeTab==0&&p.Bottom-p.Top>=87)}}
func compactFormRect(id int,q,p Rect)Rect{
 l,r,t:=p.Left,p.Right,p.Top;ww:=r-l-36;left:=l+18
 switch id{case 20:return box(left,t+8,ww-150,25)
 case 110,111,112,113,114:bw:=(ww-32)/5;return box(left+int32(id-110)*(bw+8),t+41,bw,44)
 case 23:return box(left,t+92,158,33)
 case 24:return box(left+170,t+98,ww-210,23)
 case 64:return box(r-54,t+92,36,33)
 case 26:return box(left,t+132,ww*3/5,20)
 case 57:return box(left+ww*2/3,t+132,ww/3,20)
 case 22:return box(left+10,t+155,ww*2/3-28,24)
 case 25:return box(left+ww*2/3,t+149,ww/3,36)
 case 65:return box(left,t+188,ww,18)
 case 27:if editingID!=""{return box(left+152,t+207,ww-152,32)};return box(left,t+207,ww,32)
 case 66:return box(left,t+207,144,32)
 }
 return remap(q,Rect{24,140,749,470},p)
}
