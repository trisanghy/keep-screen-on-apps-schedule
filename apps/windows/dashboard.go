//go:build windows
package main
import("fmt";"time")
var wideLayout bool
var frameW,frameH int32=774,780
var panels=map[string]Rect{}
var actualRects=map[int]Rect{}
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
 wideLayout=frameW>=1080&&frameH>=650
 l,right:=int32(24),frameW-24;top:=int32(140);bottom:=frameH-62
 if wideLayout{l=224;top=94}
 if bottom<top+540&&!wideLayout{bottom=top+540}
 if bottom<top+540&&wideLayout{bottom=top+540}
 width:=right-l
 panels=map[string]Rect{}
 panels["nav"]=Rect{22,78,frameW-22,134}
 if wideLayout{panels["nav"]=Rect{12,94,208,bottom}}
 panels["hero"]=Rect{l,150,right,350};panels["screenControls"]=Rect{l,370,right,610}
 panels["form"]=Rect{l,top,right,top+310}
 panels["upcoming"]=Rect{l,top+320,right,top+320+(bottom-top-330)/2}
 panels["history"]=Rect{l,panels["upcoming"].Bottom+10,right,bottom}
 panels["personal"]=Rect{l,top,right,top+232}
 panels["background"]=Rect{l,top+250,right,top+417}
 panels["info"]=Rect{l,top+435,right,top+503}
 panels["picker"]=Rect{l,top,right,bottom}
 if wideLayout{
  mid:=l+width*59/100;gap:=16
  panels["hero"]=Rect{l,top,mid,bottom-46};panels["screenControls"]=Rect{mid+gap,top,right,bottom-46}
  panels["form"]=Rect{l,top,mid,top+310}
  panels["upcoming"]=Rect{l,top+324,mid,bottom}
  panels["status"]=Rect{mid+gap,top,right,top+142}
  panels["history"]=Rect{mid+gap,top+156,right,bottom}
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
   if id==19{dst=box(l,bottom-16,width,24)}else if id==10||id==11||id==53||id==52{
    p:=panels["hero"];h:=p.Bottom-p.Top
    switch id{case 10:dst=box(p.Left+18,p.Top+h*18/100,p.Right-p.Left-36,32);case 11:dst=box(p.Left+18,p.Top+h*35/100,p.Right-p.Left-36,84);case 53:dst=box(p.Left+18,p.Top+h*61/100,p.Right-p.Left-36,24);case 52:dst=box(p.Left+26,p.Bottom-22,p.Right-p.Left-52,8)}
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
   switch id{case 28,67,68,30,340:
    p:=panels["upcoming"];ww:=p.Right-p.Left;switch id{case 28:dst=box(p.Left+18,p.Top+13,ww-345,26);case 67:dst=box(p.Right-320,p.Top+16,30,22);case 340:dst=box(p.Right-286,p.Top+8,92,35);case 68:dst=box(p.Right-188,p.Top+8,94,35);case 30:dst=box(p.Right-88,p.Top+8,70,35)}
   case 29,58:p:=panels["upcoming"];dst=box(p.Left+18,p.Top+52,p.Right-p.Left-49,p.Bottom-p.Top-60);if id==58{dst=box(p.Left+18,(p.Top+52+p.Bottom)/2-12,p.Right-p.Left-36,24)}
   case 31,32,59,341:p:=panels["history"];switch id{case 31:dst=box(p.Left+18,p.Top+12,p.Right-p.Left-142,26);case 341:dst=box(p.Right-112,p.Top+7,94,34);case 32:dst=box(p.Left+18,p.Top+49,p.Right-p.Left-49,p.Bottom-p.Top-57);case 59:dst=box(p.Left+18,(p.Top+49+p.Bottom)/2-12,p.Right-p.Left-36,24)}
   case 342,343,344:p:=panels["status"];switch id{case 342:dst=box(p.Left+18,p.Top+12,p.Right-p.Left-36,27);case 343:dst=box(p.Left+18,p.Top+49,p.Right-p.Left-36,30);case 344:dst=box(p.Left+18,p.Top+89,p.Right-p.Left-36,28)}
   default:dst=remap(q,Rect{24,140,749,470},panels["form"])}
  case 2:
   if id==62{dst=box(l+(width-146)/2,panels["info"].Bottom+14,146,32)}else if id==45{dst=remap(q,Rect{24,575,749,643},panels["info"])}else if id>=61&&id!=69&&id!=70&&id!=71||id==43{if id==61||id==72||id==73||id==43{dst=remap(q,Rect{24,390,749,557},panels["background"])}else{dst=remap(q,Rect{24,140,749,372},panels["personal"])}}else{dst=remap(q,Rect{24,140,749,372},panels["personal"])}
  case 3:
   p:=panels["picker"];switch id{case 300,310,301,303,304,308:dst=remap(q,Rect{24,140,749,302},Rect{p.Left,p.Top,p.Right,p.Top+162});if id==301{dst.Left+=8;dst.Top+=5;dst.Right-=8;dst.Bottom-=5}
   case 302:dst=box(p.Left+18,p.Top+170,p.Right-p.Left-49,p.Bottom-p.Top-256)
   case 309:dst=box(p.Left+18,p.Bottom-79,p.Right-p.Left-36,24)
   case 306,307,305:dst=remap(q,Rect{24,631,749,671},Rect{p.Left,p.Bottom-52,p.Right,p.Bottom-12})
   case 312,311,313:mid:=(p.Top+170+p.Bottom-86)/2;switch id{case 312:dst=box(p.Left+18,mid-54,p.Right-p.Left-36,30);case 311:dst=box(p.Left+(p.Right-p.Left)/5,mid-6,(p.Right-p.Left)*3/5,10);case 313:dst=box(p.Left+18,mid+17,p.Right-p.Left-36,24)}
   }
  }
  if id>=330&&id<=332{continue}
  actualRects[id]=dst;d:=scaledRect(dst);if d.Right>d.Left&&d.Bottom>d.Top{call(u,"MoveWindow",controls[id],H(d.Left),H(d.Top),H(d.Right-d.Left),H(d.Bottom-d.Top),1)}
 }
 for _,id:=range []int{342,343,344}{vis:=H(0);if wideLayout&&activeTab==1{vis=5};call(u,"ShowWindow",controls[id],vis)}
 syncPickerLoading();refreshScrolls()
}
func moveControl(id int,x,y,width,height int32){controlRects[id]=box(x,y,width,height);layoutFrame()}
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
  if wideLayout{drawPanel("screenControls")}
  if p,ok:=actualRects[12];ok{p.Left-=12;p.Top-=10;p.Bottom+=10;if q,ok:=actualRects[63];ok{p.Right=q.Right+6};rounded(dc,scaledRect(p),panel(),border(),12)}
 case 1:
  drawPanel("form");drawPanel("upcoming");drawPanel("history");if wideLayout{drawPanel("status")}
  for _,id:=range []int{22,24}{if q,ok:=actualRects[id];ok{q.Left-=9;q.Top-=7;q.Right+=5;q.Bottom+=7;rounded(dc,scaledRect(q),panel(),border(),12)}}
 case 2:drawPanel("personal");drawPanel("background");drawPanel("info")
 case 3:drawPanel("picker");if q,ok:=actualRects[301];ok{q.Left-=8;q.Top-=5;q.Right+=8;q.Bottom+=5;rounded(dc,scaledRect(q),panel(),border(),12)}
 }
}
func setupDashboard(){
 button(340,1,"Chạy ngay","Run now","立即运行",418,483,92,35)
 button(341,1,"Xóa nhật ký","Clear history","清空记录",610,608,112,34)
 label(342,1,"Trạng thái","Status","状态",42,151,300,26);send(342,0x30,sectionFont,1)
 label(343,1,"","","",42,180,300,26)
 label(344,1,"","","",42,215,300,26)
}
func refreshDashboard(clock string){if controls[343]==0{return};s:=tx("Chưa bật giữ sáng","Screen awake is off","亮屏已关闭");if active{s=tx("Đang giữ màn hình sáng","Keeping screen on","正在保持亮屏")};set(343,s+"  ·  "+clock);set(344,fmt.Sprintf("%d %s",len(cfg.Tasks),tx("lịch sắp tới","upcoming schedules","个待执行计划")))}
func runSelectedNow(){i:=selectedList();if i<0{return};t:=cfg.Tasks[i];if pending!=nil{message(tx("Đang có tác vụ chờ. Hãy hủy hoặc đợi hoàn tất.","Another action is pending. Cancel it or wait.","已有待执行任务。"));return};if t.Action==0{run(t)}else{pending=&t;pendingUntil=time.Now().Add(time.Minute);show();showTab(1)};refresh()}
func syncPickerLoading(){if controls[311]==0{return};for _,id:=range []int{311,312,313}{v:=H(0);if activeTab==3&&pickerLoading{v=5};call(u,"ShowWindow",controls[id],v)};v:=H(0);if activeTab==3&&!pickerLoading{v=5};call(u,"ShowWindow",controls[302],v);pickerSelection()}
func drawLoading(d *DrawItem){r:=d.R;fill(d.DC,r,panel());rounded(d.DC,r,soft(),soft(),10);width:=r.Right-r.Left;segment:=width/4;phase:=int32(time.Now().UnixMilli()%1800);x:=r.Left+(width-segment)*phase/1800;rounded(d.DC,Rect{x,r.Top,x+segment,r.Bottom},purple(),purple(),10)}
