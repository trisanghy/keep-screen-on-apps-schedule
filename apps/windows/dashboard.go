//go:build windows
package main
import("fmt";"time")
var wideLayout bool
var frameW,frameH int32=774,780
var panels=map[string]Rect{}
var panels["powerEditor"]=Rect{l,top,right,bottom}
 if width>920{p:=panels["powerEditor"];p.Left=l+(width-920)/2;p.Right=p.Left+920;panels["powerEditor"]=p}
 actualRects=map[int]Rect{}
func box(x,y,w,h int32)Rect{return Rect{x,y,x+w,y+h}}
func remap(q,src,dst Rect)Rect{
 x:=func(v int32)int32{return dst.Left+(v-src.Left)*(dst.Right-dst.Left)/(src.Right-src.Left)}
 y:=func(v int32)int32{return dst.Top+(v-src.Top)*(dst.Bottom-dst.Top)/(src.Bottom-src.Top)}
 return Rect{x(q.Left),y(q.Top),x(q.Right),y(q.Bottom)}
}
func scaledRect(q Rect)Rect{return Rect{scale(q.Left),scale(q.Top),scale(q.Right),scale(q.Bottom)}}
func layoutFrame(){
 if controls[332]==0{return};var r Rect;call(u,"GetClientRect",hwnd,ptr(&r));if r.Right<=0||r.Bottom<=0{return}
 frameW,frameH=unscale(r.Right),unscale(r.Bottom);frameOffset=0
 previousWide:=wideLayout;wideLayout=frameW>=1180&&frameH>=710
 l,right:=int32(24),frameW-24;top:=int32(140);bottom:=frameH-46
 if wideLayout{l=224;top=94}
 if bottom<top+520&&!wideLayout{bottom=top+520}
 
 width:=right-l
 panels=map[string]Rect{}
 panels["nav"]=Rect{22,78,frameW-22,134}
 if wideLayout{panels["nav"]=Rect{12,94,208,bottom}}
 panels["hero"]=Rect{l,150,right,350};panels["screenControls"]=Rect{l,370,right,610}
 formH:=int32(244);if scheduleFormCollapsed{formH=52}
 panels["form"]=Rect{l,top,right,top+formH}
 listTop:=top+formH+10;split:=listTop+(bottom-listTop-10)*46/100
 panels["upcoming"]=Rect{l,listTop,right,split}
 panels["history"]=Rect{l,split+10,right,bottom}
 panels["power"]=Rect{l,616,right,bottom-8}
 panels["personal"]=Rect{l,top,right,top+232}
 panels["background"]=Rect{l,top+250,right,top+417}
 panels["info"]=Rect{l,top+435,right,top+503}
 panels["picker"]=Rect{l,top,right,bottom}
 if wideLayout{
  mid:=l+width*59/100;gap:=int32(16)
  panels["hero"]=Rect{l,top,mid,bottom-156};panels["screenControls"]=Rect{mid+gap,top,right,bottom-46};panels["power"]=Rect{l,bottom-144,mid,bottom-46}
  wideFormH:=int32(310);if scheduleFormCollapsed{wideFormH=52};panels["form"]=Rect{l,top,mid,top+wideFormH}
  panels["upcoming"]=Rect{l,top+wideFormH+14,mid,bottom}
  panels["status"]=Rect{mid+gap,top,right,top+220}
  panels["history"]=Rect{mid+gap,top+234,right,bottom}
  panels["personal"]=Rect{l,top,mid,top+232}
  panels["background"]=Rect{mid+gap,top,right,top+232}
  panels["info"]=Rect{l,top+250,right,top+318}
 }
 actualRects=map[int]Rect{}
 for id,q:=range controlRects{
  dst:=q
  switch tabs[id]{
  case -1:
   switch id{case 2,3,4:if wideLayout{dst=box(24,110+int32(id-2)*58,172,46)}else{dst=remap(q,Rect{24,78,749,134},Rect{24,78,right,134})}
   case 80,81,82:dst=box(frameW-164+int32(id-80)*46,18,44,38)
   case 6:dst=box(frameW-326,32,145,22)
   case 50:dst=box(l,frameH-39,width-190,25)
   case 51:dst=box(right-177,frameH-48,177,39)}
  case 0:
   if id==19{dst=box(l,bottom-16,width,24)}else if id>=352&&id<=355{p:=panels["power"];w:=p.Right-p.Left-28;if id==352||id==353{w-=116};dst=box(p.Left+14,p.Top+5+int32(id-352)*20,w,20)}else if id==357{p:=panels["power"];dst=box(p.Right-122,p.Top+6,108,35)}else if id==10||id==11||id==53||id==52{
    p:=panels["hero"];h:=p.Bottom-p.Top
    centerY:=p.Top+h/2;switch id{case 10:dst=box(p.Left+18,centerY-81,p.Right-p.Left-36,28);case 11:dst=box(p.Left+18,centerY-43,p.Right-p.Left-36,84);case 53:dst=box(p.Left+18,centerY+45,p.Right-p.Left-36,24);case 52:dst=box(p.Left+26,p.Bottom-22,p.Right-p.Left-52,8)}
   }else if wideLayout{p:=panels["screenControls"];ww:=p.Right-p.Left;xx:=p.Left+18;ww-=36
    switch id{case 54:dst=box(xx,p.Top+24,ww,28)
    case 100,101,102,103,104:idx:=int32(id-100);bw:=(ww-8)/2;dst=box(xx+(idx%2)*(bw+8),p.Top+70+(idx/2)*56,bw,46);if id==104{dst.Right=xx+ww}
    case 13:dst=box(xx,p.Top+248,ww,28)
    case 12:dst=box(xx+10,p.Top+292,ww/3-14,28)
    case 63:dst=box(xx+ww/3-4,p.Top+297,42,22)
    case 14,15,16:bw:=(ww/2-16)/3;dst=box(xx+ww/2+int32(id-14)*(bw+8),p.Top+282,bw,48)
    case 17,18:dst=box(xx,p.Bottom-130+int32(id-17)*60,ww,50)}
   }else{dst=remap(q,Rect{24,370,749,610},Rect{l,370,right,610})}
  case 1:
   switch id{case 28,67,68,30,340,345,347,348:
    p:=panels["upcoming"];ww:=p.Right-p.Left;runW,editW,delW:=scheduleButtonWidths();rightEdge:=p.Right-18;deleteX:=rightEdge-delW;editX:=deleteX-8-editW;runX:=editX-8-runW
    switch id{case 28:dst=box(p.Left+18,p.Top+13,runX-p.Left-72,26);case 67:dst=box(runX-50,p.Top+16,46,22);case 340:dst=box(runX,p.Top+8,runW,35);case 68:dst=box(editX,p.Top+8,editW,35);case 30:dst=box(deleteX,p.Top+8,delW,35);case 345:dst=box(p.Left+26,p.Top+53,ww-230,27);case 347:dst=box(p.Right-190,p.Top+49,40,35);case 348:dst=box(p.Right-142,p.Top+49,124,35)}
   case 29,58:p:=panels["upcoming"];offset:=int32(52);if wideLayout{offset=92};dst=box(p.Left+18,p.Top+offset,p.Right-p.Left-49,p.Bottom-p.Top-offset-8);if id==58{dst=box(p.Left+18,(p.Top+offset+p.Bottom)/2-12,p.Right-p.Left-36,24)}
   case 31,32,59,341,351:p:=panels["history"];switch id{case 31:dst=box(p.Left+18,p.Top+9,p.Right-p.Left-154,24);case 341:dst=box(p.Right-132,p.Top+5,114,30);case 32:dst=box(p.Left+18,p.Top+40,p.Right-p.Left-49,p.Bottom-p.Top-80);case 59:dst=box(p.Left+18,(p.Top+40+p.Bottom-38)/2-12,p.Right-p.Left-36,24);case 351:dst=box(p.Left+18,p.Bottom-35,p.Right-p.Left-36,29)}
   case 342,343,344,346,350:p:=panels["status"];switch id{case 342:dst=box(p.Left+18,p.Top+12,p.Right-p.Left-36,27);case 343:dst=box(p.Left+18,p.Top+46,p.Right-p.Left-36,30);case 344:dst=box(p.Left+18,p.Top+82,p.Right-p.Left-36,28);case 346:dst=box(p.Left+18,p.Top+124,p.Right-p.Left-36,42);case 350:dst=box(p.Left+18,p.Top+180,p.Right-p.Left-36,28)}
   case 356:p:=panels["form"];dst=box(p.Right-150,p.Top+8,132,30)
   default:if wideLayout{p:=panels["form"];if scheduleFormCollapsed{p.Bottom=p.Top+310};dst=remap(q,Rect{24,140,749,470},p);if id==20{dst.Right-=150}}else{dst=compactFormRect(id,q,panels["form"])}}
  case 2:
   if id==349{dst=box(l+18,panels["info"].Bottom+14,196,36)}else if id==62{dst=box(right-164,panels["info"].Bottom+14,146,36)}else if id==45{dst=remap(q,Rect{24,575,749,643},panels["info"])}else if id>=61&&id!=69&&id!=70&&id!=71||id==43{if id==61||id==72||id==73||id==43{dst=remap(q,Rect{24,390,749,557},panels["background"])}else{dst=remap(q,Rect{24,140,749,372},panels["personal"])}}else{dst=remap(q,Rect{24,140,749,372},panels["personal"])}
  case 4:
   dst=powerEditorRect(id,panels["powerEditor"])
  case 3:
   p:=panels["picker"];switch id{case 300,310,301,303,304,308:dst=remap(q,Rect{24,140,749,302},Rect{p.Left,p.Top,p.Right,p.Top+162});if id==301{dst.Left+=8;dst.Top+=5;dst.Right-=8;dst.Bottom-=5}
   case 302:dst=box(p.Left+18,p.Top+170,p.Right-p.Left-49,p.Bottom-p.Top-256)
   case 309:dst=box(p.Left+18,p.Bottom-79,p.Right-p.Left-36,24)
   case 306,307,305:dst=remap(q,Rect{24,631,749,671},Rect{p.Left,p.Bottom-52,p.Right,p.Bottom-12})
   case 312,311,313:mid:=(p.Top+170+p.Bottom-86)/2;switch id{case 312:dst=box(p.Left+18,mid-54,p.Right-p.Left-36,30);case 311:dst=box(p.Left+(p.Right-p.Left)/5,mid-6,(p.Right-p.Left)*3/5,10);case 313:dst=box(p.Left+18,mid+17,p.Right-p.Left-36,24)}
   }
  }
  if id>=330&&id<=332{continue}
  actualRects[id]=dst;placeControl(id,scaledRect(dst))
 }
 for _,id:=range []int{342,343,344,345,346,347,348,350}{setVisible(id,wideLayout&&activeTab==1)}
 if previousWide!=wideLayout{rowHeight:=int32(29);if wideLayout{rowHeight=46};send(29,0x1A0,0,H(scale(rowHeight)));if !wideLayout&&get(345)!=""{suppressScheduleSearch=true;set(345,"");suppressScheduleSearch=false;rebuildScheduleList()}}
 syncPickerLoading();refreshScrolls();syncFormVisibility()
}
func moveControl(id int,x,y,width,height int32){q:=box(x,y,width,height);if controlRects[id]==q{return};controlRects[id]=q;if uiDepth==0{beginUI();layoutFrame();redraw();endUI()}}
func heroSurface()H{if themeDark{return rgb(65,37,112)};return rgb(237,223,255)}
func paintBackground(dc,h H){
 var r Rect;call(u,"GetClientRect",h,ptr(&r));fill(dc,r,bg())
 // Use physical coordinates for both drawing and children. Never change the viewport.
 // The app already has its own rounded logo; don't stack another colored tile behind it.
 call(u,"DrawIconEx",dc,H(scale(24)),H(scale(15)),icon,H(scale(51)),H(scale(51)),0,0,3)
 drawPanel:=func(key string){if q,ok:=panels[key];ok{rounded(dc,scaledRect(q),panel(),border(),18)}}
 drawPanel("nav")
 switch activeTab{
 case 0:
  if p,ok:=panels["hero"];ok{rounded(dc,scaledRect(p),heroSurface(),border(),22)}
  if wideLayout{drawPanel("screenControls")};drawPanel("power")
  if p,ok:=actualRects[12];ok{p.Left-=12;p.Top-=10;p.Bottom+=10;if q,ok:=actualRects[63];ok{p.Right=q.Right+6};rounded(dc,scaledRect(p),panel(),border(),12)}
 case 1:
  drawPanel("form");drawPanel("upcoming");drawPanel("history");if wideLayout{drawPanel("status");if q,ok:=actualRects[345];ok{q.Left-=8;q.Top-=5;q.Right+=5;q.Bottom+=5;rounded(dc,scaledRect(q),panel(),border(),12)}}
  if !scheduleFormCollapsed{for _,id:=range []int{22,24}{if q,ok:=actualRects[id];ok{q.Left-=9;q.Top-=7;q.Right+=5;q.Bottom+=7;rounded(dc,scaledRect(q),panel(),border(),12)}}}
 case 4:drawPanel("powerEditor");for _,id:=range []int{360,361,362,363}{if q,ok:=actualRects[id];ok{q.Left-=5;q.Top-=5;q.Right+=5;q.Bottom+=5;rounded(dc,scaledRect(q),panel(),border(),9)}}
 case 2:drawPanel("personal");drawPanel("background");drawPanel("info")
 case 3:drawPanel("picker");if q,ok:=actualRects[301];ok{q.Left-=8;q.Top-=5;q.Right+=8;q.Bottom+=5;rounded(dc,scaledRect(q),panel(),border(),12)}
 }
}
func setupDashboard(){
 button(340,1,"Chạy ngay","Run now","立即运行",418,483,138,35)
 button(341,1,"Xóa nhật ký","Clear history","清空记录",610,608,112,34)
 label(342,1,"Trạng thái","Status","状态",42,151,300,26);send(342,0x30,sectionFont,1)
 label(343,1,"","","",42,180,300,26)
 label(344,1,"","","",42,215,300,26)
 control(345,1,"EDIT",[3]string{},42,530,280,27,0x10000|0x80);send(345,0xD3,3,0x00050005);send(345,0x1501,0,w(tx("Tìm trong lịch tác vụ…","Search schedules…","搜索计划…")))
 button(346,1,"Giữ sáng 60 phút","Keep awake 60 min","保持亮屏60分钟",42,240,300,42)
 button(347,1,"×","×","×",330,530,40,35)
 button(348,1,"Quản lý","Manage","管理",380,530,124,35)
 button(349,2,"Cài đặt nâng cao","Advanced settings","高级设置",42,657,196,36)
 label(350,1,"","","",42,240,300,28);send(350,0x30,smallFont,1)
}
func refreshDashboard(clock string){if controls[343]==0{return};s:=tx("Chưa bật giữ sáng","Screen awake is off","亮屏已关闭");if active{s=tx("Đang giữ màn hình sáng","Keeping screen on","正在保持亮屏")};set(343,s+"  ·  "+clock);waiting:=0;now:=time.Now();for _,t:=range cfg.Tasks{if t.Action!=0&&t.At.After(now)&&t.At.Sub(now)<=time.Minute{waiting++}};if manualPending!=nil{waiting++};set(344,fmt.Sprintf("%d %s  ·  %d %s",len(cfg.Tasks),tx("lịch sắp tới","upcoming","个待执行"),waiting,tx("đang chờ","pending","个等待")));set(350,fmt.Sprintf("%s %d  ·  %s %d  ·  %s %d",tx("Đã gửi","Sent","已发送"),cfg.Stats.Requested,tx("Lỗi","Errors","错误"),cfg.Stats.Failed,tx("Bỏ lỡ","Missed","错过"),cfg.Stats.Missed));if active{set(346,tx("Dừng giữ sáng","Stop keeping awake","停止亮屏"))}else{set(346,tx("Giữ sáng 60 phút","Keep awake 60 min","保持亮屏60分钟"))}}
func runSelectedNow(){i:=selectedList();if i<0{return};t:=cfg.Tasks[i];if pending!=nil{message(tx("Đang có tác vụ chờ. Hãy hủy hoặc đợi hoàn tất.","Another action is pending. Cancel it or wait.","已有待执行任务。"));return};if t.Action==0{run(t)}else{manualPending=&t;manualUntil=time.Now().Add(time.Minute);updateWarning(time.Now(),true)};refresh()}
func syncPickerLoading(){if controls[311]==0{return};for _,id:=range []int{311,312,313}{setVisible(id,activeTab==3&&pickerLoading)};setVisible(302,activeTab==3&&!pickerLoading);pickerSelection()}
func drawLoading(d *DrawItem){r:=d.R;fill(d.DC,r,panel());rounded(d.DC,r,soft(),soft(),10);width:=r.Right-r.Left;segment:=width/4;phase:=int32(time.Now().UnixMilli()%1800);x:=r.Left+(width-segment)*phase/1800;rounded(d.DC,Rect{x,r.Top,x+segment,r.Bottom},purple(),purple(),10)}
