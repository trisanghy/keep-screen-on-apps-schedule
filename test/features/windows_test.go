//go:build windows
package main
import("testing";"time";"runtime";"strings";"os";"path/filepath";"encoding/json";"unsafe";"syscall")
var commands [][]string
func recordPower(a []string){commands=append(commands,append([]string{},a...))}
func TestNativeFeatures(t *testing.T){
 runtime.LockOSThread();defer runtime.UnlockOSThread()
 t.Setenv("APPDATA",t.TempDir())
 cfg=Config{Lang:1};active=false;pending=nil;commands=nil
 instance=call(k,"GetModuleHandleW",0);icon=call(u,"LoadIconW",0,32512)
 cls:=w("KSOFeatureHarness")
 wc:=WC{Proc:syscall.NewCallback(wnd),Instance:instance,Icon:icon,Cursor:call(u,"LoadCursorW",0,32512),Class:cls};wc.Size=uint32(unsafe.Sizeof(wc))
 if call(u,"RegisterClassExW",ptr(&wc))==0{t.Fatal("register window")}
 hwnd=call(u,"CreateWindowExW",0,cls,w("Feature tests"),0x00CF0000,10,10,790,780,0,0,instance,0)
 if hwnd==0{t.Fatal("create window")};setup();show();defer func(){quitting=true;call(u,"DestroyWindow",hwnd)}()
 check:=func(name string,ok bool){t.Helper();if !ok{t.Fatal(name)};t.Log("PASS "+name)}
 set(12,"188");command(17,0);check("keyboard custom duration and actual SetThreadExecutionState",active&&end.Sub(begin)==188*time.Minute)
 command(18,0);check("stop releases active state",!active&&end.IsZero())
 for i,n:=range []int{15,30,60,120}{command(100+i,0);check("instant preset",active&&!unlimited&&end.Sub(begin)==time.Duration(n)*time.Minute)}
 command(104,0);check("instant unlimited",active&&unlimited&&end.IsZero())
 command(100,0);check("switch to timed preset",active&&!unlimited&&end.Sub(begin)==15*time.Minute&&get(12)=="15")
 command(18,0);command(16,0);check("custom increment does not start",get(12)=="30"&&!active)
 command(17,0);check("custom Start still works",active&&end.Sub(begin)==30*time.Minute);stop()
 keep(1);end=time.Now().Add(-time.Second);tick();check("timer expiry",!active)
 showTab(1);check("schedule tab",activeTab==1&&call(u,"IsWindowVisible",controls[27])!=0&&call(u,"IsWindowVisible",controls[17])==0)
 showTab(2);check("settings tab",activeTab==2&&call(u,"IsWindowVisible",controls[41])!=0)
 for i:=0;i<3;i++{send(41,0x14E,H(i),0);command(41,1);check("language "+string(rune('0'+i)),cfg.Lang==i&&get(17)==tx("Bắt đầu","Start","开始"))}
 send(41,0x14E,1,0);command(41,1)
 for i:=0;i<3;i++{send(42,0x14E,H(i),0);command(42,1);check("theme "+string(rune('0'+i)),cfg.Theme==i)}
 send(42,0x14E,0,0);command(42,1)
 showTab(1);send(21,0x14E,2,0);send(25,0x14E,0,0);set(22,time.Now().Add(time.Hour).Format("2006-01-02 15:04"));command(27,0);check("add schedule from controls",len(cfg.Tasks)==1)
 send(29,0x186,0,0);command(68,0);check("edit selection",editingID==cfg.Tasks[0].ID);oldID:=editingID;send(25,0x14E,1,0);set(22,time.Now().Add(2*time.Hour).Format("2006-01-02 15:04"));command(27,0);check("save edited schedule",len(cfg.Tasks)==1&&cfg.Tasks[0].ID==oldID&&cfg.Tasks[0].Repeat==1&&editingID=="");send(29,0x186,0,0);command(30,0);check("delete selected schedule",len(cfg.Tasks)==0);send(25,0x14E,0,0)
 for _,a:=range []int{2,3,4}{
  cfg.Tasks=[]Task{{ID:"cancel",Action:a,At:time.Now().Add(time.Minute)}};tick()
  check("power warning "+actions()[a],pending!=nil&&pending.Action==a&&time.Until(pendingUntil)>58*time.Second&&pendingUntil.Equal(cfg.Tasks[0].At))
  n:=len(commands);cancel();check("cancel "+actions()[a],pending==nil&&len(commands)==n)
  cfg.Tasks=[]Task{{ID:"execute",Action:a,At:time.Now().Add(30*time.Second)}};keep(0);tick();due:=cfg.Tasks[0].At;tickAt(due.Add(-time.Millisecond));check("no early execution",len(commands)==n);tickAt(due)
  check("dispatch "+actions()[a],len(commands)==n+1&&pending==nil&&!active&&len(cfg.Tasks)==0)
  s:=strings.ToLower(strings.Join(commands[len(commands)-1]," "))
  switch a{case 2:check("shutdown command",strings.Contains(s,"shutdown.exe /s /t 0"));case 3:check("sleep command",strings.Contains(s,"setsuspendstate")&&strings.Contains(s,"::suspend"));case 4:check("restart command",strings.Contains(s,"shutdown.exe /r /t 0"))}
 }
 cfg.Tasks=[]Task{{ID:"early",Action:2,At:time.Now().Add(90*time.Second)}};due:=cfg.Tasks[0].At;n0:=len(commands);tickAt(due.Add(-61*time.Second));check("no warning before 60 seconds",pending==nil&&len(commands)==n0);tickAt(due.Add(-60*time.Second));check("warning exactly 60 seconds early",pending!=nil&&pendingUntil.Equal(due)&&len(commands)==n0);tickAt(due);check("execute exactly at deadline",pending==nil&&len(commands)==n0+1)
 cfg.Tasks=[]Task{{ID:"late",Action:2,At:time.Now().Add(-2*time.Minute)}};n:=len(commands);tick();check("missed task",len(commands)==n&&pending==nil&&len(cfg.Tasks)==0)
 for _,repeat:=range []int{1,2}{at:=time.Now().Add(30*time.Second);cfg.Tasks=[]Task{{ID:"repeat",Action:2,At:at,Repeat:repeat}};tick();cancel();check("recurrence",len(cfg.Tasks)==1&&cfg.Tasks[0].At.After(at));cfg.Tasks=nil}
 cfg.Lang=1;cfg.Theme=1;save();b,e:=os.ReadFile(filepath.Join(os.Getenv("APPDATA"),"KeepScreenOnNative","settings.json"));var restored Config
 check("persist settings and history",e==nil&&json.Unmarshal(b,&restored)==nil&&restored.Lang==1&&restored.Theme==1&&len(restored.History)>0)
 // Registry and actual login/session restart are intentionally not performed here.
 t.Log("POWER COMMANDS INTERCEPTED BEFORE OS EXECUTION")
}
