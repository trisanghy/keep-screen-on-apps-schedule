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
type Config struct{Lang,Theme int;VietnameseDefaultV1 bool;HideAfterStart bool;HideDefaultV1 bool;Tasks []Task;History []string;Login bool;SortMode,Accent,Zoom int;NotifyResults bool;Stats TaskStats}
var cfg=Config{};var hwnd,instance,icon,brush,editBrush,font H;var controls=map[int]H{};var labels=map[int][3]string{};var tabs=map[int]int{};var activeTab=0;var active bool;var end,begin time.Time;var pending *Task;var pendingUntil time.Time;var manualPending *Task;var manualUntil time.Time;var appPath string;var quitting bool;var unlimited bool;var editingID string;var selectedScheduleID string;var displayedScheduleIDs []string;var rebuildingSchedules bool
func tr(v [3]string)string{return v[cfg.Lang]}
func tx(a,b,c string)string{return tr([3]string{a,b,c})}
func file()string{p,_:=os.UserConfigDir();return filepath.Join(p,"KeepScreenOnNative","settings.json")}
func save(){cfg.VietnameseDefaultV1=true;p:=file();os.MkdirAll(filepath.Dir(p),0700);b,_:=json.MarshalIndent(cfg,"","  ");os.WriteFile(p,b,0600)}
func load(){b,e:=os.ReadFile(file());migrated:=false;if e==nil{if json.Unmarshal(b,&cfg)==nil&&!cfg.VietnameseDefaultV1{if cfg.Lang==1{cfg.Lang=0};cfg.VietnameseDefaultV1=true;migrated=true};if !cfg.HideDefaultV1{cfg.HideAfterStart=true;cfg.HideDefaultV1=true;migrated=true}};validTasks:=cfg.Tasks[:0];for _,t:=range cfg.Tasks{if t.Action>=0&&t.Action<=4&&t.Repeat>=0&&t.Repeat<=2{validTasks=append(validTasks,t)}};cfg.Tasks=validTasks;if cfg.Lang<0||cfg.Lang>2{cfg.Lang=0};if cfg.Theme<0||cfg.Theme>2{cfg.Theme=0};sanitizePreferences(&cfg);if migrated{save()}}
func set(id int,s string){if controls[id]!=0&&get(id)!=s{call(u,"SetWindowTextW",controls[id],w(s));if id==10||id==11||id==53{call(u,"InvalidateRect",controls[id],0,0)}}}
func get(id int)string{h:=controls[id];n:=call(u,"GetWindowTextLengthW",h);b:=make([]uint16,n+1);call(u,"GetWindowTextW",h,H(unsafe.Pointer(&b[0])),n+1);return syscall.UTF16ToString(b)}
func send(id int,m,a,b H)H{if v,ok:=comboValues[id];ok{if m==0x14E{if int(a)>=0&&int(a)<len(v){comboSelection[id]=int(a);set(id,v[int(a)]);return a};return ^H(0)};if m==0x147{return H(comboSelection[id])}};return call(u,"SendMessageW",controls[id],m,a,b)}
func control(id,tab int,cls string,label [3]string,x,y,wi,he int,style H){h:=call(u,"CreateWindowExW",0,w(cls),w(tr(label)),0x40000000|0x10000000|style,H(scale(int32(x))),H(scale(int32(y))),H(scale(int32(wi))),H(scale(int32(he))),hwnd,H(id),instance,0);controls[id]=h;labels[id]=label;tabs[id]=tab;controlRects[id]=Rect{int32(x),int32(y),int32(x+wi),int32(y+he)};call(u,"SendMessageW",h,0x30,font,1)}
func button(id,tab int,a,b,c string,x,y,wi,he int){control(id,tab,"BUTTON",[3]string{a,b,c},x,y,wi,he,0x10000|0xB)}
func label(id,tab int,a,b,c string,x,y,wi,he int){control(id,tab,"STATIC",[3]string{a,b,c},x,y,wi,he,0)}
func edit(id,tab int,s string,x,y,wi,he int){control(id,tab,"EDIT",[3]string{s,s,s},x,y,wi,he,0x00800000|0x10000|0x80);send(id,0xD3,3,0x00080008)}
func combo(id,tab int,x,y,wi int){comboValues[id]=nil;comboSelection[id]=0;button(id,tab,"","","",x,y,wi,42)}
func choices(id int,items []string){i:=comboSelection[id];if i<0||i>=len(items){i=0};comboValues[id]=items;send(id,0x14E,H(i),0)}
func selected(id int)int{return int(send(id,0x147,0,0))}
func actions()[]string{return []string{tx("Mở ứng dụng","Open app","打开应用"),tx("Đóng ứng dụng","Close app","关闭应用"),tx("Tắt máy","Shut down","关机"),tx("Chế độ ngủ","Sleep","睡眠"),tx("Khởi động lại","Restart","重启")}}
func repeats()[]string{return []string{tx("Một lần","Once","一次"),tx("Hằng ngày","Daily","每天"),tx("Hằng tuần","Weekly","每周")}}
func apply(){for id,s:=range labels{if s[0]!=""&&id!=12&&id!=22{set(id,tr(s))}};choices(21,actions());choices(25,repeats());choices(41,[]string{"Tiếng Việt","English","简体中文"});choices(42,[]string{tx("Tối","Dark","深色"),tx("Sáng","Light","浅色"),tx("Hệ thống","System","系统")});send(41,0x14E,H(cfg.Lang),0);send(42,0x14E,H(cfg.Theme),0);if brush!=0{call(g,"DeleteObject",brush);call(g,"DeleteObject",editBrush)};brush=call(g,"CreateSolidBrush",bg());editBrush=call(g,"CreateSolidBrush",panel());styleTitle();updateAppPicker();editState();redraw();refresh()}
func dark()bool{return cfg.Theme==0||cfg.Theme==2&&strings.TrimSpace(readTheme())!="0x1"}
func readTheme()string{c:=exec.Command("reg","query","HKCU\\Software\\Microsoft\\Windows\\CurrentVersion\\Themes\\Personalize","/v","AppsUseLightTheme");c.SysProcAttr=&syscall.SysProcAttr{HideWindow:true};b,_:=c.Output();s:=strings.Fields(string(b));if len(s)>0{return s[len(s)-1]};return "0x1"}
var themeDark=true
func bg()H{if themeDark{return rgb(17,19,23)};return rgb(246,247,249)}
func panel()H{if themeDark{return rgb(24,27,33)};return rgb(255,255,255)}
func fg()H{if themeDark{return rgb(242,244,248)};return rgb(22,25,32)}
func showTab(t int){if t<0||t>4{return};if t==activeTab{return};startTransition();beginUI();defer endUI();activeTab=t;updateAppPicker();editState();layoutFrame();syncTabVisibility();refresh();redraw()}
func setup(){
 call(cc,"InitCommonControls");font=makeFont(16,500);titleFont=makeFont(25,700);smallFont=makeFont(13,400);timerFont=makeFont(62,700);sectionFont=makeFont(18,650)
 label(1,-1,"Keep Screen On","Keep Screen On","Keep Screen On",86,18,460,34);send(1,0x30,titleFont,1)
 label(5,-1,"A P P S   S C H E D U L E","A P P S   S C H E D U L E","A P P S   S C H E D U L E",88,52,380,20);send(5,0x30,smallFont,1)
 label(6,-1,"NATIVE  /  2.0.2","NATIVE  /  2.0.2","NATIVE  /  2.0.2",445,32,145,22);send(6,0x30,smallFont,1)
 button(80,-1,"","","",610,18,44,38);button(81,-1,"","","",656,18,44,38);button(82,-1,"","","",702,18,44,38);call(u,"SetWindowTextW",controls[80],w("Minimize"));call(u,"SetWindowTextW",controls[81],w("Maximize / Restore"));call(u,"SetWindowTextW",controls[82],w("Close"))
 button(2,-1,"Màn hình","Screen","屏幕",28,84,234,44);button(3,-1,"Lịch tác vụ","Schedules","计划任务",269,84,234,44);button(4,-1,"Cài đặt","Settings","设置",510,84,234,44)
 control(10,0,"STATIC",[3]string{"Chưa bật giữ sáng","Screen awake is off","亮屏已关闭"},42,169,688,32,0xD)
 control(11,0,"STATIC",[3]string{"00:00:00","00:00:00","00:00:00"},42,207,688,84,0xD)
 control(53,0,"STATIC",[3]string{"Thời gian còn lại","Time remaining","剩余时间"},42,292,688,24,0xD)
 button(52,0,"","","",51,329,670,8);call(u,"EnableWindow",controls[52],0)
 label(54,0,"Chọn thời gian nhanh","Quick presets","快捷预设",24,373,726,26);send(54,0x30,sectionFont,1)
 for i,n:=range []int{15,30,60,120}{button(100+i,0,fmt.Sprint(n)+" phút",fmt.Sprint(n)+" min",fmt.Sprint(n)+" 分钟",24+i*147,406,139,48)}
 button(104,0,"Vô hạn","Unlimited","无限制",612,406,137,48)
 label(13,0,"Tùy chỉnh","Custom time","自定义",24,490,205,30);send(13,0x30,sectionFont,1)
 control(12,0,"EDIT",[3]string{},305,491,93,28,0x10000|0x81);set(12,"60")
 label(63,0,"phút","min","分钟",400,496,50,22);send(63,0x30,smallFont,1)
 button(14,0,"−","−","−",466,480,72,48);button(15,0,"+","＋","＋",546,480,72,48);button(16,0,"+15","+15","+15",626,480,123,48)
 button(17,0,"Bắt đầu","Start","开始",24,551,357,54);button(18,0,"Dừng","Stop","停止",391,551,358,54)
 label(19,0,"Chạy nền • Điều khiển nhanh từ khay hệ thống.","Runs in the background • Quick control from system tray.","后台运行 • 通过系统托盘快速控制。",24,677,725,24);center(19);send(19,0x30,smallFont,1)
 label(20,1,"Tạo lịch mới","New schedule","新建计划",42,151,680,25);send(20,0x30,sectionFont,1)
 label(55,1,"Hẹn giờ ứng dụng hoặc tác vụ nguồn.","Schedule an app or power action.","安排应用或电源任务。",42,179,680,20);send(55,0x30,smallFont,1)
 combo(21,1,42,205,130)
 for i:=0;i<5;i++{button(110+i,1,"","","",42+i*139,207,131,48)}
 button(23,1,"Chọn app","Select app","选择应用",42,267,170,40)
 label(24,1,"Chưa chọn ứng dụng","No application selected","未选择应用",228,277,452,23);send(24,0x30,smallFont,1)
 button(64,1,"×","×","×",688,267,36,40)
 label(26,1,"Ngày giờ (YYYY-MM-DD HH:MM)","Date & time (YYYY-MM-DD HH:MM)","日期时间 (YYYY-MM-DD HH:MM)",42,316,420,20);send(26,0x30,smallFont,1)
 label(57,1,"Lặp lại","Repeat","重复",492,316,232,20);send(57,0x30,smallFont,1)
 control(22,1,"EDIT",[3]string{},56,350,403,25,0x10000|0x80);set(22,time.Now().Add(time.Hour).Format("2006-01-02 15:04"));send(22,0xD3,3,0x00030003)
 combo(25,1,492,340,232)
 label(65,1,"Cảnh báo trước giờ hẹn 60 giây; thực thi đúng giờ.","Warning starts 60 seconds before the scheduled time.","提前60秒提醒，到时立即执行。",42,389,682,20);send(65,0x30,smallFont,1)
 button(27,1,"Thêm lịch","Add schedule","添加计划",42,416,682,42)
 button(66,1,"Hủy sửa","Cancel edit","取消编辑",42,416,146,42)
 label(28,1,"Lịch sắp tới","Upcoming","即将执行",42,488,310,25);send(28,0x30,sectionFont,1)
 label(67,1,"0","0","0",356,491,48,22);send(67,0x30,smallFont,1)
 button(68,1,"Chỉnh sửa","Edit","编辑",418,483,145,35);button(30,1,"Xóa","Delete","删除",572,483,152,35)
 control(29,1,"LISTBOX",[3]string{},42,526,682,59,1|0x10000|0x150|0x100)
 label(58,1,"Chưa có lịch tác vụ","No upcoming schedules","暂无计划",42,540,682,25);center(58);send(58,0x30,smallFont,1)
 label(31,1,"Nhật ký","History","记录",42,612,682,24);send(31,0x30,sectionFont,1)
 control(32,1,"LISTBOX",[3]string{},42,640,682,42,0x10000|0x150|0x100)
 label(59,1,"Chưa có hoạt động","No activity yet","暂无记录",42,650,682,24);center(59);send(59,0x30,smallFont,1)
 label(60,2,"Cá nhân hóa","Personalization","个性化",42,156,680,26);send(60,0x30,sectionFont,1)
 label(69,2,"Điều chỉnh theo sở thích của bạn.","Make the app yours.","自定义应用。",42,185,680,20);send(69,0x30,smallFont,1)
 label(40,2,"Ngôn ngữ","Language","语言",58,226,380,24);send(40,0x30,sectionFont,1)
 label(70,2,"Ngôn ngữ hiển thị của ứng dụng.","Choose the display language.","选择显示语言。",58,253,380,22);send(70,0x30,smallFont,1);combo(41,2,478,222,246)
 label(44,2,"Giao diện","Appearance","外观",58,304,380,24);send(44,0x30,sectionFont,1)
 label(71,2,"Sáng, tối hoặc theo hệ thống.","Light, dark, or match Windows.","浅色、深色或跟随系统。",58,331,380,22);send(71,0x30,smallFont,1);combo(42,2,478,300,246)
 label(61,2,"Chạy nền","Background behavior","后台运行",42,404,682,26);send(61,0x30,sectionFont,1)
 label(72,2,"Quản lý cách tiện ích hoạt động.","Manage background operation.","管理后台行为。",42,433,682,20);send(72,0x30,smallFont,1)
 button(43,2,"Khởi động khi đăng nhập","Launch at login","登录时启动",42,466,682,49)
 button(46,2,"Ẩn khi giữ sáng nhanh","Hide on quick keep-awake","快速亮屏时隐藏",42,522,682,42);label(73,2,"Tự mở ứng dụng khi đăng nhập Windows.","Open automatically when you log in.","登录 Windows 时自动启动。",58,568,650,22);send(73,0x30,smallFont,1)
 label(45,2,"Cấu hình chỉ lưu trên máy. Lịch cần ứng dụng tiếp tục chạy nền.","Settings stay on your PC. Schedules require the app to keep running.","设置仅保存在本机，任务需要应用保持后台运行。",42,589,682,42);send(45,0x30,smallFont,1)
 button(62,2,"Credits & ứng dụng","Credits & Apps","关于与应用",250,657,272,32)
 label(50,-1,"","","",24,701,535,25);button(51,-1,"Hủy tác vụ","Cancel action","取消任务",572,692,177,39)
 setupPicker();setupDashboard();setupDiagnostics();setupPowerEditor();setupScrolls();themeDark=dark();apply();activeTab=-1;showTab(0);integrateFrame();layoutFrame()
}
func keep(n int){stop();active=true;begin=time.Now();if n>0{end=begin.Add(time.Duration(n)*time.Minute)};if call(k,"SetThreadExecutionState",0x80000003)==0{active=false;debugTrace("SetThreadExecutionState failed");message("SetThreadExecutionState failed")}else if n>0&&cfg.HideAfterStart&&os.Getenv("KSO_VISUAL_DIR")==""&&os.Getenv("KSO_TEST_CONFIG")==""{call(u,"ShowWindow",hwnd,0)};refresh()}
func stop(){call(k,"SetThreadExecutionState",0x80000000);active=false;end=time.Time{};refresh()}
func refresh(){if controls[10]==0{return};s:=tx("Chưa bật giữ sáng","Screen awake is off","亮屏已关闭");clock:="00:00:00";if active{s=tx("● Đang giữ màn hình sáng","● Keeping screen on","● 正在保持亮屏");if end.IsZero(){clock="∞"}else{d:=int(time.Until(end).Seconds());if d<0{d=0};clock=fmt.Sprintf("%02d:%02d:%02d",d/3600,d/60%60,d%60)}};set(10,s);set(11,clock);v:=H(0);if active{v=100;if !end.IsZero(){frac:=100*time.Until(end).Seconds()/end.Sub(begin).Seconds();if frac<0{frac=0};if frac>100{frac=100};v=H(frac)}};if progressValue!=v{progressValue=v;call(u,"InvalidateRect",controls[52],0,0)};setEnabled(18,active);refreshDashboard(clock);refreshPower(false);if pickerLoading&&activeTab==3{call(u,"InvalidateRect",controls[311],0,0)};if pending!=nil{set(50,actions()[pending.Action]+func()string{if pending.Path!=""{return " · "+filepath.Base(pending.Path)};return ""}()+" • "+fmt.Sprint(int((time.Until(pendingUntil)+time.Second-1)/time.Second))+"s");setVisible(51,true)}else{set(50,"");setVisible(51,false)}}
func lists(){beginUI();defer endUI();
 rebuildScheduleList()
 if editingID!=""{found:=false;for _,t:=range cfg.Tasks{if t.ID==editingID{found=true;break}};if !found{editingID=""}}
 replaceHistoryRows();syncEmpty();refreshScrolls();editState();call(u,"InvalidateRect",controls[29],0,0);redraw()
}
func rebuildScheduleList(){
 pruneMarked();if rebuildingSchedules{return};beginUI();defer endUI();rebuildingSchedules=true
 resume:=suspendList(29);defer resume();send(29,0x184,0,0);displayedScheduleIDs=nil;selectedRow:=-1
 for _,t:=range sortedTasks(cfg.Tasks,cfg.SortMode){if !scheduleMatches(t,scheduleQuery()){continue};row:=len(displayedScheduleIDs);displayedScheduleIDs=append(displayedScheduleIDs,t.ID);send(29,0x180,0,w(scheduleDescription(t)));if t.ID==selectedScheduleID{selectedRow=row}}
 if selectedRow<0&&len(displayedScheduleIDs)>0{selectedRow=0}
 if selectedRow>=0{selectedScheduleID=displayedScheduleIDs[selectedRow];send(29,0x186,H(selectedRow),0)}else{selectedScheduleID=""}
 rebuildingSchedules=false
 count:=fmt.Sprint(len(cfg.Tasks));if len(displayedScheduleIDs)!=len(cfg.Tasks){count=fmt.Sprintf("%d/%d",len(displayedScheduleIDs),len(cfg.Tasks))};set(67,count)
 empty:=tx("Chưa có lịch tác vụ","No upcoming schedules","暂无计划");if len(cfg.Tasks)>0&&len(displayedScheduleIDs)==0{empty=tx("Không tìm thấy lịch phù hợp","No matching schedules","没有匹配的计划")};set(58,empty)
 syncEmpty();refreshScrolls();call(u,"InvalidateRect",controls[29],0,0);redraw()
}
func log(t Task,s string){debugTrace("task "+actions()[t.Action]+" "+filepath.Base(t.Path)+" — "+s);recordResult(s);cfg.History=append([]string{time.Now().Format("01-02 15:04")+" · "+actions()[t.Action]+func()string{if t.Path!=""{return " · "+filepath.Base(t.Path)};return ""}()+" · "+s},cfg.History...);if len(cfg.History)>100{cfg.History=cfg.History[:100]};save();lists();notifyResult(t,s)}
func message(s string){call(u,"MessageBoxW",hwnd,w(s),w("Keep Screen On"),0x40)}
func browseApp()bool{b:=make([]uint16,4096);filter:=append(append(syscall.StringToUTF16("Applications (*.exe)"),syscall.StringToUTF16("*.exe")...),0);o:=OpenFile{Owner:hwnd,Filter:ptr(&filter[0]),File:ptr(&b[0]),MaxFile:uint32(len(b)),Flags:0x1000|0x800|0x80000};o.Size=uint32(unsafe.Sizeof(o));if call(cd,"GetOpenFileNameW",ptr(&o))!=0{appPath=syscall.UTF16ToString(b);set(24,appPath);return true};return false}
func run(t Task){var c *exec.Cmd;switch t.Action{case 0:c=exec.Command(t.Path);c.Dir=filepath.Dir(t.Path);case 1:c=exec.Command("powershell.exe","-NoProfile","-NonInteractive","-Command","$p=$env:KSO_TARGET; Get-Process | Where-Object { try { $_.Path -eq $p } catch { $false } } | ForEach-Object { if ($_.MainWindowHandle -ne 0) { [void]$_.CloseMainWindow() } }");c.Env=append(os.Environ(),"KSO_TARGET="+t.Path);case 2:c=exec.Command("shutdown.exe","/s","/t","0");case 3:c=exec.Command("powershell.exe","-NoProfile","-NonInteractive","-Command","Add-Type -AssemblyName System.Windows.Forms; if(-not [System.Windows.Forms.Application]::SetSuspendState([System.Windows.Forms.PowerState]::Suspend,$false,$false)){exit 1}");case 4:c=exec.Command("shutdown.exe","/r","/t","0")};if t.Action>=2{stop()};if t.Action!=0{c.SysProcAttr=&syscall.SysProcAttr{HideWindow:true}};if e:=c.Start();e!=nil{log(t,"Error: "+e.Error());return};go func(){e:=c.Wait();if t.Action!=0&&e!=nil{select{case processErrors<-processError{t,e.Error()}:call(u,"PostMessageW",hwnd,0x8003,0,0);default:}}}();log(t,tx("Đã gửi yêu cầu","Requested","已发送请求"))}
func tick(){tickAt(time.Now())}
func consumeOccurrence(id string,at,now time.Time)bool{for i,t:=range cfg.Tasks{if t.ID==id&&t.At.Equal(at){n:=next(t,now);if n.IsZero(){cfg.Tasks=append(cfg.Tasks[:i],cfg.Tasks[i+1:]...)}else{cfg.Tasks[i].At=n};save();lists();return true}};return false}
func tickAt(now time.Time){
 if active&&!end.IsZero()&&!now.Before(end){stop()}
 for _,t:=range append([]Task(nil),cfg.Tasks...){if now.Before(t.At){continue};if !consumeOccurrence(t.ID,t.At,now){continue};debugTrace(fmt.Sprintf("deadline %s action=%d dispatchLag=%dms",t.At.Format(time.RFC3339),t.Action,now.Sub(t.At).Milliseconds()));if now.Sub(t.At)>time.Minute{log(t,tx("Quá giờ","Missed","已错过"))}else{run(t)}}
 if manualPending!=nil&&!now.Before(manualUntil){t:=*manualPending;manualPending=nil;run(t)}
 updateWarning(now,true);refresh()
}
func updateWarning(now time.Time,reveal bool){
 previous:=pending;previousUntil:=pendingUntil;pending=nil;pendingUntil=time.Time{}
 if manualPending!=nil{t:=*manualPending;pending=&t;pendingUntil=manualUntil}
 for _,t:=range cfg.Tasks{if t.Action==0||!now.Before(t.At)||t.At.Sub(now)>time.Minute{continue};if pending==nil||t.At.Before(pendingUntil){a:=t;pending=&a;pendingUntil=t.At}}
 if reveal&&pending!=nil&&(previous==nil||previous.ID!=pending.ID||!previousUntil.Equal(pendingUntil)){show();showTab(1)}
}
func show(){call(u,"ShowWindow",hwnd,5);call(u,"SetForegroundWindow",hwnd)}
func cancel(){if pending==nil{return};t:=*pending;at:=pendingUntil;if manualPending!=nil&&manualPending.ID==t.ID&&manualUntil.Equal(at){manualPending=nil}else{consumeOccurrence(t.ID,t.At,at)};pending=nil;log(t,tx("Đã hủy","Cancelled","已取消"));updateWarning(time.Now(),false);refresh()}
func login(){p,_:=os.Executable();key:="HKCU\\Software\\Microsoft\\Windows\\CurrentVersion\\Run";var c *exec.Cmd;if cfg.Login{c=exec.Command("reg","add",key,"/v","KeepScreenOn","/t","REG_SZ","/d","\""+p+"\"","/f")}else{c=exec.Command("reg","delete",key,"/v","KeepScreenOn","/f")};c.SysProcAttr=&syscall.SysProcAttr{HideWindow:true};if e:=c.Run();e!=nil&&cfg.Login{cfg.Login=false;message(e.Error())};save()}
func command(id int,code int){if _,ok:=comboValues[id];ok&&code==0{chooseCombo(id);return};switch id{case 80:call(u,"ShowWindow",hwnd,6);case 81:if call(u,"IsZoomed",hwnd)!=0{call(u,"ShowWindow",hwnd,9)}else{call(u,"ShowWindow",hwnd,3)};layoutFrame();redraw();case 82:call(u,"SendMessageW",hwnd,0x10,0,0);case 2,3,4:showTab(id-2);case 100,101,102,103:n:=[]int{15,30,60,120}[id-100];unlimited=false;set(12,strconv.Itoa(n));keep(n);case 104:unlimited=true;set(12,"∞");keep(0);case 12:if code==0x300&&get(12)!="∞"{unlimited=false};case 14,15,16:n,_:=strconv.Atoi(get(12));n+=map[int]int{14:-1,15:1,16:15}[id];if n<1{n=1};if n>10080{n=10080};unlimited=false;set(12,strconv.Itoa(n));case 17:if unlimited{keep(0)}else{n,e:=strconv.Atoi(get(12));if e!=nil||n<1||n>10080{message("1–10080 minutes");return};keep(n)};case 18:stop();case 21:if code==1{updateAppPicker()};case 23:chooseApp();case 301:if code==0x300{filterApps()};case 303:pickerRunning=false;filterApps();case 304:pickerRunning=true;filterApps();case 305:acceptApp();case 306:if browseApp(){updateAppPicker();showTab(1)};case 307:showTab(1);case 308:loadApps(true);case 302:if code==2{acceptApp()}else if code==1{pickerSelection()};case 64:appPath="";updateAppPicker();case 62:ecosystemMenu();case 110,111,112,113,114:send(21,0x14E,H(id-110),0);updateAppPicker();case 357:openPowerEditor();case 368:applyPowerEditor();case 369:reloadPowerEditor();case 370:showTab(0);case 364,365,366,367:powerPreset(id);case 351:copyDebug();case 356:toggleScheduleForm();case 348:manageSchedulesMenu();case 349:settingsMenu();case 345:if code==0x300&&!suppressScheduleSearch{rebuildScheduleList()};case 346:if active{stop()}else{keep(60)};case 347:set(345,"");call(u,"SetFocus",controls[345]);case 340:runSelectedNow();case 341:if call(u,"MessageBoxW",hwnd,w(tx("Xóa toàn bộ nhật ký?","Clear all history?","清空记录？")),w("Keep Screen On"),0x24)==6{cfg.History=nil;save();lists();redraw()};case 68:beginEdit();case 66:editingID="";editState();redraw();case 27:at,e:=time.ParseInLocation("2006-01-02 15:04",get(22),time.Local);t:=Task{ID:fmt.Sprint(time.Now().UnixNano()),Action:selected(21),Repeat:selected(25),At:at,Path:appPath};if e!=nil||valid(t,time.Now())!=nil||(editingID==""&&len(cfg.Tasks)>=200){message(tx("Kiểm tra ngày giờ và ứng dụng","Check date/time and app","检查日期和应用"));return};if t.Action>=2{t.Path=""};if editingID!=""{found:=false;for i,a:=range cfg.Tasks{if a.ID==editingID{t.ID=a.ID;cfg.Tasks[i]=t;found=true;break}};if !found{editingID="";editState();message(tx("Lịch không còn tồn tại","Schedule no longer exists","计划已不存在"));return};editingID=""}else{cfg.Tasks=append(cfg.Tasks,t)};selectedScheduleID=t.ID;if scheduleQuery()!=""&&!scheduleMatches(t,scheduleQuery()){suppressScheduleSearch=true;set(345,"");suppressScheduleSearch=false};save();lists();updateWarning(time.Now(),false);refresh();redraw();case 30:if len(markedSchedules)>0{deleteMarked();return};i:=selectedList();if i>=0&&i<len(cfg.Tasks){if cfg.Tasks[i].ID==editingID{editingID=""};cfg.Tasks=append(cfg.Tasks[:i],cfg.Tasks[i+1:]...);selectedScheduleID="";if len(cfg.Tasks)>0{if i>=len(cfg.Tasks){i=len(cfg.Tasks)-1};selectedScheduleID=cfg.Tasks[i].ID};save();lists();updateWarning(time.Now(),false);refresh();redraw()}else{updateScheduleSelection()};case 29:if !rebuildingSchedules{updateScheduleSelection();if code==2{beginEdit()}};case 41:if code==1{n:=selected(41);if n>=0&&n<=2{cfg.Lang=n;save();apply();lists()}};case 42:if code==1{n:=selected(42);if n>=0&&n<=2{cfg.Theme=n;themeDark=dark();save();apply()}};case 43:cfg.Login=!cfg.Login;login();call(u,"InvalidateRect",controls[43],0,0);case 46:cfg.HideAfterStart=!cfg.HideAfterStart;save();call(u,"InvalidateRect",controls[46],0,0);case 51:cancel();case 201:show();case 202:keep(0);case 203:stop();case 204:cancel();case 205:quitting=true;call(u,"DestroyWindow",hwnd)}}
func selectedList()int{row:=int(send(29,0x188,0,0));if row<0||row>=len(displayedScheduleIDs){return -1};id:=displayedScheduleIDs[row];for i,t:=range cfg.Tasks{if t.ID==id{return i}};return -1}
func updateScheduleSelection(){if rebuildingSchedules||controls[29]==0{return};i:=selectedList();if i>=0{selectedScheduleID=cfg.Tasks[i].ID}else{selectedScheduleID=""};for _,id:=range []int{30,68,340}{setEnabled(id,i>=0||id==30&&len(markedSchedules)>0);call(u,"InvalidateRect",controls[id],0,0)};call(u,"InvalidateRect",controls[29],0,0)}

