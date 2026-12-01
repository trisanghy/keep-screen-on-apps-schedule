//go:build windows
package main
import("fmt";"strconv";"strings";"time";"unsafe")
var powerEditorPlan powerGUID
var powerEditorOld [4]uint32
var powerEditorReady bool
type powerSetting struct{group,setting *powerGUID;ac bool}
var powerSettings=[4]powerSetting{{&videoGroup,&videoIdle,false},{&videoGroup,&videoIdle,true},{&sleepGroup,&sleepIdle,false},{&sleepGroup,&sleepIdle,true}}
func activePlan()(powerGUID,error){var p H;code:=call(powr,"PowerGetActiveScheme",0,ptr(&p));if code!=0||p==0{return powerGUID{},fmt.Errorf("PowerGetActiveScheme: %d",code)};defer call(k,"LocalFree",p);return *(*powerGUID)(unsafe.Pointer(p)),nil}
func readPlanValues(plan *powerGUID)([4]uint32,error){var values [4]uint32;for i,s:=range powerSettings{fn:="PowerReadDCValueIndex";if s.ac{fn="PowerReadACValueIndex"};if code:=call(powr,fn,0,ptr(plan),ptr(s.group),ptr(s.setting),ptr(&values[i]));code!=0{return values,fmt.Errorf("%s (%d): %d",fn,i,code)}};return values,nil}
func writePlanValue(plan *powerGUID,index int,value uint32)error{s:=powerSettings[index];fn:="PowerWriteDCValueIndex";if s.ac{fn="PowerWriteACValueIndex"};if code:=call(powr,fn,0,ptr(plan),ptr(s.group),ptr(s.setting),H(value));code!=0{return fmt.Errorf("%s (%d): %d",fn,index,code)};return nil}
func activatePlan(plan *powerGUID)error{if code:=call(powr,"PowerSetActiveScheme",0,ptr(plan));code!=0{return fmt.Errorf("PowerSetActiveScheme: %d",code)};return nil}
// Restore all fields written by this operation if a later write or activation fails.
func commitPowerValues(old,new [4]uint32,write func(int,uint32)error,activate func()error)error{
 changed:=[]int{}
 rollback:=func(cause error)error{var failures []string;for i:=len(changed)-1;i>=0;i--{index:=changed[i];if e:=write(index,old[index]);e!=nil{failures=append(failures,e.Error())}};if len(changed)>0{if e:=activate();e!=nil{failures=append(failures,e.Error())}};if len(failures)>0{return fmt.Errorf("%v; rollback: %s",cause,strings.Join(failures,"; "))};return cause}
 for i,val:=range new{if old[i]==val{continue};if e:=write(i,val);e!=nil{return rollback(e)};changed=append(changed,i)}
 if len(changed)>0{if e:=activate();e!=nil{return rollback(e)}};return nil
}
func parsePowerTime(s string)(uint32,error){
 s=strings.ToLower(strings.TrimSpace(s));factor:=uint64(60);if strings.HasSuffix(s,"s"){factor=1;s=strings.TrimSpace(strings.TrimSuffix(s,"s"))}
 n,e:=strconv.ParseUint(s,10,32);if e!=nil||n>604800/factor{return 0,fmt.Errorf("0–10080 min / 0–604800 s")};return uint32(n*factor),nil
}
func powerField(v uint32)string{if v%60==0{return fmt.Sprint(v/60)};return fmt.Sprintf("%ds",v)}
func setupPowerEditor(){
 button(357,0,"Điều chỉnh","Edit","调整",600,625,108,35)
 label(358,4,"Thiết lập nguồn Windows","Windows power settings","Windows 电源设置",42,155,500,28);send(358,0x30,sectionFont,1)
 label(359,4,"Tự tắt màn hình và tự ngủ","Display and sleep timeouts","屏幕与睡眠超时",42,195,680,24)
 for _,id:=range []int{360,361,362,363}{control(id,4,"EDIT",[3]string{},42,250,130,28,0x10000|0x80);send(id,0xD3,3,0x00060006)}
 for _,id:=range []int{364,365,366,367}{button(id,4,"⌄","⌄","⌄",200,250,36,38)}
 button(368,4,"Áp dụng thiết lập","Apply settings","应用设置",42,450,300,42)
 button(369,4,"Đọc lại","Reload","重新读取",380,450,150,42)
 button(370,4,"Quay lại","Back","返回",540,450,150,42)
 label(371,4,"Nhập số phút (0 = Không bao giờ), hoặc giây với hậu tố s.","Minutes (0 = Never), or seconds with suffix s.","分钟（0 = 从不），或使用 s 表示秒。",42,400,680,24);send(371,0x30,smallFont,1)
 label(372,4,"","","",42,510,680,48);send(372,0x30,smallFont,1)
 label(373,4,"Tắt màn hình","Display off","关闭屏幕",42,290,150,25)
 label(374,4,"Sleep","Sleep","睡眠",42,350,150,25)
 label(375,4,"Dùng pin","On battery","使用电池",200,230,200,25)
 label(376,4,"Cắm sạc","Plugged in","接电",440,230,200,25)
}
func powerEditorRect(id int,p Rect)Rect{
 x,y:=p.Left+20,p.Top+20;w:=p.Right-p.Left-40;labelW:=w*28/100;column:=(w-labelW-12)/2
 switch id{
 case 358:return box(x,y,w,28)
 case 359:return box(x,y+38,w,25)
 case 375,376:return box(x+labelW+int32(id-375)*(column+12),y+80,column,26)
 case 373,374:return box(x,y+121+int32(id-373)*64,labelW-8,28)
 case 360,361,362,363:i:=int32(id-360);return box(x+labelW+(i%2)*(column+12)+5,y+122+(i/2)*64,column-55,28)
 case 364,365,366,367:i:=int32(id-364);return box(x+labelW+(i%2)*(column+12)+column-42,y+117+(i/2)*64,42,38)
 case 371:return box(x,y+252,w,28)
 case 368:return box(x,y+293,w/2-8,42)
 case 369:return box(x+w/2,y+293,w/4-8,42)
 case 370:return box(x+w*3/4,y+293,w/4,42)
 case 372:return box(x,y+350,w,65)
 };return box(x,y,w,24)
}
func openPowerEditor(){reloadPowerEditor();showTab(4)}
func reloadPowerEditor(){
 powerEditorReady=false;setEnabled(368,false);plan,e:=activePlan();if e!=nil{set(372,e.Error());return};values,e:=readPlanValues(&plan);if e!=nil{set(372,e.Error());return}
 powerEditorPlan,powerEditorOld,powerEditorReady=plan,values,true;for i,n:=range values{set(360+i,powerField(n))};setEnabled(368,true);set(372,tx("Đã đọc cấu hình hiện tại. Chỉ lưu khi bấm Áp dụng.","Current plan loaded. Changes require Apply.","已读取当前方案。点击应用才会保存。"))
}
func powerPreset(id int){values:=[]uint32{1,2,5,10,15,30,60,120,0};items:=make([]string,len(values));for i,n:=range values{items[i]=timeoutText(int64(n*60))};if i:=menuAt(id,items);i>0{set(id-4,fmt.Sprint(values[i-1]))}}
func applyPowerEditor(){
 if !powerEditorReady{return};var new [4]uint32;for i:=range new{n,e:=parsePowerTime(get(360+i));if e!=nil{set(372,e.Error());call(u,"SetFocus",controls[360+i]);return};new[i]=n}
 plan,e:=activePlan();if e!=nil{set(372,e.Error());return};old,e:=readPlanValues(&plan);if e!=nil{set(372,e.Error());return}
 if plan!=powerEditorPlan||old!=powerEditorOld{reloadPowerEditor();set(372,tx("Cấu hình đã thay đổi bên ngoài. Đã đọc lại; hãy nhập lại giá trị.","The plan changed externally. Reloaded; enter your values again.","电源方案已在外部更改。请重新输入。"));return}
 if e=commitPowerValues(old,new,func(i int,v uint32)error{return writePlanValue(&plan,i,v)},func()error{return activatePlan(&plan)});e!=nil{debugTrace(e.Error());refreshPower(true);reloadPowerEditor();set(372,tx("Không lưu được: ","Cannot apply: ","无法应用：")+e.Error());return}
 refreshPower(true);reloadPowerEditor();if powerEditorReady&&powerEditorOld==new{set(372,tx("Đã áp dụng và xác minh thiết lập Windows.","Applied and verified Windows settings.","已应用并验证 Windows 设置。"));debugTrace("Windows power timeouts updated")}else{set(372,tx("Đã gửi thay đổi nhưng chưa xác minh được giá trị.","Changes submitted but readback did not match.","已提交更改，但无法验证。"))};powerReadAt=time.Now()
}
