//go:build windows
package main
import "time"

var uiDepth int
var uiDirty bool
var positioned=map[int]Rect{}
var uiCommits,uiMoves,uiVisibilityChanges uint64
type windowChange struct{q Rect;move,visibility,on bool}
var uiChanges map[int]windowChange

func beginUI(){if uiDepth==0{uiChanges=map[int]windowChange{};uiDirty=false};uiDepth++}
func endUI(){
 if uiDepth<=0{return};uiDepth--;if uiDepth!=0{return}
 changes:=uiChanges;uiChanges=nil
 if len(changes)>0{
  batch:=call(u,"BeginDeferWindowPos",H(len(changes)))
  if batch!=0{for id,c:=range changes{batch=call(u,"DeferWindowPos",batch,controls[id],0,H(c.q.Left),H(c.q.Top),H(c.q.Right-c.q.Left),H(c.q.Bottom-c.q.Top),changeFlags(c)|0x0008);if batch==0{break}}}
  if batch!=0{if call(u,"EndDeferWindowPos",batch)==0{batch=0}}
  if batch==0{for id,c:=range changes{applyChange(id,c,0x0008)}}
  uiDirty=true
 }
 uiCommits++
 if uiDirty{uiDirty=false;redraw()}
}
func changeFlags(c windowChange)H{f:=H(0x0010|0x0004|0x0200);if !c.move{f|=3};if c.visibility{if c.on{f|=0x40}else{f|=0x80}};return f}
func applyChange(id int,c windowChange,extra H){call(u,"SetWindowPos",controls[id],0,H(c.q.Left),H(c.q.Top),H(c.q.Right-c.q.Left),H(c.q.Bottom-c.q.Top),changeFlags(c)|extra)}
func placeControl(id int,q Rect){
 if q.Right<=q.Left||q.Bottom<=q.Top||controls[id]==0{return}
 if old,ok:=positioned[id];ok&&old==q{return}
 positioned[id]=q;uiMoves++
 if uiDepth>0{c:=uiChanges[id];c.q=q;c.move=true;uiChanges[id]=c}else{applyChange(id,windowChange{q:q,move:true},0)}
}
func setVisible(id int,on bool){
 h:=controls[id];if h==0{return}
 visible:=call(u,"GetWindowLongW",h,H(0xfffffff0))&0x10000000!=0
 if uiDepth>0{c:=uiChanges[id];if c.visibility{visible=c.on};if visible==on{return};c.visibility=true;c.on=on;uiChanges[id]=c}else{if visible==on{return};applyChange(id,windowChange{visibility:true,on:on},0)}
 uiVisibilityChanges++
}
func setEnabled(id int,on bool){
 h:=controls[id];if h==0{return};if (call(u,"IsWindowEnabled",h)!=0)==on{return}
 v:=H(0);if on{v=1};call(u,"EnableWindow",h,v)
}
func syncTabVisibility(){
 for id,n:=range tabs{
  on:=n==-1||n==activeTab
  switch id{
  case 21:on=false
  case 29:on=activeTab==1&&len(displayedScheduleIDs)>0
  case 58:on=activeTab==1&&len(displayedScheduleIDs)==0
  case 32:on=activeTab==1&&len(cfg.History)>0
  case 59:on=activeTab==1&&len(cfg.History)==0
  case 66:on=activeTab==1&&editingID!=""&&!scheduleFormCollapsed
  case 55:on=activeTab==1&&wideLayout&&!scheduleFormCollapsed
  case 19:on=false
  case 355:p:=panels["power"];on=activeTab==0&&p.Bottom-p.Top>=87
  case 23,24,26,57,22,25,65,27,64,110,111,112,113,114:on=activeTab==1&&!scheduleFormCollapsed
  case 51:on=pending!=nil
  case 342,343,344,345,346,347,348,350:on=activeTab==1&&wideLayout
  case 311,312,313:on=activeTab==3&&pickerLoading
  case 302:on=activeTab==3&&!pickerLoading
  case 330,331,332:continue
  }
  setVisible(id,on)
 }
 refreshScrolls()
}
type paintState struct{DC H;Erase int32;R Rect;Restore,IncUpdate int32;Reserved [32]byte}
func paintWindow(h H){
 var p paintState;dc:=call(u,"BeginPaint",h,ptr(&p));if dc==0{return};defer call(u,"EndPaint",h,ptr(&p))
 var r Rect;call(u,"GetClientRect",h,ptr(&r));if r.Right<=0||r.Bottom<=0{return}
 mem:=call(g,"CreateCompatibleDC",dc);if mem==0{paintBackground(dc,h);return};defer call(g,"DeleteDC",mem)
 bm:=call(g,"CreateCompatibleBitmap",dc,H(r.Right),H(r.Bottom));if bm==0{paintBackground(dc,h);return};defer call(g,"DeleteObject",bm)
 old:=call(g,"SelectObject",mem,bm);defer call(g,"SelectObject",mem,old)
 paintBackground(mem,h);call(g,"BitBlt",dc,0,0,H(r.Right),H(r.Bottom),mem,0,0,0xCC0020)
}

