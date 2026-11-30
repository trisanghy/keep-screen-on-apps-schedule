//go:build windows
package main
import("syscall";"math";"runtime")
var gdip=syscall.NewLazyDLL("gdiplus.dll")
var gdipToken H
type gdipInput struct{Version uint32;Callback H;NoThread,NoCodecs int32}
func initGdip()bool{if runtime.GOARCH!="amd64"{return false};if gdipToken!=0{return true};in:=gdipInput{Version:1};return call(gdip,"GdiplusStartup",ptr(&gdipToken),ptr(&in),0)==0&&gdipToken!=0}
func fp(n float32)H{return H(math.Float32bits(n))}
func argb(c H)H{return 0xff000000|((c&255)<<16)|(c&0xff00)|((c>>16)&255)}
func graphics(dc H)H{if !initGdip(){return 0};var gr H;if call(gdip,"GdipCreateFromHDC",dc,ptr(&gr))!=0{return 0};call(gdip,"GdipSetSmoothingMode",gr,4);call(gdip,"GdipSetPixelOffsetMode",gr,4);return gr}
func smoothPath(r Rect,rad int)H{var p H;if call(gdip,"GdipCreatePath",0,ptr(&p))!=0{return 0};x,y:=float32(r.Left)+0.5,float32(r.Top)+0.5;ww,hh:=float32(r.Right-r.Left)-1,float32(r.Bottom-r.Top)-1;d:=float32(scale(int32(rad)));if d>ww{d=ww};if d>hh{d=hh};if d<1{call(gdip,"GdipAddPathRectangle",p,fp(x),fp(y),fp(ww),fp(hh));return p};for _,a:=range [][3]float32{{x,y,180},{x+ww-d,y,270},{x+ww-d,y+hh-d,0},{x,y+hh-d,90}}{call(gdip,"GdipAddPathArc",p,fp(a[0]),fp(a[1]),fp(d),fp(d),fp(a[2]),fp(90))};call(gdip,"GdipClosePathFigure",p);return p}
func smoothRound(dc H,r Rect,c,edge H,rad int)bool{if r.Right<=r.Left||r.Bottom<=r.Top{return true};gr:=graphics(dc);if gr==0{return false};defer call(gdip,"GdipDeleteGraphics",gr);p:=smoothPath(r,rad);if p==0{return false};defer call(gdip,"GdipDeletePath",p);var br,pen H;call(gdip,"GdipCreateSolidFill",argb(c),ptr(&br));if br!=0{call(gdip,"GdipFillPath",gr,br,p);call(gdip,"GdipDeleteBrush",br)};if c!=edge{call(gdip,"GdipCreatePen1",argb(edge),fp(1),2,ptr(&pen));if pen!=0{call(gdip,"GdipDrawPath",gr,pen,p);call(gdip,"GdipDeletePen",pen)}};return br!=0}
type pointF struct{X,Y float32}
func smoothGradient(dc H,r Rect,top,bottom,edge H,rad int)bool{if r.Right<=r.Left||r.Bottom<=r.Top{return true};gr:=graphics(dc);if gr==0{return false};defer call(gdip,"GdipDeleteGraphics",gr);p:=smoothPath(r,rad);if p==0{return false};defer call(gdip,"GdipDeletePath",p);a,b:=pointF{float32(r.Left),float32(r.Top)},pointF{float32(r.Left),float32(r.Bottom)};var br H;if call(gdip,"GdipCreateLineBrush",ptr(&a),ptr(&b),argb(top),argb(bottom),0,ptr(&br))!=0{return false};call(gdip,"GdipFillPath",gr,br,p);call(gdip,"GdipDeleteBrush",br);var pen H;call(gdip,"GdipCreatePen1",argb(edge),fp(1),2,ptr(&pen));if pen!=0{call(gdip,"GdipDrawPath",gr,pen,p);call(gdip,"GdipDeletePen",pen)};return true}
func smoothSVG(dc H,r Rect,name string,ink H)bool{
 gr:=graphics(dc);if gr==0{return false};defer call(gdip,"GdipDeleteGraphics",gr)
 size:=float32(scale(20));if w:=float32(r.Right-r.Left);w<size{size=w};if h:=float32(r.Bottom-r.Top);h<size{size=h};if size<=0{return true}
 x,y:=(float32(r.Left+r.Right)-size)/2,(float32(r.Top+r.Bottom)-size)/2
 var pen H;if call(gdip,"GdipCreatePen1",argb(ink),fp(size*1.65/24),2,ptr(&pen))!=0{return false};defer call(gdip,"GdipDeletePen",pen);call(gdip,"GdipSetPenStartCap",pen,2);call(gdip,"GdipSetPenEndCap",pen,2);call(gdip,"GdipSetPenLineJoin",pen,2)
 for _,line:=range svgGeometry(name){p:=make([]pointF,len(line));for i,q:=range line{p[i]=pointF{x+float32(q.X)*size/24,y+float32(q.Y)*size/24}};call(gdip,"GdipDrawLines",gr,pen,ptr(&p[0]),H(len(p)))}
 return true
}
