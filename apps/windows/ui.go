//go:build windows
package main
import("strconv";"syscall")
type Rect struct{Left,Top,Right,Bottom int32}
type DrawItem struct{Type,ID,Item,Action,State uint32;Window,DC H;R Rect;Data H}
type MeasureItem struct{Type,ID,Item,Width,Height uint32;Data H}
var titleFont,smallFont,timerFont,sectionFont H
var comboValues=map[int][]string{}
var comboSelection=map[int]int{}
var progressValue H
func rgb(r,g,b H)H{return r|g<<8|b<<16}
func purple()H{return rgb(121,75,232)}
func muted()H{if themeDark{return rgb(169,158,193)};return rgb(103,90,124)}
func border()H{if themeDark{return rgb(60,47,81)};return rgb(217,207,234)}
func soft()H{if themeDark{return rgb(60,39,98)};return rgb(230,219,255)}
func makeFont(n,weight int)H{return call(g,"CreateFontW",H(uint32(int32(-n))),0,0,0,H(weight),0,0,0,1,0,0,5,0,w("Segoe UI"))}
func center(id int){h:=controls[id];style:=call(u,"GetWindowLongW",h,H(0xfffffff0));call(u,"SetWindowLongW",h,H(0xfffffff0),style|1)}
func centerEdit(id int){center(id)}
func fill(dc H,r Rect,c H){br:=call(g,"CreateSolidBrush",c);call(u,"FillRect",dc,ptr(&r),br);call(g,"DeleteObject",br)}
func rounded(dc H,r Rect,c,edge H,rad int){br:=call(g,"CreateSolidBrush",c);pen:=call(g,"CreatePen",0,1,edge);ob:=call(g,"SelectObject",dc,br);op:=call(g,"SelectObject",dc,pen);call(g,"RoundRect",dc,H(r.Left),H(r.Top),H(r.Right),H(r.Bottom),H(rad),H(rad));call(g,"SelectObject",dc,ob);call(g,"SelectObject",dc,op);call(g,"DeleteObject",br);call(g,"DeleteObject",pen)}
func drawText(dc H,r Rect,s string,color,f H,flags H){old:=call(g,"SelectObject",dc,f);call(g,"SetBkMode",dc,1);call(g,"SetTextColor",dc,color);call(u,"DrawTextW",dc,w(s),H(0xffffffff),ptr(&r),flags|0x800);call(g,"SelectObject",dc,old)}
func redraw(){call(u,"RedrawWindow",hwnd,0,0,0x185)}
func invalidateChoices(){for _,id:=range []int{100,101,102,103,104}{call(u,"InvalidateRect",controls[id],0,0)}}
func styleTitle(){d:=syscall.NewLazyDLL("dwmapi.dll");val:=uint32(0);if themeDark{val=1};call(d,"DwmSetWindowAttribute",hwnd,20,ptr(&val),4)}
func paintBackground(dc,h H){var r Rect;call(u,"GetClientRect",h,ptr(&r));fill(dc,r,bg());rounded(dc,Rect{24,17,68,61},purple(),purple(),15);call(u,"DrawIconEx",dc,31,24,icon,30,30,0,0,3)
 if activeTab==0{rounded(dc,Rect{24,143,576,320},panel(),border(),24)}else if activeTab==1{rounded(dc,Rect{24,139,576,406},panel(),border(),20);rounded(dc,Rect{40,302,290,344},panel(),border(),14);rounded(dc,Rect{24,411,576,539},panel(),border(),20);rounded(dc,Rect{24,548,576,644},panel(),border(),20)}else{rounded(dc,Rect{24,139,576,352},panel(),border(),20);rounded(dc,Rect{24,368,576,531},panel(),border(),20);rounded(dc,Rect{24,547,576,599},panel(),border(),20)}
}
func staticColor(dc,h H)H{c:=fg();for _,id:=range []int{5,6,19,24,26,45,53,55,56,57,58,59,62,40,44}{if controls[id]==h{c=muted()}};if h==controls[10]&&active{if themeDark{c=rgb(110,231,183)}else{c=rgb(22,126,85)}};if h==controls[50]{c=rgb(234,166,63)};call(g,"SetTextColor",dc,c);call(g,"SetBkMode",dc,2);inCard:=false;for _,id:=range []int{10,11,53,20,24,26,28,31,40,44,45,55,56,57,58,59,60,61,62}{if controls[id]==h{inCard=true}};if inCard{call(g,"SetBkColor",dc,panel());return editBrush};call(g,"SetBkColor",dc,bg());return brush}
func measure(m *MeasureItem){if m.Type==3{m.Height=32}else if m.Type==2{m.Height=29}}
func drawItem(d *DrawItem){id:=int(d.ID);r:=d.R;dc:=d.DC
 if d.Type==3||d.Type==2{
  fill(dc,r,panel());if d.State&1!=0{q:=r;q.Left+=2;q.Right-=2;q.Top+=2;q.Bottom-=2;rounded(dc,q,soft(),soft(),10)}
  if d.Item!=0xffffffff{msg:=H(0x148);if d.Type==2{msg=0x189};nmsg:=H(0x149);if d.Type==2{nmsg=0x18A};n:=send(id,nmsg,H(d.Item),0);if n<4096{b:=make([]uint16,n+1);send(id,msg,H(d.Item),ptr(&b[0]));r.Left+=9;drawText(dc,r,syscall.UTF16ToString(b),fg(),font,0x24|0x8000)}}
  if d.State&0x10!=0{call(u,"DrawFocusRect",dc,ptr(&r))};return
 }
 if d.Type!=4{return}
 if id==52{rounded(dc,r,soft(),soft(),9);if progressValue>0{r.Right=r.Left+int32(H(r.Right-r.Left)*progressValue/100);if r.Right>r.Left{rounded(dc,r,purple(),purple(),9)}};return}
 fill(dc,r,bg());if id==23||id==27||id==30||id==43||id==21||id==25||id==41||id==42{fill(dc,r,panel())}
 col,edge,ink:=panel(),border(),fg()
 chosen:=id>=2&&id<=4&&activeTab==id-2
 if id>=100&&id<=103&&!unlimited{n,_:=strconv.Atoi(get(12));chosen=n==[]int{15,30,60,120}[id-100]}
 if id==104&&unlimited{chosen=true}
 if chosen{col=soft();edge=purple()}
 if id==17||id==27{col=purple();edge=purple();ink=rgb(255,255,255)}
 if id==51{col=rgb(127,66,29);edge=rgb(185,111,55);ink=rgb(255,255,255)}
 if d.State&1!=0{col=soft();ink=fg()}
 if d.State&4!=0{ink=muted()}
 rounded(dc,r,col,edge,14)
 s:=get(id)
 if _,ok:=comboValues[id];ok{
   q:=r;q.Left+=15;q.Right-=40;drawText(dc,q,s,ink,font,0x24|0x8000)
   x:=r.Right-21;y:=(r.Top+r.Bottom)/2
   pen:=call(g,"CreatePen",0,2,muted());old:=call(g,"SelectObject",dc,pen)
   call(g,"MoveToEx",dc,H(x-5),H(y-2),0);call(g,"LineTo",dc,H(x),H(y+3));call(g,"LineTo",dc,H(x+5),H(y-2))
   call(g,"SelectObject",dc,old);call(g,"DeleteObject",pen)
 }else if id==43{
   q:=r;q.Left+=15;q.Right-=75;drawText(dc,q,s,ink,font,0x24|0x8000)
   mid:=(r.Top+r.Bottom)/2;sw:=Rect{r.Right-62,mid-12,r.Right-15,mid+12};col:=border();if cfg.Login{col=purple()};rounded(dc,sw,col,col,24)
   left:=sw.Left+3;if cfg.Login{left=sw.Right-21};rounded(dc,Rect{left,mid-9,left+18,mid+9},rgb(255,255,255),rgb(255,255,255),18)
 }else{drawText(dc,r,s,ink,font,0x25|0x8000)}
 if d.State&0x10!=0{r.Left+=4;r.Top+=4;r.Right-=4;r.Bottom-=4;call(u,"DrawFocusRect",dc,ptr(&r))}
}

