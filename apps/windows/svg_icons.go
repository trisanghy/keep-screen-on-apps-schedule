//go:build windows
package main
import("embed";"encoding/xml";"strconv";"strings")
//go:embed icons/*.svg
var svgAssets embed.FS
type svgLine struct{Points string `xml:"points,attr"`}
type svgDoc struct{Lines []svgLine `xml:"polyline"`}
var svgCache=map[string][][]Point{}
func svgGeometry(name string)[][]Point{if p,ok:=svgCache[name];ok{return p};b,e:=svgAssets.ReadFile("icons/"+name+".svg");if e!=nil{return nil};var d svgDoc;if xml.Unmarshal(b,&d)!=nil{return nil};out:=[][]Point{};for _,l:=range d.Lines{pts:=[]Point{};for _,pair:=range strings.Fields(l.Points){v:=strings.Split(pair,",");if len(v)!=2{continue};x,e:=strconv.Atoi(v[0]);y,f:=strconv.Atoi(v[1]);if e==nil&&f==nil{pts=append(pts,Point{int32(x),int32(y)})}};if len(pts)>1{out=append(out,pts)}};svgCache[name]=out;return out}
func svgIcon(dc H,r Rect,name string,ink H){if smoothSVG(dc,r,name,ink){return};size:=scale(20);if r.Right-r.Left<size{size=r.Right-r.Left};if r.Bottom-r.Top<size{size=r.Bottom-r.Top};if size<=0{return};x:=(r.Left+r.Right-size)/2;y:=(r.Top+r.Bottom-size)/2;stroke:=scale(2);if stroke<1{stroke=1};pen:=call(g,"CreatePen",0,H(stroke),ink);prev:=call(g,"SelectObject",dc,pen);defer call(g,"DeleteObject",pen);defer call(g,"SelectObject",dc,prev);for _,line:=range svgGeometry(name){p:=make([]Point,len(line));for i,q:=range line{p[i]=Point{x+q.X*size/24,y+q.Y*size/24}};call(g,"Polyline",dc,ptr(&p[0]),H(len(p)))}}
