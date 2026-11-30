//go:build windows
package main
import("syscall";"unsafe")
var scrollToList=map[int]int{330:29,331:32,332:302}
var scrollCallback H
func setupScrolls(){
 if scrollCallback==0{scrollCallback=syscall.NewCallback(scrollSubclass)}
 for bar,list:=range scrollToList{button(bar,tabs[list],"","","",0,0,10,10);call(cc,"SetWindowSubclass",controls[list],scrollCallback,H(list),0);call(cc,"SetWindowSubclass",controls[bar],scrollCallback,H(bar),0)}
}
func scrollInfo(id int)(top,count,visible int){top=int(send(id,0x18E,0,0));count=int(send(id,0x18B,0,0));var r Rect;call(u,"GetClientRect",controls[id],ptr(&r));height:=int(send(id,0x1A1,0,0));if height<1{height=int(scale(29))};if height<1{height=1};visible=int(r.Bottom-r.Top)/height;if visible<1{visible=1};if count<0{count=0};if top<0{top=0};return}
func refreshScrolls(){for bar,list:=range scrollToList{if controls[bar]==0{continue};q,ok:=actualRects[list];v:=H(0);_,count,visible:=scrollInfo(list);if ok&&tabs[list]==activeTab&&count>visible&&!(list==302&&pickerLoading){v=5;d:=scaledRect(box(q.Right+5,q.Top,10,q.Bottom-q.Top));call(u,"MoveWindow",controls[bar],H(d.Left),H(d.Top),H(d.Right-d.Left),H(d.Bottom-d.Top),1)};call(u,"ShowWindow",controls[bar],v);call(u,"InvalidateRect",controls[bar],0,0)}}
func scrollList(id,top int){_,count,visible:=scrollInfo(id);max:=count-visible;if max<0{max=0};if top<0{top=0};if top>max{top=max};send(id,0x197,H(top),0);call(u,"InvalidateRect",controls[id],0,0);refreshScrolls()}
func scrollSubclass(h H,msg uint32,a,b,id,ref H)H{
 n:=int(id)
 if list,ok:=scrollToList[n];ok{
  if msg==0x201||msg==0x200&&a&1!=0{if msg==0x201{call(u,"SetCapture",h)};var r Rect;call(u,"GetClientRect",h,ptr(&r));_,count,visible:=scrollInfo(list);y:=int(int16(b>>16));height:=int(r.Bottom);if height>0{scrollList(list,y*(count-visible)/height)};return 0}
  if msg==0x202{call(u,"ReleaseCapture");return 0}
 }else if msg==0x20A{top,_,_:=scrollInfo(n);delta:=int(int16(a>>16));scrollList(n,top-delta/120*3);return 0}
 result:=call(cc,"DefSubclassProc",h,H(msg),a,b)
 if msg==0x101||msg==0x202||msg==0x115{refreshScrolls()}
 if msg==0x82{call(cc,"RemoveWindowSubclass",h,scrollCallback,id)}
 return result
}
func drawScroll(d *DrawItem){id:=scrollToList[int(d.ID)];r:=d.R;fill(d.DC,r,panel());top,count,visible:=scrollInfo(id);if count<=visible{return};track:=r.Bottom-r.Top;thumb:=track*int32(visible)/int32(count);if thumb<scale(14){thumb=scale(14)};if thumb>track{thumb=track};y:=r.Top+(track-thumb)*int32(top)/int32(count-visible);rounded(d.DC,r,soft(),soft(),10);rounded(d.DC,Rect{r.Left+1,y,r.Right-1,y+thumb},muted(),muted(),10)}
var _=unsafe.Sizeof(0)