func chooseCombo(id int){
 items:=comboValues[id];if len(items)==0{return}
 m:=call(u,"CreatePopupMenu");if m==0{return};defer call(u,"DestroyMenu",m)
 for i,s:=range items{flags:=H(0);if i==comboSelection[id]{flags=8};call(u,"AppendMenuW",m,flags,H(i+1),w(s))}
 var r Rect;call(u,"GetWindowRect",controls[id],ptr(&r));choice:=call(u,"TrackPopupMenu",m,0x100|0x80|2,H(r.Left),H(r.Bottom+3),0,hwnd,0)
 if choice>0&&int(choice)<=len(items){send(id,0x14E,choice-1,0);command(id,1)}
}
func syncEmpty(){if controls[58]==0{return};for _,x:=range []struct{list,empty int;has bool}{{29,58,len(cfg.Tasks)>0},{32,59,len(cfg.History)>0}}{l,e:=H(0),H(0);if activeTab==1{if x.has{l=5}else{e=5}};call(u,"ShowWindow",controls[x.list],l);call(u,"ShowWindow",controls[x.empty],e)};call(u,"EnableWindow",controls[30],map[bool]H{true:1,false:0}[len(cfg.Tasks)>0])}
func updateAppPicker(){if controls[23]==0{return};needed:=selected(21)<2;call(u,"EnableWindow",controls[23],map[bool]H{true:1,false:0}[needed]);if !needed{set(24,tx("Không cần chọn ứng dụng","No application needed","无需选择应用"))}else if appPath!=""{set(24,appPath)}else{set(24,tx("Chưa chọn ứng dụng","No application selected","未选择应用"))}}