// An input-transparent owned snapshot fades over the content only.
// The real native controls are already in the new tab and remain interactive.
const transitionDuration=360*time.Millisecond
var transitionWindow,transitionBitmap H
var transitionStart time.Time
func transitionAlpha(elapsed time.Duration)H{
 if elapsed<=0{return 255};if elapsed>=transitionDuration{return 0}
 t:=float64(elapsed)/float64(transitionDuration)
 return H(255*(1-t)*(1-t)*(1+2*t))
}
func finishTransition(){
 if transitionWindow==0{return}
 h,bm:=transitionWindow,transitionBitmap;transitionWindow,transitionBitmap=0,0
 call(u,"KillTimer",hwnd,3);call(u,"DestroyWindow",h);if bm!=0{call(g,"DeleteObject",bm)}
}
func startTransition(){
 finishTransition()
 if hwnd==0||call(u,"IsWindowVisible",hwnd)==0||call(u,"IsIconic",hwnd)!=0||call(u,"GetForegroundWindow")!=hwnd{return}
 var enabled int32
 if call(u,"SystemParametersInfoW",0x1042,0,ptr(&enabled),0)==0||enabled==0{return}
 var client Rect;call(u,"GetClientRect",hwnd,ptr(&client))
 x,y:=scale(12),scale(136);if wideLayout{x=scale(216);y=scale(86)}
 width,height:=client.Right-x-scale(12),client.Bottom-y-scale(10)
 if width<=0||height<=0{return}
 dc:=call(u,"GetDC",hwnd);if dc==0{return};defer call(u,"ReleaseDC",hwnd,dc)
 full:=call(g,"CreateCompatibleDC",dc);if full==0{return};defer call(g,"DeleteDC",full)
 fb:=call(g,"CreateCompatibleBitmap",dc,H(client.Right),H(client.Bottom));if fb==0{return};defer call(g,"DeleteObject",fb)
 old:=call(g,"SelectObject",full,fb);defer call(g,"SelectObject",full,old)
 // WM_PRINTCLIENT alone paints the background; WM_PRINT includes visible children.
 paintBackground(full,hwnd)
 call(u,"SendMessageW",hwnd,0x317,full,0x1C)
 mem:=call(g,"CreateCompatibleDC",dc);if mem==0{return};defer call(g,"DeleteDC",mem)
 bm:=call(g,"CreateCompatibleBitmap",dc,H(width),H(height));if bm==0{return}
 prev:=call(g,"SelectObject",mem,bm);ok:=call(g,"BitBlt",mem,0,0,H(width),H(height),full,H(x),H(y),0xCC0020);call(g,"SelectObject",mem,prev)
 if ok==0{call(g,"DeleteObject",bm);return}
 pos:=Point{x,y};call(u,"ClientToScreen",hwnd,ptr(&pos))
 popup:=call(u,"CreateWindowExW",0x080800A0,w("STATIC"),0,0x8000000E,H(pos.X),H(pos.Y),H(width),H(height),hwnd,0,instance,0)
 if popup==0{call(g,"DeleteObject",bm);return}
 call(u,"SendMessageW",popup,0x172,0,bm)
 if call(u,"SetLayeredWindowAttributes",popup,0,255,2)==0{call(u,"DestroyWindow",popup);call(g,"DeleteObject",bm);return}
 transitionWindow,transitionBitmap=popup,bm;transitionStart=time.Now()
 call(u,"ShowWindow",popup,4)
 if call(u,"SetTimer",hwnd,3,15,0)==0{finishTransition()}
}
func advanceTransition(){
 if transitionWindow==0{return}
 alpha:=transitionAlpha(time.Since(transitionStart))
 if alpha==0||call(u,"GetForegroundWindow")!=hwnd{finishTransition();return}
 call(u,"SetLayeredWindowAttributes",transitionWindow,0,alpha,2)
}
