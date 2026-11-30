//go:build windows
package main
import("syscall";"unsafe";"runtime";"time";"fmt";"strconv";"os";"os/exec";"path/filepath";"encoding/json";"strings")
type H=uintptr
var u=syscall.NewLazyDLL("user32.dll");var k=syscall.NewLazyDLL("kernel32.dll");var g=syscall.NewLazyDLL("gdi32.dll");var sh=syscall.NewLazyDLL("shell32.dll");var cd=syscall.NewLazyDLL("comdlg32.dll");var cc=syscall.NewLazyDLL("comctl32.dll")
func call(d *syscall.LazyDLL,n string,a ...uintptr)uintptr{r,_,_:=d.NewProc(n).Call(a...);return r}
func w(s string)H{return H(unsafe.Pointer(syscall.StringToUTF16Ptr(s)))}
func ptr[T any](p *T)H{return H(unsafe.Pointer(p))}
type Point struct{X,Y int32};type Msg struct{Wnd H;Message uint32;W,L H;Time uint32;Pt Point;Private uint32}
type WC struct{Size,Style uint32;Proc H;ClsExtra,WndExtra int32;Instance,Icon,Cursor,Brush H;Menu,Class H;Small H}
type Notify struct{Size uint32;Wnd H;ID,Flags,Callback uint32;Icon H;Tip [128]uint16;State,StateMask uint32;Info [256]uint16;Timeout uint32;Title [64]uint16;InfoFlags uint32;GUID [16]byte;Balloon H}
type OpenFile struct{Size uint32;Owner,Instance,Filter,CustomFilter H;MaxCustFilter,FilterIndex uint32;File H;MaxFile uint32;FileTitle H;MaxFileTitle uint32;InitialDir,Title H;Flags uint32;FileOffset,FileExtension uint16;DefExt,Data,Hook,Template,Reserved H;Reserved2,FlagsEx uint32}
type Config struct{Lang,Theme int;Tasks []Task;History []string;Login bool}
var cfg=Config{};var hwnd,instance,icon,brush,editBrush,font H;var controls=map[int]H{};var labels=map[int][3]string{};var tabs=map[int]int{};var activeTab=0;var active bool;var end,begin time.Time;var pending *Task;var pendingUntil time.Time;var appPath string;var quitting bool;var unlimited bool
func tr(v [3]string)string{return v[cfg.Lang]}
func tx(a,b,c string)string{return tr([3]string{a,b,c})}
func file()string{p,_:=os.UserConfigDir();return filepath.Join(p,"KeepScreenOnNative","settings.json")}
func save(){p:=file();os.MkdirAll(filepath.Dir(p),0700);b,_:=json.MarshalIndent(cfg,"","  ");os.WriteFile(p,b,0600)}
func load(){b,e:=os.ReadFile(file());if e==nil{json.Unmarshal(b,&cfg)};validTasks:=cfg.Tasks[:0];for _,t:=range cfg.Tasks{if t.Action>=0&&t.Action<=4&&t.Repeat>=0&&t.Repeat<=2{validTasks=append(validTasks,t)}};cfg.Tasks=validTasks;if cfg.Lang<0||cfg.Lang>2{cfg.Lang=0};if cfg.Theme<0||cfg.Theme>2{cfg.Theme=0}}
func set(id int,s string){if controls[id]!=0&&get(id)!=s{call(u,"SetWindowTextW",controls[id],w(s))}}
func get(id int)string{h:=controls[id];n:=call(u,"GetWindowTextLengthW",h);b:=make([]uint16,n+1);call(u,"GetWindowTextW",h,H(unsafe.Pointer(&b[0])),n+1);return syscall.UTF16ToString(b)}
func send(id int,m,a,b H)H{if v,ok:=comboValues[id];ok{if m==0x14E{if int(a)>=0&&int(a)<len(v){comboSelection[id]=int(a);call(u,"SetWindowTextW",controls[id],w(v[int(a)]));call(u,"InvalidateRect",controls[id],0,0);return a};return ^H(0)};if m==0x147{return H(comboSelection[id])}};return call(u,"SendMessageW",controls[id],m,a,b)}
func control(id,tab int,cls string,label [3]string,x,y,wi,he int,style H){h:=call(u,"CreateWindowExW",0,w(cls),w(tr(label)),0x40000000|0x10000000|style,H(x),H(y),H(wi),H(he),hwnd,H(id),instance,0);controls[id]=h;labels[id]=label;tabs[id]=tab;call(u,"SendMessageW",h,0x30,font,1)}
func button(id,tab int,a,b,c string,x,y,wi,he int){control(id,tab,"BUTTON",[3]string{a,b,c},x,y,wi,he,0x10000|0xB)}
func label(id,tab int,a,b,c string,x,y,wi,he int){control(id,tab,"STATIC",[3]string{a,b,c},x,y,wi,he,0)}
func edit(id,tab int,s string,x,y,wi,he int){control(id,tab,"EDIT",[3]string{s,s,s},x,y,wi,he,0x00800000|0x10000|0x80);send(id,0xD3,3,0x00080008)}
func combo(id,tab int,x,y,wi int){comboValues[id]=nil;comboSelection[id]=0;button(id,tab,"","","",x,y,wi,42)}
func choices(id int,items []string){i:=comboSelection[id];if i<0||i>=len(items){i=0};comboValues[id]=items;send(id,0x14E,H(i),0)}
func selected(id int)int{return int(send(id,0x147,0,0))}
func actions()[]string{return []string{tx("Mở ứng dụng","Open app","打开应用"),tx("Đóng ứng dụng","Close app","关闭应用"),tx("Tắt máy","Shut down","关机"),tx("Chế độ ngủ","Sleep","睡眠"),tx("Khởi động lại","Restart","重启")}}
func repeats()[]string{return []string{tx("Một lần","Once","一次"),tx("Hằng ngày","Daily","每天"),tx("Hằng tuần","Weekly","每周")}}
func apply(){for id,s:=range labels{if s[0]!=""&&id!=12&&id!=22{set(id,tr(s))}};choices(21,actions());choices(25,repeats());choices(41,[]string{"Tiếng Việt","English","简体中文"});choices(42,[]string{tx("Tối","Dark","深色"),tx("Sáng","Light","浅色"),tx("Hệ thống","System","系统")});send(41,0x14E,H(cfg.Lang),0);send(42,0x14E,H(cfg.Theme),0);if brush!=0{call(g,"DeleteObject",brush);call(g,"DeleteObject",editBrush)};brush=call(g,"CreateSolidBrush",bg());editBrush=call(g,"CreateSolidBrush",panel());styleTitle();updateAppPicker();redraw();refresh()}
func dark()bool{return cfg.Theme==0||cfg.Theme==2&&strings.TrimSpace(readTheme())!="0x1"}
func readTheme()string{c:=exec.Command("reg","query","HKCU\\Software\\Microsoft\\Windows\\CurrentVersion\\Themes\\Personalize","/v","AppsUseLightTheme");c.SysProcAttr=&syscall.SysProcAttr{HideWindow:true};b,_:=c.Output();s:=strings.Fields(string(b));if len(s)>0{return s[len(s)-1]};return "0x1"}
var themeDark=true
func bg()H{if themeDark{return rgb(16,13,27)};return rgb(246,243,251)}
func panel()H{if themeDark{return rgb(31,25,45)};return rgb(255,255,255)}
func fg()H{if themeDark{return rgb(245,241,255)};return rgb(35,27,51)}
func showTab(t int){activeTab=t;for id,h:=range controls{n:=tabs[id];v:=H(0);if n==t||n==-1{v=5};call(u,"ShowWindow",h,v)};syncEmpty();redraw();refresh()}
func setup(){
 call(cc,"InitCommonControls");font=makeFont(17,400);titleFont=makeFont(25,650);smallFont=makeFont(13,400);timerFont=makeFont(47,600);sectionFont=makeFont(17,600)
 label(1,-1,"Keep Screen On","Keep Screen On","Keep Screen On",78,19,350,32);send(1,0x30,titleFont,1)
 label(5,-1,"APPS SCHEDULE","APPS SCHEDULE","APPS SCHEDULE",80,52,330,20);send(5,0x30,smallFont,1)
 label(6,-1,"NATIVE  /  2.0","NATIVE  /  2.0","NATIVE  /  2.0",466,31,108,22);send(6,0x30,smallFont,1)
 button(2,-1,"Màn hình","Screen","屏幕",24,84,178,42);button(3,-1,"Lịch tác vụ","Schedules","计划",211,84,178,42);button(4,-1,"Cài đặt","Settings","设置",398,84,178,42)
 label(10,0,"Chưa bật giữ sáng","Screen awake is off","亮屏已关闭",42,159,516,24);center(10)
 label(11,0,"00:00:00","00:00:00","00:00:00",42,188,516,61);center(11);send(11,0x30,timerFont,1)
 label(53,0,"Thời gian còn lại","Time remaining","剩余时间",42,257,516,21);center(53);send(53,0x30,smallFont,1)
 button(52,0,"","","",48,291,504,9);call(u,"EnableWindow",controls[52],0)
 label(54,0,"Giữ màn hình sáng trong","Keep screen on for","保持屏幕亮起",24,339,552,24)
 for i,n:=range []int{15,30,60,120}{button(100+i,0,fmt.Sprint(n)+" phút",fmt.Sprint(n)+" min",fmt.Sprint(n)+" 分钟",24+i*140,369,132,42)}
 button(104,0,"∞  Không giới hạn","∞  Unlimited","∞  无限制",24,422,552,42)
 label(13,0,"Tùy chỉnh (phút)","Custom (minutes)","自定义（分钟）",24,486,165,30);edit(12,0,"60",196,480,111,40);centerEdit(12)
 button(14,0,"−","−","−",316,480,65,40);button(15,0,"+","＋","＋",390,480,65,40);button(16,0,"+15","+15","+15",464,480,112,40)
 button(17,0,"Bắt đầu","Start","开始",24,541,270,49);button(18,0,"Dừng","Stop","停止",304,541,272,49)
 label(19,0,"Đóng cửa sổ để chạy nền.","Close window to run in background.","关闭窗口后后台运行。",24,609,550,25);send(19,0x30,smallFont,1)
 label(20,1,"Tạo lịch mới","New schedule","新建计划",40,151,520,25);send(20,0x30,sectionFont,1)
 label(55,1,"Tác vụ","Action","任务",40,183,250,20);send(55,0x30,smallFont,1)
 label(56,1,"Ứng dụng","Application","应用",301,183,259,20);send(56,0x30,smallFont,1)
 combo(21,1,40,205,250);button(23,1,"Chọn ứng dụng","Select app","选择应用",301,205,259,42)
 label(24,1,"Chưa chọn ứng dụng","No application selected","未选择应用",40,252,520,20);send(24,0x30,smallFont,1)
 label(26,1,"Ngày giờ (YYYY-MM-DD HH:MM)","Date & time (YYYY-MM-DD HH:MM)","日期时间 (YYYY-MM-DD HH:MM)",40,279,250,20);send(26,0x30,smallFont,1)
 label(57,1,"Lặp lại","Repeat","重复",301,279,259,20);send(57,0x30,smallFont,1)
 control(22,1,"EDIT",[3]string{},52,312,226,25,0x10000|0x80);set(22,time.Now().Add(time.Hour).Format("2006-01-02 15:04"));send(22,0xD3,3,0x00030003)
 combo(25,1,301,302,259);button(27,1,"Thêm lịch","Add schedule","添加计划",40,354,520,40)
 label(28,1,"Lịch sắp tới","Upcoming","即将执行",40,420,350,24);send(28,0x30,sectionFont,1)
 button(30,1,"Xóa lịch đã chọn","Delete selected","删除所选",394,415,166,32)
 control(29,1,"LISTBOX",[3]string{},40,454,520,70,0x200000|1|0x10000|0x150|0x100)
 label(58,1,"Chưa có lịch tác vụ","No upcoming tasks","暂无计划",40,465,520,26);center(58);send(58,0x30,smallFont,1)
 label(31,1,"Nhật ký","History","记录",40,558,520,24);send(31,0x30,sectionFont,1)
 control(32,1,"LISTBOX",[3]string{},40,588,520,47,0x200000|0x150|0x100)
 label(59,1,"Chưa có hoạt động","No activity yet","暂无记录",40,598,520,26);center(59);send(59,0x30,smallFont,1)
 label(60,2,"Cá nhân hóa","Personalization","个性化",40,151,520,26);send(60,0x30,sectionFont,1)
 label(40,2,"Ngôn ngữ / Language","Language","语言",40,188,520,22);send(40,0x30,smallFont,1);combo(41,2,40,212,520)
 label(44,2,"Giao diện","Appearance","外观",40,270,520,22);send(44,0x30,smallFont,1);combo(42,2,40,294,520)
 label(61,2,"Chạy nền","Background","后台运行",40,380,520,26);send(61,0x30,sectionFont,1)
 button(43,2,"Khởi động khi đăng nhập","Launch at login","登录时启动",40,419,520,48)
 label(45,2,"Cấu hình lưu trên máy. Lịch cần ứng dụng chạy nền.","Settings stay local. Schedules require the app running.","设置保存在本机，计划需要程序运行。",40,480,520,44);send(45,0x30,smallFont,1)
 label(62,2,"Keep Screen On  •  MIT License","Keep Screen On  •  MIT License","Keep Screen On  •  MIT License",40,559,520,24);send(62,0x30,smallFont,1)
 label(50,-1,"","","",24,653,385,28);button(51,-1,"Hủy tác vụ","Cancel action","取消任务",420,644,156,38)
 themeDark=dark();apply();showTab(0)
}
func keep(n int){stop();active=true;begin=time.Now();if n>0{end=begin.Add(time.Duration(n)*time.Minute)};if call(k,"SetThreadExecutionState",0x80000003)==0{active=false;message("SetThreadExecutionState failed")};refresh()}
func stop(){call(k,"SetThreadExecutionState",0x80000000);active=false;end=time.Time{};refresh()}
func refresh(){if controls[10]==0{return};s:=tx("Chưa bật giữ sáng","Screen awake is off","亮屏已关闭");clock:="00:00:00";if active{s=tx("● Đang giữ màn hình sáng","● Keeping screen on","● 正在保持亮屏");if end.IsZero(){clock="∞"}else{d:=int(time.Until(end).Seconds());if d<0{d=0};clock=fmt.Sprintf("%02d:%02d:%02d",d/3600,d/60%60,d%60)}};set(10,s);set(11,clock);v:=H(0);if active{v=100;if !end.IsZero(){frac:=100*time.Until(end).Seconds()/end.Sub(begin).Seconds();if frac<0{frac=0};if frac>100{frac=100};v=H(frac)}};if progressValue!=v{progressValue=v;call(u,"InvalidateRect",controls[52],0,0)};call(u,"EnableWindow",controls[18],map[bool]H{true:1,false:0}[active]);if pending!=nil{set(50,actions()[pending.Action]+" • "+fmt.Sprint(int(time.Until(pendingUntil).Seconds()))+"s");call(u,"ShowWindow",controls[51],5)}else{set(50,"");call(u,"ShowWindow",controls[51],0)}}
func lists(){send(29,0x184,0,0);for _,t:=range cfg.Tasks{send(29,0x180,0,w(t.At.Format("2006-01-02 15:04")+" · "+actions()[t.Action]+" · "+filepath.Base(t.Path)))};send(32,0x184,0,0);for _,s:=range cfg.History{send(32,0x180,0,w(s))};syncEmpty()}
func log(t Task,s string){cfg.History=append([]string{time.Now().Format("01-02 15:04")+" · "+actions()[t.Action]+" · "+s},cfg.History...);if len(cfg.History)>100{cfg.History=cfg.History[:100]};save();lists()}
func message(s string){call(u,"MessageBoxW",hwnd,w(s),w("Keep Screen On"),0x40)}
func chooseApp(){b:=make([]uint16,4096);filter:=append(append(syscall.StringToUTF16("Applications (*.exe)"),syscall.StringToUTF16("*.exe")...),0);o:=OpenFile{Owner:hwnd,Filter:ptr(&filter[0]),File:ptr(&b[0]),MaxFile:uint32(len(b)),Flags:0x1000|0x800|0x80000};o.Size=uint32(unsafe.Sizeof(o));if call(cd,"GetOpenFileNameW",ptr(&o))!=0{appPath=syscall.UTF16ToString(b);set(24,appPath)}}
func run(t Task){var c *exec.Cmd;switch t.Action{case 0:c=exec.Command(t.Path);c.Dir=filepath.Dir(t.Path);case 1:c=exec.Command("powershell.exe","-NoProfile","-NonInteractive","-Command","$p=$env:KSO_TARGET; Get-Process | Where-Object { try { $_.Path -eq $p } catch { $false } } | ForEach-Object { if ($_.MainWindowHandle -ne 0) { [void]$_.CloseMainWindow() } }");c.Env=append(os.Environ(),"KSO_TARGET="+t.Path);case 2:c=exec.Command("shutdown.exe","/s","/t","0");case 3:c=exec.Command("powershell.exe","-NoProfile","-NonInteractive","-Command","Add-Type -AssemblyName System.Windows.Forms; if(-not [System.Windows.Forms.Application]::SetSuspendState([System.Windows.Forms.PowerState]::Suspend,$false,$false)){exit 1}");case 4:c=exec.Command("shutdown.exe","/r","/t","0")};if t.Action>=2{stop()};if t.Action!=0{c.SysProcAttr=&syscall.SysProcAttr{HideWindow:true}};if e:=c.Start();e!=nil{log(t,"Error: "+e.Error());return};go c.Wait();log(t,tx("Đã gửi yêu cầu","Requested","已发送请求"))}
func tick(){now:=time.Now();if active&&!end.IsZero()&&!now.Before(end){stop()};if pending!=nil&&!now.Before(pendingUntil){t:=*pending;pending=nil;run(t)};if pending==nil{for i,t:=range cfg.Tasks{if !now.Before(t.At){n:=next(t,now);if n.IsZero(){cfg.Tasks=append(cfg.Tasks[:i],cfg.Tasks[i+1:]...)}else{cfg.Tasks[i].At=n};save();lists();if now.Sub(t.At)>time.Minute{log(t,tx("Quá giờ","Missed","已错过"))}else if t.Action==0{run(t)}else{pending=&t;pendingUntil=now.Add(time.Minute);show();showTab(1)};break}}};refresh()}
func show(){call(u,"ShowWindow",hwnd,5);call(u,"SetForegroundWindow",hwnd)}
func cancel(){if pending!=nil{t:=*pending;pending=nil;log(t,tx("Đã hủy","Cancelled","已取消"));refresh()}}
func login(){p,_:=os.Executable();key:="HKCU\\Software\\Microsoft\\Windows\\CurrentVersion\\Run";var c *exec.Cmd;if cfg.Login{c=exec.Command("reg","add",key,"/v","KeepScreenOn","/t","REG_SZ","/d","\""+p+"\"","/f")}else{c=exec.Command("reg","delete",key,"/v","KeepScreenOn","/f")};c.SysProcAttr=&syscall.SysProcAttr{HideWindow:true};if e:=c.Run();e!=nil&&cfg.Login{cfg.Login=false;message(e.Error())};save()}
func command(id int,code int){if _,ok:=comboValues[id];ok&&code==0{chooseCombo(id);return};switch id{case 2,3,4:showTab(id-2);case 100,101,102,103:unlimited=false;set(12,strconv.Itoa([]int{15,30,60,120}[id-100]));case 104:unlimited=true;set(12,"∞");case 12:if code==0x300&&get(12)!="∞"{unlimited=false};case 14,15,16:n,_:=strconv.Atoi(get(12));n+=map[int]int{14:-1,15:1,16:15}[id];if n<1{n=1};if n>10080{n=10080};unlimited=false;set(12,strconv.Itoa(n));case 17:if unlimited{keep(0)}else{n,e:=strconv.Atoi(get(12));if e!=nil||n<1||n>10080{message("1–10080 minutes");return};keep(n)};case 18:stop();case 21:if code==1{updateAppPicker()};case 23:chooseApp();case 27:at,e:=time.ParseInLocation("2006-01-02 15:04",get(22),time.Local);t:=Task{ID:fmt.Sprint(time.Now().UnixNano()),Action:selected(21),Repeat:selected(25),At:at,Path:appPath};if e!=nil||valid(t,time.Now())!=nil||len(cfg.Tasks)>=200{message(tx("Kiểm tra ngày giờ và ứng dụng","Check date/time and app","检查日期和应用"));return};if t.Action>=2{t.Path=""};cfg.Tasks=append(cfg.Tasks,t);save();lists();case 30:i:=selectedList();if i>=0&&i<len(cfg.Tasks){cfg.Tasks=append(cfg.Tasks[:i],cfg.Tasks[i+1:]...);save();lists()};case 41:if code==1{n:=selected(41);if n>=0&&n<=2{cfg.Lang=n;save();apply();lists()}};case 42:if code==1{n:=selected(42);if n>=0&&n<=2{cfg.Theme=n;themeDark=dark();save();apply()}};case 43:cfg.Login=!cfg.Login;login();redraw();case 51:cancel();case 201:show();case 202:keep(0);case 203:stop();case 204:cancel();case 205:quitting=true;call(u,"DestroyWindow",hwnd)}}
func selectedList()int{return int(send(29,0x188,0,0))}
func tray(add bool){n:=Notify{Wnd:hwnd,ID:1,Flags:7,Callback:0x8001,Icon:icon};n.Size=uint32(unsafe.Sizeof(n));copy(n.Tip[:],syscall.StringToUTF16("Keep Screen On - Apps Schedule"));op:=H(0);if !add{op=2};call(sh,"Shell_NotifyIconW",op,ptr(&n))}
func trayMenu(){m:=call(u,"CreatePopupMenu");for i,s:=range []string{tx("Mở cửa sổ","Open window","打开窗口"),tx("Giữ sáng không giới hạn","Keep on indefinitely","无限亮屏"),tx("Dừng","Stop","停止"),tx("Hủy tác vụ","Cancel pending","取消任务"),tx("Thoát","Quit","退出")}{call(u,"AppendMenuW",m,0,H(201+i),w(s))};var p Point;call(u,"GetCursorPos",ptr(&p));call(u,"SetForegroundWindow",hwnd);call(u,"TrackPopupMenu",m,2,H(p.X),H(p.Y),0,hwnd,0);call(u,"DestroyMenu",m)}
func wnd(h H,m uint32,a,b H)H{switch m{case 0x111:command(int(a&0xffff),int(a>>16&0xffff));if id:=int(a&0xffff);id>=100&&id<=104||id==12||id==14||id==15||id==16{invalidateChoices()};return 0;case 0x2B:if b!=0{drawItem((*DrawItem)(unsafe.Pointer(b)));return 1};case 0x2C:if b!=0{measure((*MeasureItem)(unsafe.Pointer(b)));return 1};case 0x113:tick();return 0;case 0x10:if !quitting{call(u,"ShowWindow",h,0);return 0};case 2:tray(false);stop();save();call(u,"PostQuitMessage",0);return 0;case 0x8001:if b==0x205{trayMenu()}else if b==0x202||b==0x203{show()};return 0;case 0x138:return staticColor(a,b);case 0x133,0x134:call(g,"SetTextColor",a,fg());call(g,"SetBkColor",a,panel());return editBrush;case 0x14:if brush!=0{paintBackground(a,h);return 1}};return call(u,"DefWindowProcW",h,H(m),a,b)}
func main(){runtime.LockOSThread();load();instance=call(k,"GetModuleHandleW",0);mutex:=call(k,"CreateMutexW",0,0,w("Local\\KeepScreenOnNative"));if mutex!=0&&call(k,"GetLastError")==183{return};icon=call(u,"LoadIconW",instance,1);if icon==0{icon=call(u,"LoadIconW",0,32512)};cls:=w("KeepScreenOnNative");wc:=WC{Proc:syscall.NewCallback(wnd),Instance:instance,Icon:icon,Small:icon,Cursor:call(u,"LoadCursorW",0,32512),Class:cls};wc.Size=uint32(unsafe.Sizeof(wc));call(u,"RegisterClassExW",ptr(&wc));hwnd=call(u,"CreateWindowExW",0,cls,w("Keep Screen On – Apps Schedule"),0x00CA0000,120,80,620,765,0,0,instance,0);if hwnd==0{return};setup();lists();tray(true);show();call(u,"SetTimer",hwnd,1,1000,0);var m Msg;for int32(call(u,"GetMessageW",ptr(&m),0,0,0))>0{call(u,"TranslateMessage",ptr(&m));call(u,"DispatchMessageW",ptr(&m))}}