func tray(add bool){n:=Notify{Wnd:hwnd,ID:1,Flags:7,Callback:0x8001,Icon:icon};n.Size=uint32(unsafe.Sizeof(n));copy(n.Tip[:],syscall.StringToUTF16("Keep Screen On - Apps Schedule"));op:=H(0);if !add{op=2};call(sh,"Shell_NotifyIconW",op,ptr(&n))}
func trayMenu(){m:=call(u,"CreatePopupMenu");for i,s:=range []string{tx("Mở cửa sổ","Open window","打开窗口"),tx("Giữ sáng không giới hạn","Keep on indefinitely","无限亮屏"),tx("Dừng","Stop","停止"),tx("Hủy tác vụ","Cancel pending","取消任务"),tx("Thoát","Quit","退出")}{call(u,"AppendMenuW",m,0,H(201+i),w(s))};var p Point;call(u,"GetCursorPos",ptr(&p));call(u,"SetForegroundWindow",hwnd);call(u,"TrackPopupMenu",m,2,H(p.X),H(p.Y),0,hwnd,0);call(u,"DestroyMenu",m)}
func wnd(h H,m uint32,a,b H)H{switch m{case 0x83:if a!=0&&b!=0&&call(u,"IsZoomed",h)!=0{var mi monitorInfo;mi.Size=uint32(unsafe.Sizeof(mi));mon:=call(u,"MonitorFromWindow",h,2);if call(u,"GetMonitorInfoW",mon,ptr(&mi))!=0{*(*Rect)(unsafe.Pointer(b))=mi.Work}};return 0;case 0x84:return frameHit(h,b);case 0x02E0:if hwnd!=0&&b!=0{updateDPI(int32(a&0xffff),*(*Rect)(unsafe.Pointer(b)))};return 0;case 0x03:finishTransition();case 0x05:finishTransition();if hwnd!=0&&controls[80]!=0&&a!=1{beginUI();layoutFrame();redraw();endUI()};case 0x24:if b!=0{mm:=(*minMaxInfo)(unsafe.Pointer(b));mm.MinTrack=Point{scale(790),scale(746)};if mm.MaxTrack.X<scale(1920){mm.MaxTrack.X=scale(1920)};if mm.MaxTrack.Y<scale(1080){mm.MaxTrack.Y=scale(1080)}};return 0;case 0x8002:consumeApps();return 0;case 0x8003:drainProcessErrors();return 0;case 0x218:if a==0xA||a==7||a==18{refreshPower(true)};case 0x111:command(int(a&0xffff),int(a>>16&0xffff));if id:=int(a&0xffff);id>=100&&id<=104||id==12||id==14||id==15||id==16{invalidateChoices()};return 0;case 0x2B:if b!=0{drawItem((*DrawItem)(unsafe.Pointer(b)));return 1};case 0x2C:if b!=0{measure((*MeasureItem)(unsafe.Pointer(b)));return 1};case 0x113:if a==3{advanceTransition();return 0};if a==2{if pickerLoading&&activeTab==3{call(u,"InvalidateRect",controls[311],0,0)};return 0};tick();return 0;case 0x10:finishTransition();if !quitting{call(u,"ShowWindow",h,0);return 0};case 2:finishTransition();tray(false);stop();save();call(u,"PostQuitMessage",0);return 0;case 0x8001:if b==0x205{trayMenu()}else if b==0x202||b==0x203{show()};return 0;case 0x138:return staticColor(a,b);case 0x133,0x134:call(g,"SetTextColor",a,fg());call(g,"SetBkColor",a,panel());return editBrush;case 0x14:return 1;case 0x0F:if brush!=0{paintWindow(h);return 0};case 0x318:if brush!=0&&a!=0{paintBackground(a,h);return 0}};return call(u,"DefWindowProcW",h,H(m),a,b)}
func main(){runtime.LockOSThread();enableDPI();load();instance=call(k,"GetModuleHandleW",0);mutex:=call(k,"CreateMutexW",0,0,w("Local\\KeepScreenOnNative"));if mutex!=0&&call(k,"GetLastError")==183{return};icon=call(u,"LoadIconW",instance,1);if icon==0{icon=call(u,"LoadIconW",0,32512)};cls:=w("KeepScreenOnNative");wc:=WC{Proc:syscall.NewCallback(wnd),Instance:instance,Icon:icon,Small:icon,Cursor:call(u,"LoadCursorW",0,32512),Class:cls};wc.Size=uint32(unsafe.Sizeof(wc));call(u,"RegisterClassExW",ptr(&wc));hwnd=call(u,"CreateWindowExW",0,cls,w("Keep Screen On – Apps Schedule"),0x02CF0000,120,80,H(scale(790)),H(scale(900)),0,0,instance,0);if hwnd==0{return};initWindowScale();setup();if cfg.Zoom!=0{applyZoom()};lists();tray(true);show();call(u,"SetTimer",hwnd,1,250,0);call(u,"SetTimer",hwnd,2,60,0);var m Msg;for int32(call(u,"GetMessageW",ptr(&m),0,0,0))>0{call(u,"TranslateMessage",ptr(&m));call(u,"DispatchMessageW",ptr(&m))}}


