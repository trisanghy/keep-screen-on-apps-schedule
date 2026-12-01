//go:build windows
package main
import("testing";"runtime";"time";"os";"os/exec";"path/filepath";"fmt";"strings";"syscall";"unsafe";"image";"image/png";"encoding/json")
var visualCommands [][]string
var visualMessage string
type bitmapHeader struct{Size uint32;Width,Height int32;Planes,BitCount uint16;Compression,SizeImage uint32;XPels,YPels int32;ClrUsed,ClrImportant uint32}
func TestVisualFeatures(t *testing.T){
 runtime.LockOSThread();defer runtime.UnlockOSThread()
 t.Setenv("APPDATA",t.TempDir())
 out:=os.Getenv("KSO_VISUAL_DIR");fixture:=os.Getenv("KSO_VISUAL_FIXTURE")
 if out==""||fixture==""{t.Fatal("test paths missing")}
 if err:=os.MkdirAll(out,0700);err!=nil{t.Fatal(err)}
 cfg=Config{Lang:0};instance=call(k,"GetModuleHandleW",0)
 // Never substitute the generic Windows icon in documentation captures.
 icon=call(u,"LoadIconW",instance,1)
 if source:=os.Getenv("KSO_VISUAL_ICON_EXE");source!=""{
  var large H
  count,_,_:=syscall.NewLazyDLL("shell32.dll").NewProc("ExtractIconExW").Call(uintptr(w(source)),0,uintptr(ptr(&large)),0,1)
  if count==0||large==0{t.Fatal("Cannot extract the real release executable icon")}
  icon=large
  defer call(u,"DestroyIcon",large)
 }
 if icon==0{t.Fatal("Missing application icon resource; build resources or supply KSO_VISUAL_ICON_EXE")}
 cls:=syscall.StringToUTF16("KSOVisualHarness");wc:=WC{Proc:syscall.NewCallback(wnd),Instance:instance,Icon:icon,Cursor:call(u,"LoadCursorW",0,32512),Class:ptr(&cls[0])};wc.Size=uint32(unsafe.Sizeof(wc))
 if call(u,"RegisterClassExW",ptr(&wc))==0{t.Fatal("register window")}
 hwnd=call(u,"CreateWindowExW",0,ptr(&cls[0]),w("Keep Screen On – Apps Schedule | CI test"),0x02CF0000,10,10,790,900,0,0,instance,0)
 if hwnd==0{t.Fatal("create window")};setup();show();lists()
 defer func(){stop();quitting=true;call(u,"DestroyWindow",hwnd);exec.Command("reg","delete","HKCU\\Software\\Microsoft\\Windows\\CurrentVersion\\Run","/v","KeepScreenOnVisualTest","/f").Run()}()
 results:=[]map[string]string{}
 record:=func(name,status,detail string){results=append(results,map[string]string{"test":name,"result":status,"detail":detail});t.Log(status+" "+name+" "+detail);b,_:=json.MarshalIndent(results,"","  ");if err:=os.WriteFile(filepath.Join(out,"results.json"),b,0600);err!=nil{t.Fatal(err)}}
 check:=func(name string,ok bool){if ok{record(name,"PASS","")}else{record(name,"FAIL","");t.Fail()}}
 pump:=func(){var msg Msg;for call(u,"PeekMessageW",ptr(&msg),0,0,0,1)!=0{call(u,"TranslateMessage",ptr(&msg));call(u,"DispatchMessageW",ptr(&msg))}}
 shot:=func(name string){
  redraw();pump();time.Sleep(120*time.Millisecond);pump()
  var r Rect;if call(u,"GetWindowRect",hwnd,ptr(&r))==0{t.Error("GetWindowRect");return};width,height:=int(r.Right-r.Left),int(r.Bottom-r.Top)
  dc:=call(u,"GetDC",hwnd);mem:=call(g,"CreateCompatibleDC",dc);bm:=call(g,"CreateCompatibleBitmap",dc,H(width),H(height));old:=call(g,"SelectObject",mem,bm)
  ok:=call(u,"PrintWindow",hwnd,mem,2);call(g,"SelectObject",mem,old)
  pixels:=make([]byte,width*height*4);header:=bitmapHeader{Size:uint32(unsafe.Sizeof(bitmapHeader{})),Width:int32(width),Height:-int32(height),Planes:1,BitCount:32}
  n:=call(g,"GetDIBits",mem,bm,0,H(height),ptr(&pixels[0]),ptr(&header),0)
  call(g,"DeleteObject",bm);call(g,"DeleteDC",mem);call(u,"ReleaseDC",hwnd,dc)
  if ok==0||n!=H(height){t.Errorf("capture failed: %s",name);return}
  img:=image.NewRGBA(image.Rect(0,0,width,height));for i:=0;i<len(pixels);i+=4{img.Pix[i]=pixels[i+2];img.Pix[i+1]=pixels[i+1];img.Pix[i+2]=pixels[i];img.Pix[i+3]=255}
  f,e:=os.Create(filepath.Join(out,name+".png"));if e!=nil{t.Fatal(e)};e=png.Encode(f,img);f.Close();if e!=nil{t.Fatal(e)};t.Log("IMAGE "+name)
 }
 click:=func(id int){call(u,"SendMessageW",controls[id],0xF5,0,0);pump()}
 selectValue:=func(id,n int){send(id,0x14E,H(n),0);command(id,1);pump()}
 wait:=func(seconds int,cond func()bool)bool{until:=time.Now().Add(time.Duration(seconds)*time.Second);for time.Now().Before(until){pump();if cond(){return true};time.Sleep(200*time.Millisecond)};return cond()}
 exists:=func(p string)bool{_,e:=os.Stat(p);return e==nil}
 shot("01-idle");click(3);beforeRedraw:=fullRedraws;for i:=0;i<10;i++{click(110);click(111);click(112);click(113);click(114)};check("action buttons avoid full-window redraw",fullRedraws==beforeRedraw);click(110);shot("01-action-button-local-paint");click(2);check("power time parser",func()bool{a,e:=parsePowerTime("10");b,f:=parsePowerTime("45s");c,g:=parsePowerTime("0");_,bad:=parsePowerTime("-5");return a==600&&b==45&&c==0&&e==nil&&f==nil&&g==nil&&bad!=nil}());check("power rollback",func()bool{old:=[4]uint32{60,120,180,240};state:=old;err:=commitPowerValues(old,[4]uint32{300,360,420,480},func(i int,v uint32)error{if i==2{return fmt.Errorf("fixture failure")};state[i]=v;return nil},func()error{return nil});return err!=nil&&state==old}());click(357);check("power editor visible",activeTab==4&&call(u,"IsWindowVisible",controls[368])!=0);shot("01-power-editor");click(370);check("power rows populated",get(352)!=""&&get(353)!=""&&get(354)!="");check("power timeout formatting",timeoutText(0)==tx("Không bao giờ","Never","从不")&&strings.Contains(timeoutText(600),"10"));check("debug report version and power",strings.Contains(buildDebug(),appVersion)&&strings.Contains(buildDebug(),"Power AC/DC"));click(3);check("debug footer visible",call(u,"IsWindowVisible",controls[351])!=0&&actualRects[351].Top>=actualRects[32].Bottom);beforeHeight:=actualRects[29].Bottom-actualRects[29].Top;click(356);check("collapse form grows lists",scheduleFormCollapsed&&actualRects[29].Bottom-actualRects[29].Top>beforeHeight);shot("01-schedule-expanded-lists");click(356);check("restore schedule form",!scheduleFormCollapsed&&call(u,"IsWindowVisible",controls[27])!=0);click(2);check("360ms easing duration",transitionDuration==360*time.Millisecond&&transitionAlpha(0)==255&&transitionAlpha(180*time.Millisecond)>120&&transitionAlpha(360*time.Millisecond)==0);for i:=0;i<12;i++{click(3);click(4);click(2)};finishTransition();check("rapid tabs settle on screen",activeTab==0&&call(u,"IsWindowVisible",controls[10])!=0&&call(u,"IsWindowVisible",controls[20])==0&&uiDepth==0);moves:=uiMoves;click(2);check("unchanged tab does not move controls",uiMoves==moves);shot("01-after-rapid-tabs");check("SVG assets loaded",len(svgGeometry("monitor"))>0&&len(svgGeometry("close"))>0&&len(svgGeometry("settings"))>0);check("DPI scale 150 percent",func()bool{old:=uiDPI;uiDPI=144;ok:=scale(790)==1185&&scale(16)==24&&unscale(1185)==790;uiDPI=old;return ok}());check("integrated caption controls",controls[80]!=0&&controls[81]!=0&&controls[82]!=0);click(80);check("custom minimize",call(u,"IsIconic",hwnd)!=0);call(u,"ShowWindow",hwnd,9);pump();click(81);check("custom maximize",call(u,"IsZoomed",hwnd)!=0);shot("01-maximized");if wideLayout{check("maximized dashboard responsive",actualRects[2].Left<100&&panels["hero"].Right<panels["screenControls"].Left);click(3);shot("01-maximized-schedule");check("wide schedule and history split",panels["upcoming"].Right<panels["history"].Left);click(4);shot("01-maximized-settings");click(2)};click(81);check("custom restore",call(u,"IsZoomed",hwnd)==0);shot("01-restored");var originalRect Rect;call(u,"GetWindowRect",hwnd,ptr(&originalRect));call(u,"SetWindowPos",hwnd,0,10,10,H(scale(1440)),H(scale(900)),0x14);pump();layoutFrame();t.Logf("wide resize client %dx%d (dpi=%d)",frameW,frameH,uiDPI);check("wide layout explicit resize",wideLayout&&panels["hero"].Right<panels["screenControls"].Left);check("timer labels do not overlap",actualRects[11].Bottom<=actualRects[53].Top);shot("01-wide-screen");click(3);shot("01-wide-schedule");if wideLayout{check("wide search and quick controls visible",call(u,"IsWindowVisible",controls[345])!=0&&call(u,"IsWindowVisible",controls[346])!=0);click(346);check("quick keep 60 minutes",active&&!end.IsZero()&&time.Until(end)>59*time.Minute);click(346);check("quick keep stop",!active)};click(4);shot("01-wide-settings");click(2);call(u,"SetWindowPos",hwnd,0,H(originalRect.Left),H(originalRect.Top),H(originalRect.Right-originalRect.Left),H(originalRect.Bottom-originalRect.Top),0x14);pump();layoutFrame();click(82);check("custom close hides to tray",call(u,"IsWindowVisible",hwnd)==0);command(201,0);pump();shot("01-reopened")
 for i,n:=range []int{15,30,60,120}{click(100+i);click(17);check(fmt.Sprintf("preset %d",n),active&&end.Sub(begin)==time.Duration(n)*time.Minute);shot(fmt.Sprintf("02-preset-%d",n));click(18)}
 set(12,"188");click(17);check("custom 188 and native execution state",active&&end.Sub(begin)==188*time.Minute);shot("03-custom-188")
 first:=get(11);time.Sleep(1200*time.Millisecond);tick();check("countdown advances",first!=get(11));shot("04-countdown")
 click(18);check("stop",!active);shot("05-stopped")
 set(12,"60");click(14);click(15);click(16);check("minus plus plus15",get(12)=="75");shot("06-adjust")
 click(104);click(17);check("unlimited",active&&end.IsZero()&&get(11)=="∞");shot("07-unlimited");click(18)
 set(12,"0");visualMessage="";click(17);check("invalid duration",!active&&visualMessage!="");shot("08-invalid-duration");refresh()
 keep(1);end=time.Now().Add(-time.Second);tick();check("expiry",!active);shot("09-expired")
 click(3);shot("10-empty-schedule")
 appPath="";selectValue(21,0);set(22,time.Now().Add(time.Hour).Format("2006-01-02 15:04"));visualMessage="";click(27);check("missing app rejected",len(cfg.Tasks)==0&&visualMessage!="");shot("11-missing-app");refresh()
 pickerApps=normalizeApps([]AppEntry{{Name:"Schedule Fixture",Path:fixture,Running:true},{Name:"Duplicate",Path:fixture}});pickerLoaded=true;chooseApp();check("app picker native list",activeTab==3&&len(pickerFiltered)==1);shot("12-picker-list");pickerLoading=true;syncPickerLoading();shot("12-picker-loading");check("loading panel visible",call(u,"IsWindowVisible",controls[311])!=0&&call(u,"IsWindowVisible",controls[302])==0);pickerLoading=false;syncPickerLoading();pickerSelection();set(301,"nonexistent");check("app search no match",len(pickerFiltered)==0);shot("12-picker-search-empty");set(301,"fixture");check("app search match",len(pickerFiltered)==1);click(304);check("running apps filter",len(pickerFiltered)==1);shot("12-picker-running");click(305);check("picker selection",activeTab==1&&appPath==fixture);shot("12-app-selected");result:=scanApps();check("installed app discovery",result.Err==""&&len(result.Entries)>0);pickerApps=result.Entries;pickerLoaded=true;chooseApp();shot("12-picker-installed");click(307);appPath=fixture;updateAppPicker()
 selectValue(25,0);click(27);check("add open schedule",len(cfg.Tasks)==1&&cfg.Tasks[0].Action==0);shot("13-open-added")
 check("new schedule auto-selected",selectedList()==0&&selectedScheduleID==cfg.Tasks[0].ID);firstID:=cfg.Tasks[0].ID
 set(22,time.Now().Add(3*time.Hour).Format("2006-01-02 15:04"));click(27);check("second schedule selected automatically",len(cfg.Tasks)==2&&selectedList()==1&&selectedScheduleID==cfg.Tasks[1].ID);secondID:=cfg.Tasks[1].ID;shot("13-two-schedules");check("sort by time",!sortedTasks(cfg.Tasks,0)[1].At.Before(sortedTasks(cfg.Tasks,0)[0].At));backup,_:=json.Marshal(cfg);restoredBackup,backupErr:=decodeBackup(backup);check("JSON backup roundtrip",backupErr==nil&&len(restoredBackup.Tasks)==2);_,badBackup:=decodeBackup([]byte("{}"));check("invalid backup rejected",badBackup!=nil);check("run now button fits label",func()bool{dc:=call(u,"GetDC",hwnd);defer call(u,"ReleaseDC",hwnd,dc);q:=actualRects[340];return scale(q.Right-q.Left)>=textExtent(dc,get(340),font)+scale(43)}());check("schedule search accent folding",scheduleMatches(cfg.Tasks[0],"mo ung dung")&&scheduleMatches(cfg.Tasks[0],"fixture")&&!scheduleMatches(cfg.Tasks[0],"no-match-123"));set(345,"no-match-123");check("filtered empty schedule disables run",len(displayedScheduleIDs)==0&&selectedList()==-1&&call(u,"IsWindowEnabled",controls[340])==0);set(345,"fixture");check("filtered schedule IDs",len(displayedScheduleIDs)==2&&selectedList()>=0);set(345,"")
 clickRow:=func(row int){var q Rect;if send(29,0x198,H(row),ptr(&q))==^H(0){t.Fatal("cannot locate row")};x,y:=(q.Left+q.Right)/2,(q.Top+q.Bottom)/2;pos:=H(uint32(uint16(x))|uint32(uint16(y))<<16);call(u,"SendMessageW",controls[29],0x201,1,pos);call(u,"SendMessageW",controls[29],0x202,0,pos);pump()}
 clickRow(0);check("mouse selects first schedule",selectedList()==0&&selectedScheduleID==firstID);shot("13-first-selected")
 lists();check("selection survives list refresh",selectedList()==0&&selectedScheduleID==firstID)
 click(68);check("edit existing via button",editingID==firstID);shot("13-edit-form");selectValue(25,1);set(22,time.Now().Add(2*time.Hour).Format("2006-01-02 15:04"));click(27);check("save edited schedule without changing second",len(cfg.Tasks)==2&&cfg.Tasks[0].ID==firstID&&cfg.Tasks[0].Repeat==1&&cfg.Tasks[1].ID==secondID&&cfg.Tasks[1].Repeat==0&&editingID=="");shot("13-edit-saved")
 click(68);selectValue(25,2);click(66);check("cancel edit preserves schedule",cfg.Tasks[0].Repeat==1&&editingID=="");shot("13-edit-cancelled")
 clickRow(1);check("mouse selects second schedule",selectedList()==1&&selectedScheduleID==secondID);click(30);check("delete only selected second schedule",len(cfg.Tasks)==1&&cfg.Tasks[0].ID==firstID&&selectedList()==0);shot("14-delete-second");click(30);check("delete last schedule disables buttons",len(cfg.Tasks)==0&&selectedList()==-1&&call(u,"IsWindowEnabled",controls[30])==0&&call(u,"IsWindowEnabled",controls[68])==0);shot("14-deleted");oldHistory:=cfg.History;for i:=0;i<20;i++{cfg.History=append(cfg.History,fmt.Sprintf("History fixture %02d",i))};lists();check("history custom scrollbar visible",call(u,"IsWindowVisible",controls[331])!=0);call(u,"SendMessageW",controls[32],0x20A,H(uint32(0xff880000)),0);pump();top,_,_:=scrollInfo(32);check("history wheel scrolls",top>0);shot("14-history-scroll");cfg.History=oldHistory;lists();selectValue(25,0)
 selectValue(21,2);check("power picker disabled",call(u,"IsWindowEnabled",controls[23])==0);set(22,time.Now().Add(-time.Hour).Format("2006-01-02 15:04"));visualMessage="";click(27);check("past schedule rejected",len(cfg.Tasks)==0&&visualMessage!="");shot("15-past-date");refresh()
 // Actual open/close of dedicated fixture only. Accelerate warning deadline; release integration already checked 60s.
 selectValue(21,0);appPath=fixture;updateAppPicker();cfg.Tasks=[]Task{{ID:"open",Action:0,Path:fixture,At:time.Now().Add(time.Second)}};save();lists();shot("16-open-scheduled");time.Sleep(time.Second);tick()
 opened:=filepath.Join(filepath.Dir(fixture),"fixture-opened.txt");closed:=filepath.Join(filepath.Dir(fixture),"fixture-closed.txt")
 check("real fixture launch",wait(15,func()bool{return exists(opened)}));shot("17-open-result")
 cfg.Tasks=[]Task{{ID:"close",Action:1,Path:fixture,At:time.Now().Add(time.Minute)}};save();lists();selectValue(21,1);shot("18-close-scheduled");tick();check("close warning",pending!=nil&&pending.Action==1&&time.Until(pendingUntil)>57*time.Second);shot("19-close-warning")
 check("fixture stays running during warning",!exists(closed));tickAt(pendingUntil)
 check("real graceful close marker",wait(20,func()bool{return exists(closed)}));shot("20-close-result")
 for _,a:=range []int{2,3,4}{
  name:=[]string{"","","shutdown","sleep","restart"}[a];selectValue(21,a);set(22,time.Now().Add(time.Hour).Format("2006-01-02 15:04"));click(27);check(name+" add from form",len(cfg.Tasks)==1);shot("21-"+name+"-scheduled")
  cfg.Tasks[0].At=time.Now().Add(time.Minute);tick();check(name+" warning",pending!=nil&&pending.Action==a&&time.Until(pendingUntil)>57*time.Second);shot("22-"+name+"-warning")
  count:=len(visualCommands);click(51);check(name+" cancel",pending==nil&&len(visualCommands)==count);shot("23-"+name+"-cancelled")
  cfg.Tasks=[]Task{{ID:name,Action:a,At:time.Now().Add(time.Minute)}};keep(0);tick();tickAt(pendingUntil)
  ok:=len(visualCommands)==count+1&&!active&&pending==nil
  if ok{s:=strings.ToLower(strings.Join(visualCommands[len(visualCommands)-1]," "));switch a{case 2:ok=strings.Contains(s,"shutdown.exe /s /t 0");case 3:ok=strings.Contains(s,"setsuspendstate")&&strings.Contains(s,"::suspend");case 4:ok=strings.Contains(s,"shutdown.exe /r /t 0")}}
  check(name+" intercepted routing",ok);shot("24-"+name+"-intercepted")
 }
 for _,mode:=range []int{1,2}{selectValue(21,2);selectValue(25,mode);set(22,time.Now().Add(time.Hour).Format("2006-01-02 15:04"));click(27);cfg.Tasks[0].At=time.Now().Add(time.Minute);tick();due:=cfg.Tasks[0].At;cancel();check(fmt.Sprintf("repeat %d",mode),len(cfg.Tasks)==1&&cfg.Tasks[0].At.After(due));shot(fmt.Sprintf("25-repeat-%d",mode));cfg.Tasks=nil;lists()}
 cfg.Tasks=[]Task{{ID:"missed",Action:2,At:time.Now().Add(-2*time.Minute)}};n:=len(visualCommands);tick();check("missed",len(cfg.Tasks)==0&&pending==nil&&len(visualCommands)==n);shot("26-missed")
 click(4);for i:=0;i<3;i++{selectValue(41,i);check(fmt.Sprintf("language %d",i),cfg.Lang==i);shot(fmt.Sprintf("27-language-%d",i))}
 selectValue(41,0);for i:=0;i<3;i++{selectValue(42,i);check(fmt.Sprintf("theme %d",i),cfg.Theme==i);shot(fmt.Sprintf("28-theme-%d",i))}
 selectValue(42,1);click(2);shot("29-light-screen");click(3);shot("30-light-schedule")
 click(4);selectValue(42,0);click(43);key:="HKCU\\Software\\Microsoft\\Windows\\CurrentVersion\\Run";_,err:=exec.Command("reg","query",key,"/v","KeepScreenOnVisualTest").Output();check("login registry add isolated value",cfg.Login&&err==nil);shot("31-login-on")
 click(43);_,err=exec.Command("reg","query",key,"/v","KeepScreenOnVisualTest").Output();check("login registry remove",!cfg.Login&&err!=nil);shot("32-login-off")
 save();b,e:=os.ReadFile(file());var restored Config;check("persist configuration history",e==nil&&json.Unmarshal(b,&restored)==nil&&restored.Theme==0&&len(restored.History)>0)
 tray(true);command(202,0);check("tray start callback",active&&end.IsZero());click(2);shot("33-tray-start");command(203,0);check("tray stop callback",!active);call(u,"SendMessageW",hwnd,0x10,0,0);check("hide window",call(u,"IsWindowVisible",hwnd)==0);command(201,0);check("reopen tray callback",call(u,"IsWindowVisible",hwnd)!=0);shot("34-tray-reopen")
 record("physical sleep shutdown restart","NOT_TESTED","OS commands intercepted")
 record("actual monitor idle timeout","NOT_TESTED","Execution state API called; physical monitor not observed")
 record("login after reboot","NOT_TESTED","Isolated registry add and remove only")
 record("native file chooser and tray popup clicks","NOT_TESTED","Fixture path assigned; callbacks and UI controls exercised")

 record("invalid input dialog visual","NOT_TESTED","Test harness redirects modal text to footer to avoid blocking")
}
