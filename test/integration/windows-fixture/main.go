//go:build windows
package main
import("os";"path/filepath";"syscall";"unsafe";"runtime";"time")
var u=syscall.NewLazyDLL("user32.dll");var k=syscall.NewLazyDLL("kernel32.dll")
func call(d *syscall.LazyDLL,n string,a ...uintptr)uintptr{r,_,_:=d.NewProc(n).Call(a...);return r}
func w(s string)uintptr{return uintptr(unsafe.Pointer(syscall.StringToUTF16Ptr(s)))}
type WC struct{Size,Style uint32;Proc uintptr;ClsExtra,WndExtra int32;Instance,Icon,Cursor,Brush uintptr;Menu,Class,Small uintptr}
type Msg struct{Wnd uintptr;Message uint32;W,L uintptr;Time uint32;X,Y int32;Private uint32}
var dir string
func mark(n string){if e:=os.WriteFile(filepath.Join(dir,n),[]byte(time.Now().UTC().Format(time.RFC3339Nano)),0600);e!=nil{panic(e)}}
func wnd(h uintptr,m uint32,a,b uintptr)uintptr{switch m{case 0x10:mark("fixture-closed.txt");call(u,"DestroyWindow",h);return 0;case 2:call(u,"PostQuitMessage",0);return 0};return call(u,"DefWindowProcW",h,uintptr(m),a,b)}
func main(){runtime.LockOSThread();p,_:=os.Executable();dir=filepath.Dir(p);i:=call(k,"GetModuleHandleW",0);cl:=w("KSOIntegrationFixture");wc:=WC{Proc:syscall.NewCallback(wnd),Instance:i,Class:cl,Cursor:call(u,"LoadCursorW",0,32512)};wc.Size=uint32(unsafe.Sizeof(wc));if call(u,"RegisterClassExW",uintptr(unsafe.Pointer(&wc)))==0{os.Exit(2)};h:=call(u,"CreateWindowExW",0,cl,w("Keep Screen On test fixture"),0x10CF0000,100,100,380,180,0,0,i,0);if h==0{os.Exit(3)};mark("fixture-opened.txt");var m Msg;for int32(call(u,"GetMessageW",uintptr(unsafe.Pointer(&m)),0,0,0))>0{call(u,"TranslateMessage",uintptr(unsafe.Pointer(&m)));call(u,"DispatchMessageW",uintptr(unsafe.Pointer(&m)))}}
