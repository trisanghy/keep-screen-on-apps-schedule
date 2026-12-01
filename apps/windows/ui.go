//go:build windows
package main
import("strconv";"syscall";"time")
type Rect struct{Left,Top,Right,Bottom int32}
type DrawItem struct{Type,ID,Item,Action,State uint32;Window,DC H;R Rect;Data H}
type MeasureItem struct{Type,ID,Item,Width,Height uint32;Data H}
var titleFont,smallFont,timerFont,sectionFont H
var comboValues=map[int][]string{}
var comboSelection=map[int]int{}
var progressValue H
func rgb(r,g,b H)H{return r|g<<8|b<<16}
func purple()H{return accentColor()}
func muted()H{if themeDark{return rgb(169,158,193)};return rgb(103,90,124)}
func border()H{if themeDark{return blend(panel(),purple(),0.35)};return blend(panel(),purple(),0.25)}
func soft()H{if themeDark{return blend(panel(),purple(),0.42)};return blend(panel(),purple(),0.18)}
func makeFont(n,weight int)H{return call(g,"CreateFontW",H(uint32(-scale(int32(n)))),0,0,0,H(weight),0,0,0,1,0,0,5,0,w("Segoe UI"))}
func center(id int){h:=controls[id];style:=call(u,"GetWindowLongW",h,H(0xfffffff0));call(u,"SetWindowLongW",h,H(0xfffffff0),style|1)}
func centerEdit(id int){center(id)}
func fill(dc H,r Rect,c H){br:=call(g,"CreateSolidBrush",c);call(u,"FillRect",dc,ptr(&r),br);call(g,"DeleteObject",br)}
func rounded(dc H,r Rect,c,edge H,rad int){if smoothRound(dc,r,c,edge,rad){return};br:=call(g,"CreateSolidBrush",c);pen:=call(g,"CreatePen",0,1,edge);ob:=call(g,"SelectObject",dc,br);op:=call(g,"SelectObject",dc,pen);call(g,"RoundRect",dc,H(r.Left),H(r.Top),H(r.Right),H(r.Bottom),H(scale(int32(rad))),H(scale(int32(rad))));call(g,"SelectObject",dc,ob);call(g,"SelectObject",dc,op);call(g,"DeleteObject",br);call(g,"DeleteObject",pen)}
func drawText(dc H,r Rect,s string,color,f H,flags H){old:=call(g,"SelectObject",dc,f);call(g,"SetBkMode",dc,1);call(g,"SetTextColor",dc,color);call(u,"DrawTextW",dc,w(s),H(0xffffffff),ptr(&r),flags|0x800);call(g,"SelectObject",dc,old)}
var fullRedraws uint64
func redraw(){if uiDepth>0{uiDirty=true;return};if hwnd!=0{fullRedraws++;call(u,"RedrawWindow",hwnd,0,0,0x81)}}
func invalidateChoices(){for _,id:=range []int{100,101,102,103,104}{call(u,"InvalidateRect",controls[id],0,0)}}
var dwm=syscall.NewLazyDLL("dwmapi.dll")
func styleTitle(){val:=uint32(0);if themeDark{val=1};call(dwm,"DwmSetWindowAttribute",hwnd,20,ptr(&val),4);corner:=uint32(2);call(dwm,"DwmSetWindowAttribute",hwnd,33,ptr(&corner),4);color:=uint32(bg());call(dwm,"DwmSetWindowAttribute",hwnd,34,ptr(&color),4);call(dwm,"DwmSetWindowAttribute",hwnd,35,ptr(&color),4)}
type monitorInfo struct{Size uint32;Monitor,Work Rect;Flags uint32}
type minMaxInfo struct{Reserved,MaxSize,MaxPosition,MinTrack,MaxTrack Point}
var controlRects=map[int]Rect{}
var frameOffset int32
var uiDPI int32=96
func scale(n int32)int32{return (n*uiDPI+48)/96}
func unscale(n int32)int32{return (n*96+uiDPI/2)/uiDPI}
func enableDPI(){p:=u.NewProc("SetProcessDpiAwarenessContext");if p.Find()==nil{p.Call(^H(3))};q:=u.NewProc("GetDpiForSystem");if q.Find()==nil{d,_,_:=q.Call();if d>=96&&d<=480{uiDPI=int32(d)}}}
func initWindowScale(){q:=u.NewProc("GetDpiForWindow");if q.Find()==nil{d,_,_:=q.Call(hwnd);if d>=96&&d<=480{uiDPI=int32(d)}};fitInitialWindow()}
func fitInitialWindow(){var mi monitorInfo;mi.Size=uint32(40);mon:=call(u,"MonitorFromWindow",hwnd,2);if call(u,"GetMonitorInfoW",mon,ptr(&mi))==0{return};width,height:=scale(790),scale(900);if height>mi.Work.Bottom-mi.Work.Top{height=mi.Work.Bottom-mi.Work.Top};if height<scale(746){height=scale(746)};if height>mi.Work.Bottom-mi.Work.Top{uiDPI=uiDPI*(mi.Work.Bottom-mi.Work.Top)/height;width,height=scale(790),scale(780)};if width>mi.Work.Right-mi.Work.Left{uiDPI=uiDPI*(mi.Work.Right-mi.Work.Left)/width;width,height=scale(790),scale(780)};x:=mi.Work.Left+(mi.Work.Right-mi.Work.Left-width)/2;y:=mi.Work.Top+(mi.Work.Bottom-mi.Work.Top-height)/2;call(u,"SetWindowPos",hwnd,0,H(x),H(y),H(width),H(height),0x14)}
func updateDPI(d int32,r Rect){if d<96||d>480{return};uiDPI=d;if cfg.Zoom!=0{uiDPI=d*int32(cfg.Zoom)/100};rebuildFonts();call(u,"SetWindowPos",hwnd,0,H(r.Left),H(r.Top),H(r.Right-r.Left),H(r.Bottom-r.Top),0x14);layoutFrame();redraw()}
func rebuildFonts(){if font==0{return};old:=[]H{font,titleFont,smallFont,timerFont,sectionFont};font=makeFont(16,500);titleFont=makeFont(25,700);smallFont=makeFont(13,400);timerFont=makeFont(62,700);sectionFont=makeFont(18,650);for id,h:=range controls{f:=font;switch id{case 1:f=titleFont;case 5,6,19,24,26,45,55,57,58,59,63,65,67,69,70,71,72,73,309,310,313,343,344,350,352,353,354,355,371,372:f=smallFont;case 13,20,28,31,40,44,54,60,61,300,312,342,358:f=sectionFont};call(u,"SendMessageW",h,0x30,f,1)};for _,id:=range []int{29,32}{height:=int32(29);if id==29&&wideLayout{height=46};send(id,0x1A0,0,H(scale(height)))};send(302,0x1A0,0,H(scale(48)));for _,f:=range old{if f!=0{call(g,"DeleteObject",f)}}}
func integrateFrame(){styleTitle();call(u,"SetWindowPos",hwnd,0,0,0,0,0,0x27)}
func frameHit(h,l H)H{
 var p Point;p.X=int32(int16(l&0xffff));p.Y=int32(int16((l>>16)&0xffff));call(u,"ScreenToClient",h,ptr(&p));var r Rect;call(u,"GetClientRect",h,ptr(&r))
 if call(u,"IsZoomed",h)==0{left,right,top,bottom:=p.X<scale(6),p.X>=r.Right-scale(6),p.Y<scale(6),p.Y>=r.Bottom-scale(6);if top&&left{return 13};if top&&right{return 14};if bottom&&left{return 16};if bottom&&right{return 17};if left{return 10};if right{return 11};if top{return 12};if bottom{return 15}}
 if p.Y<scale(76)&&p.X<r.Right-scale(168){return 2};return 1
}
type gradVertex struct{X,Y int32;R,G,B,A uint16}
type gradPair struct{First,Second uint32}
var msimg=syscall.NewLazyDLL("msimg32.dll")
func vertex(x,y int32,c H)gradVertex{return gradVertex{x,y,uint16(c&255)<<8,uint16((c>>8)&255)<<8,uint16((c>>16)&255)<<8,0}}
func gradient(dc H,r Rect,top,bottom H){v:=[2]gradVertex{vertex(r.Left,r.Top,top),vertex(r.Right,r.Bottom,bottom)};p:=gradPair{0,1};call(msimg,"GradientFill",dc,ptr(&v[0]),2,ptr(&p),1,1)}
func gradRound(dc H,r Rect,top,bottom,edge H,rad int){if smoothGradient(dc,r,top,bottom,edge,rad){return};
 rounded(dc,r,top,edge,rad);q:=Rect{r.Left+1,r.Top+1,r.Right-1,r.Bottom-1}
 region:=call(g,"CreateRoundRectRgn",H(q.Left),H(q.Top),H(q.Right),H(q.Bottom),H(scale(int32(rad))),H(scale(int32(rad))));state:=call(g,"SaveDC",dc)
 call(g,"ExtSelectClipRgn",dc,region,1);gradient(dc,q,top,bottom);call(g,"RestoreDC",dc,state);call(g,"DeleteObject",region)
}
func heroColors()(H,H){if themeDark{return rgb(89,46,156),rgb(48,25,86)};return rgb(239,220,255),rgb(249,242,255)}
func blend(a,b H,f float64)H{if f<0{f=0};if f>1{f=1};return rgb(H(float64(a&255)*(1-f)+float64(b&255)*f),H(float64((a>>8)&255)*(1-f)+float64((b>>8)&255)*f),H(float64((a>>16)&255)*(1-f)+float64((b>>16)&255)*f))}