type ecosystemEntry struct { name, repo, mac, win string }
var ecosystemEntries=[]ecosystemEntry{
 {"Open Media Player","open-media-player","/bin/bash -c 'set -e; p=$(mktemp); trap \"rm -f \\\"$p\\\"\" EXIT; curl -fsSL https://raw.githubusercontent.com/trisanghy/open-media-player/main/open-media-player/install-mac-stable.sh -o \"$p\"; /bin/bash \"$p\"'","powershell.exe -NoProfile -Command \"& ([scriptblock]::Create((Invoke-WebRequest -UseBasicParsing 'https://raw.githubusercontent.com/trisanghy/open-media-player/main/open-media-player/install-windows-stable.ps1').Content))\""},
 {"Open IPTV Pro","open-iptv-pro","/bin/bash -c 'set -e; p=$(mktemp); trap \"rm -f \\\"$p\\\"\" EXIT; curl -fsSL https://raw.githubusercontent.com/trisanghy/open-iptv-pro/main/scripts/install-mac-stable.sh -o \"$p\"; /bin/bash \"$p\" electron'","powershell.exe -NoProfile -Command \"& ([scriptblock]::Create((Invoke-WebRequest -UseBasicParsing 'https://raw.githubusercontent.com/trisanghy/open-iptv-pro/main/scripts/install-windows-stable.ps1').Content)) -Edition electron\""},
 {"Keep Screen On","keep-screen-on-apps-schedule","/bin/bash -c 'set -e; p=$(mktemp); trap \"rm -f \\\"$p\\\"\" EXIT; curl -fsSL https://raw.githubusercontent.com/trisanghy/keep-screen-on-apps-schedule/main/scripts/INSTALL_MAC_STABLE.sh -o \"$p\"; /bin/bash \"$p\"'","powershell.exe -NoProfile -Command \"& ([scriptblock]::Create((Invoke-WebRequest -UseBasicParsing 'https://raw.githubusercontent.com/trisanghy/keep-screen-on-apps-schedule/main/scripts/INSTALL_WINDOWS_STABLE.ps1').Content))\""},
 {"UE BOOM Control","ue-boom-control","/bin/bash -c 'set -e; p=$(mktemp); trap \"rm -f \\\"$p\\\"\" EXIT; curl -fsSL https://raw.githubusercontent.com/trisanghy/ue-boom-control/main/ue-boom-control/scripts/install-mac-stable.sh -o \"$p\"; /bin/bash \"$p\"'",""},
 {"Open Clipboard Pro","open-clipboard-pro","/bin/bash -c 'set -e; p=$(mktemp); trap \"rm -f \\\"$p\\\"\" EXIT; curl -fsSL https://raw.githubusercontent.com/trisanghy/open-clipboard-pro/main/install/macos.sh -o \"$p\"; /bin/bash \"$p\" --stable'","powershell.exe -NoProfile -Command \"& ([scriptblock]::Create((Invoke-WebRequest -UseBasicParsing 'https://raw.githubusercontent.com/trisanghy/open-clipboard-pro/main/install/windows.ps1').Content))\""},
}
func ecosystemCopy(command string)bool{
 if command==""{return false}
 b,err:=syscall.UTF16FromString(command);if err!=nil{return false}
 size:=uintptr(len(b)*2)
 mem:=call(k,"GlobalAlloc",2,size);if mem==0{return false}
 p:=call(k,"GlobalLock",mem);if p==0{call(k,"GlobalFree",mem);return false}
 copy(unsafe.Slice((*uint16)(unsafe.Pointer(p)),len(b)),b);call(k,"GlobalUnlock",mem)
 if call(u,"OpenClipboard",hwnd)==0{call(k,"GlobalFree",mem);return false}
 defer call(u,"CloseClipboard")
 if call(u,"EmptyClipboard")==0||call(u,"SetClipboardData",13,mem)==0{call(k,"GlobalFree",mem);return false}
 return true
}
func ecosystemMenu(){
 m:=call(u,"CreatePopupMenu");if m==0{return};defer call(u,"DestroyMenu",m)
 call(u,"AppendMenuW",m,1,0,w("Developed by Trisanghy"))
 call(u,"AppendMenuW",m,0,1900,w("MIT License"));call(u,"AppendMenuW",m,0,1952,w("Pull Requests (PR)"));call(u,"AppendMenuW",m,0,1953,w(tx("Kiểm tra cập nhật","Check for updates","检查更新")))
 call(u,"AppendMenuW",m,0,1950,w("GitHub"))
 call(u,"AppendMenuW",m,0,1951,w(tx("Trang chủ","Homepage","主页")))
 for i,a:=range ecosystemEntries{
  sub:=call(u,"CreatePopupMenu");if sub==0{continue}
  for j,c:=range []string{a.mac,a.win}{
   platform:=[]string{"macOS","Windows"}[j]
   flags:=H(0);label:=platform+" · "+tx("Sao chép lệnh Stable","Copy Stable command","复制稳定版安装命令")
   if c==""{flags=1;label=platform+" · "+tx("Chưa phát hành","Not released","尚未发布")}
   call(u,"AppendMenuW",sub,flags,H(1901+i*5+j),w(label))
  }
  call(u,"AppendMenuW",sub,0,H(1903+i*5),w("GitHub Releases"))
  call(u,"AppendMenuW",sub,0,H(1904+i*5),w("GitHub"))
  call(u,"AppendMenuW",sub,0,H(1905+i*5),w(tx("Trang chủ","Homepage","主页")))
  call(u,"AppendMenuW",m,0x10,sub,w(a.name))
 }
 var r Rect;call(u,"GetWindowRect",controls[62],ptr(&r))
 id:=int(call(u,"TrackPopupMenu",m,0x100|0x80|2,H(r.Left),H(r.Bottom+3),0,hwnd,0))
 if id==1900{call(sh,"ShellExecuteW",hwnd,w("open"),w("https://github.com/trisanghy/keep-screen-on-apps-schedule/blob/main/LICENSE"),0,0,1);return}
 if id==1950||id==1951{url:="https://github.com/trisanghy";if id==1951{url="https://trisanghy.github.io/"};call(sh,"ShellExecuteW",hwnd,w("open"),w(url),0,0,1);return}
 if id==1952||id==1953{base:="https://github.com/trisanghy/keep-screen-on-apps-schedule";url:=base+"/pulls";if id==1953{url=base+"/releases/latest"};call(sh,"ShellExecuteW",hwnd,w("open"),w(url),0,0,1);return}
 if id<1901||id>=1926{return}
 a:=ecosystemEntries[(id-1901)/5];j:=(id-1901)%5
 if j==2{call(sh,"ShellExecuteW",hwnd,w("open"),w("https://github.com/trisanghy/"+a.repo+"/releases"),0,0,1);return}
 if j==3||j==4{url:="https://github.com/trisanghy/"+a.repo;if j==4{homes:=map[string]string{"open-media-player":"/#du-an","open-iptv-pro":"/projects/open-iptv-pro/","keep-screen-on-apps-schedule":"/projects/open-awake/","ue-boom-control":"/ue/","open-clipboard-pro":"/projects/open-clipboard-pro/"};url="https://trisanghy.github.io"+homes[a.repo]};call(sh,"ShellExecuteW",hwnd,w("open"),w(url),0,0,1);return}
 if ecosystemCopy([]string{a.mac,a.win}[j]){if j==0{message(tx("Đã sao chép. Trên máy Mac: mở Terminal bằng Command + Space, chuyển lệnh sang Mac, dán bằng Command + V, nhấn Return và làm theo thông báo.","Copied. On your Mac, open Terminal with Command + Space, transfer the command, paste with Command + V, press Return and follow prompts.","已复制。在 Mac 上打开终端，粘贴命令后按回车并按提示操作。"))}else{message(tx("Đã sao chép. Mở Start, tìm Windows PowerShell, dán bằng Ctrl + V, nhấn Enter và làm theo thông báo.","Copied. Open Start, search for Windows PowerShell, paste with Ctrl + V, press Enter and follow prompts.","已复制。打开 Windows PowerShell，粘贴命令后按回车并按提示操作。"))}}else{message(tx("Không sao chép được","Copy failed","复制失败"))}
}
