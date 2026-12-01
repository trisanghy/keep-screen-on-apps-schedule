//go:build windows
package main
import("strings";"path/filepath")
var suppressScheduleSearch bool
func scheduleQuery()string{if controls[345]==0{return ""};return strings.TrimSpace(get(345))}
func foldSchedule(s string)string{return strings.Map(func(c rune)rune{for _,g:=range []struct{chars string;plain rune}{{"àáảãạăằắẳẵặâầấẩẫậ",'a'},{"èéẻẽẹêềếểễệ",'e'},{"ìíỉĩị",'i'},{"òóỏõọôồốổỗộơờớởỡợ",'o'},{"ùúủũụưừứửữự",'u'},{"ỳýỷỹỵ",'y'},{"đ",'d'}}{if strings.ContainsRune(g.chars,c){return g.plain}};return c},strings.ToLower(s))}
func scheduleDescription(t Task)string{app:="";if t.Path!=""{app=" · "+filepath.Base(t.Path)};return t.At.Format("2006-01-02 15:04")+" · "+actions()[t.Action]+app+" · "+repeats()[t.Repeat]}
func scheduleMatches(t Task,query string)bool{hay:=foldSchedule(scheduleDescription(t)+" "+t.Path);for _,word:=range strings.Fields(foldSchedule(query)){if !strings.Contains(hay,word){return false}};return true}
func textExtent(dc H,s string,f H)int32{if s==""{return 0};old:=call(g,"SelectObject",dc,f);defer call(g,"SelectObject",dc,old);q:=Rect{};call(u,"DrawTextW",dc,w(s),H(0xffffffff),ptr(&q),0x400|0x20|0x800);return q.Right-q.Left}
func scheduleButtonWidths()(int32,int32,int32){
 dc:=call(u,"GetDC",hwnd);if dc==0{return 138,106,76};defer call(u,"ReleaseDC",hwnd,dc)
 width:=func(id int,minimum,pad int32)int32{n:=unscale(textExtent(dc,get(id),font))+pad;if n<minimum{return minimum};return n}
 return width(340,138,44),width(68,106,24),width(30,76,24)
}
func drawIconLabel(dc H,r Rect,name,s string,ink,f H){
 textW:=textExtent(dc,s,f);avail:=r.Right-r.Left;iconW,gap:=scale(20),scale(7)
 if textW+iconW+gap+scale(16)>avail{drawText(dc,r,s,ink,f,0x25|0x8000);return}
 left:=r.Left+(avail-textW-iconW-gap)/2
 svgIcon(dc,Rect{left,r.Top,left+iconW,r.Bottom},name,ink)
 drawText(dc,Rect{left+iconW+gap,r.Top,r.Right-scale(6),r.Bottom},s,ink,f,0x24|0x8000)
}
func drawScheduleRow(d *DrawItem){
 r,dc:=d.R,d.DC;fill(dc,r,panel());if d.Item==0xffffffff||int(d.Item)>=len(displayedScheduleIDs){return}
 id:=displayedScheduleIDs[d.Item];var task Task;found:=false;for _,t:=range cfg.Tasks{if t.ID==id{task=t;found=true;break}};if !found{return}
 if d.State&1!=0||markedSchedules[id]{q:=r;q.Left+=2;q.Right-=2;q.Top+=2;q.Bottom-=2;rounded(dc,q,soft(),purple(),10)}
 if !wideLayout||r.Bottom-r.Top<scale(40){q:=r;q.Left+=scale(10);q.Right-=scale(6);drawText(dc,q,scheduleDescription(task),fg(),font,0x24|0x8000);return}
 drawTaskActions(dc,r,id);q:=Rect{r.Left+scale(30),r.Top,r.Left+scale(56),r.Bottom};name:=[]string{"play","stop","power","moon","restart"}[task.Action]
 if task.Path!=""{ico:=appIcon(task.Path);if ico!=0{call(u,"DrawIconEx",dc,H(q.Left),H((q.Top+q.Bottom-scale(26))/2),ico,H(scale(26)),H(scale(26)),0,0,3)}else{svgIcon(dc,q,name,fg())}}else{svgIcon(dc,q,name,fg())}
 title:=actions()[task.Action];if task.Path!=""{title+=" · "+filepath.Base(task.Path)}
 q=Rect{r.Left+scale(65),r.Top+scale(2),r.Right-scale(78),r.Top+scale(24)};drawText(dc,q,title,fg(),font,0x24|0x8000)
 q.Top=q.Bottom;q.Bottom=r.Bottom-scale(2);drawText(dc,q,task.At.Format("2006-01-02 15:04")+"  ·  "+repeats()[task.Repeat],muted(),smallFont,0x24|0x8000)
}