func staticColor(dc,h H)H{c:=fg();for _,id:=range []int{5,6,19,24,26,45,53,55,56,57,58,59,63,65,67,69,70,71,72,73,309,310}{if controls[id]==h{c=muted()}};if h==controls[50]{c=rgb(234,166,63)};call(g,"SetTextColor",dc,c);call(g,"SetBkMode",dc,2);for _,id:=range []int{20,24,26,28,31,40,44,45,55,57,58,59,60,61,63,65,67,69,70,71,72,73,300,309,310,312,313,342,343,344,350,352,353,354,355,358,359,371,372,373,374,375,376}{if controls[id]==h{call(g,"SetBkColor",dc,panel());return editBrush}};call(g,"SetBkColor",dc,bg());return brush}
func measure(m *MeasureItem){if m.Type==3{m.Height=uint32(scale(32))}else if m.Type==2{if m.ID==302{m.Height=uint32(scale(48))}else{m.Height=uint32(scale(29))}}}
func drawItem(d *DrawItem){bufferOwnerDraw(d)}
func drawItemDirect(d *DrawItem){id:=int(d.ID);r:=d.R;dc:=d.DC
 if id==311{drawLoading(d);return};if id>=330&&id<=332{drawScroll(d);return};if d.Type==2&&id==302{drawAppRow(d);return};if d.Type==2&&id==29{drawScheduleRow(d);return};if d.Type==3||d.Type==2{
  fill(dc,r,panel());if d.State&1!=0{q:=r;q.Left+=2;q.Right-=2;q.Top+=2;q.Bottom-=2;rounded(dc,q,soft(),purple(),10);if id==29{fill(dc,Rect{q.Left+scale(2),q.Top+scale(4),q.Left+scale(5),q.Bottom-scale(4)},purple())}}
  if d.Item!=0xffffffff{msg:=H(0x148);if d.Type==2{msg=0x189};nmsg:=H(0x149);if d.Type==2{nmsg=0x18A};n:=send(id,nmsg,H(d.Item),0);if n<4096{b:=make([]uint16,n+1);send(id,msg,H(d.Item),ptr(&b[0]));r.Left+=9;drawText(dc,r,syscall.UTF16ToString(b),fg(),font,0x24|0x8000)}}
  return
 }
 if d.Type==5{fill(dc,r,heroSurface());f:=font;if id==11{f=timerFont}else if id==53{f=smallFont};ink:=fg();if id==10&&active{ink=rgb(112,219,170)};if id==53{ink=muted()};drawText(dc,r,get(id),ink,f,0x25);return};if d.Type!=4{return}
 if id>=80&&id<=82{fill(dc,r,bg());if d.State&1!=0{fill(dc,r,soft())};name:=map[int]string{80:"minimize",81:"maximize",82:"close"}[id];if id==81&&call(u,"IsZoomed",hwnd)!=0{name="restore"};svgIcon(dc,r,name,fg());return}
 if id==52{fill(dc,r,heroSurface());rounded(dc,r,soft(),soft(),9);if progressValue>0{r.Right=r.Left+int32(H(r.Right-r.Left)*progressValue/100);if r.Right>r.Left{rounded(dc,r,purple(),purple(),9)}};return}
 fill(dc,r,bg());if id>=303&&id<=308||id>=340&&id<=370||id==23||id==27||id==30||id==43||id==21||id==25||id==41||id==42||id==64||id==66||id==68||id>=110&&id<=114||id>=2&&id<=4{fill(dc,r,panel())}
 col,edge,ink:=panel(),border(),fg()
 chosen:=id>=2&&id<=4&&activeTab==id-2||id==3&&activeTab==3||id==303&&!pickerRunning||id==304&&pickerRunning
 if id>=100&&id<=103&&!unlimited{n,_:=strconv.Atoi(get(12));chosen=n==[]int{15,30,60,120}[id-100]}
 if id==104&&unlimited{chosen=true};if id>=110&&id<=114&&selected(21)==id-110{chosen=true}
 if chosen{col=soft();edge=purple()}
 if id==17||id==27||id==305||id==340||id==368||id==346&&!active{col=purple();edge=purple();ink=rgb(255,255,255)}
 if id==51{col=rgb(127,66,29);edge=rgb(185,111,55);ink=rgb(255,255,255)}
 if d.State&1!=0{col=soft();ink=fg()};if d.State&0x10!=0{edge=purple()}
 if d.State&4!=0{ink=muted();col=panel();edge=border()}
 if ((chosen&&(id>=2&&id<=4||id>=110&&id<=114))||id==17||id==27||id==305||id==340||id==368||id==346&&!active)&&d.State&4==0{gradRound(dc,r,blend(purple(),rgb(255,255,255),0.17),blend(purple(),rgb(0,0,0),0.20),purple(),14);ink=rgb(255,255,255)}else{rounded(dc,r,col,edge,14)}
 s:=get(id)
 if _,ok:=comboValues[id];ok{
   q:=r;q.Left+=15;q.Right-=40;drawText(dc,q,s,ink,font,0x24|0x8000)
   svgIcon(dc,Rect{r.Right-scale(38),r.Top,r.Right-scale(6),r.Bottom},"chevron",muted())
 }else if id==43{
   q:=r;q.Left+=15;q.Right-=75;drawText(dc,q,s,ink,font,0x24|0x8000)
   mid:=(r.Top+r.Bottom)/2;sw:=Rect{r.Right-62,mid-12,r.Right-15,mid+12};col:=border();if cfg.Login{col=purple()};rounded(dc,sw,col,col,24)
   left:=sw.Left+3;if cfg.Login{left=sw.Right-21};rounded(dc,Rect{left,mid-9,left+18,mid+9},rgb(255,255,255),rgb(255,255,255),18)
  }else if id>=110&&id<=114{a:=id-110;top:=Rect{r.Left,r.Top+scale(4),r.Right,r.Top+scale(24)};svgIcon(dc,top,[]string{"play","stop","power","moon","restart"}[a],ink);q:=Rect{r.Left+scale(3),r.Top+scale(25),r.Right-scale(3),r.Bottom-scale(3)};drawText(dc,q,actions()[a],ink,smallFont,0x25|0x8000)}else if id==340{drawIconLabel(dc,r,"play",s,ink,font)}else if name,ok:=map[int]string{2:"monitor",3:"calendar",4:"settings",17:"play",18:"stop",104:"infinity",14:"minimize",15:"plus",64:"close",23:"folder",305:"check",306:"folder",308:"refresh",347:"close"}[id];ok{if id==14||id==15||id==64||id==347{svgIcon(dc,r,name,ink)}else{q:=r;q.Left+=scale(12);q.Right=q.Left+scale(28);svgIcon(dc,q,name,ink);q=r;q.Left+=scale(32);drawText(dc,q,s,ink,font,0x25|0x8000)}}else{drawText(dc,r,s,ink,font,0x25|0x8000)}
 
}

