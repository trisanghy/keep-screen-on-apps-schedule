//go:build windows
package main
// Paint each owner-drawn control off-screen, then present it once.
func bufferOwnerDraw(d *DrawItem){
 r:=d.R;w,h:=r.Right-r.Left,r.Bottom-r.Top;if w<=0||h<=0{return}
 mem:=call(g,"CreateCompatibleDC",d.DC);if mem==0{drawItemDirect(d);return};defer call(g,"DeleteDC",mem)
 bm:=call(g,"CreateCompatibleBitmap",d.DC,H(w),H(h));if bm==0{drawItemDirect(d);return};defer call(g,"DeleteObject",bm)
 old:=call(g,"SelectObject",mem,bm);defer call(g,"SelectObject",mem,old)
 // Keep row coordinates intact; copy the final buffer using physical coordinates.
 call(g,"SetViewportOrgEx",mem,H(-r.Left),H(-r.Top),0)
 copyItem:=*d;copyItem.DC=mem;drawItemDirect(&copyItem)
 call(g,"BitBlt",d.DC,H(r.Left),H(r.Top),H(w),H(h),mem,H(r.Left),H(r.Top),0xCC0020)
}
func suspendList(id int)func(){h:=controls[id];visible:=call(u,"IsWindowVisible",h)!=0;if !visible{return func(){}};call(u,"SendMessageW",h,0xB,0,0);return func(){call(u,"SendMessageW",h,0xB,1,0);call(u,"InvalidateRect",h,0,0)}}
var historyDrawn []string
func replaceHistoryRows(){same:=len(historyDrawn)==len(cfg.History);if same{for i,s:=range cfg.History{if s!=historyDrawn[i]{same=false;break}}};if same{return};resume:=suspendList(32);defer resume();send(32,0x184,0,0);for _,s:=range cfg.History{send(32,0x180,0,w(s))};historyDrawn=append(historyDrawn[:0],cfg.History...)}