func chooseCombo(id int){
 items:=comboValues[id];if len(items)==0{return}
 m:=call(u,"CreatePopupMenu");if m==0{return};defer call(u,"DestroyMenu",m)
 for i,s:=range items{flags:=H(0);if i==comboSelection[id]{flags=8};call(u,"AppendMenuW",m,flags,H(i+1),w(s))}
 var r Rect;call(u,"GetWindowRect",controls[id],ptr(&r));choice:=call(u,"TrackPopupMenu",m,0x100|0x80|2,H(r.Left),H(r.Bottom+3),0,hwnd,0)
 if choice>0&&int(choice)<=len(items){send(id,0x14E,choice-1,0);command(id,1)}
}
func syncEmpty(){if controls[58]==0{return};for _,x:=range []struct{list,empty int;has bool}{{29,58,len(displayedScheduleIDs)>0},{32,59,len(cfg.History)>0}}{setVisible(x.list,activeTab==1&&x.has);setVisible(x.empty,activeTab==1&&!x.has)};updateScheduleSelection()}
func updateAppPicker(){if controls[23]==0{return};needed:=selected(21)<2;for i:=110;i<=114;i++{if controls[i]!=0{call(u,"InvalidateRect",controls[i],0,0)}};setEnabled(64,needed&&appPath!="");setEnabled(23,needed);if !needed{set(24,tx("Không cần chọn ứng dụng","No application needed","无需选择应用"))}else if appPath!=""{set(24,appPath)}else{set(24,tx("Chưa chọn ứng dụng","No application selected","未选择应用"))}}

func editState(){if controls[66]==0{return};if editingID!=""{if scheduleFormCollapsed{scheduleFormCollapsed=false;set(356,tx("Thu gọn","Collapse","收起"));layoutFrame()};set(20,tx("Chỉnh sửa lịch","Edit schedule","编辑计划"));set(27,tx("Lưu thay đổi","Save changes","保存修改"));moveControl(27,198,416,526,42);if activeTab==1{setVisible(66,!scheduleFormCollapsed)}}else{set(20,tx("Tạo lịch mới","New schedule","新建计划"));set(27,tx("Thêm lịch","Add schedule","添加计划"));moveControl(27,42,416,682,42);setVisible(66,false)}}
func beginEdit(){i:=selectedList();if i<0||i>=len(cfg.Tasks){updateScheduleSelection();return};a:=cfg.Tasks[i];editingID=a.ID;selectedScheduleID=a.ID;send(21,0x14E,H(a.Action),0);send(25,0x14E,H(a.Repeat),0);appPath=a.Path;set(22,a.At.In(time.Local).Format("2006-01-02 15:04"));updateAppPicker();editState();redraw()}
