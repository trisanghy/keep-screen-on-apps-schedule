# Disposable test copy; no changes to production executable.
from pathlib import Path
import shutil
root=Path.cwd()
out=root/'visual-win-work'
shutil.copytree(root/'apps/windows',out,dirs_exist_ok=True)
p=out/'main.go'
s=p.read_text(encoding='utf-8')
def once(old,new):
    global s
    if s.count(old)!=1: raise RuntimeError("Unexpected source: "+old)
    s=s.replace(old,new)
once('if e:=c.Start();e!=nil{','if t.Action>=2{visualCommands=append(visualCommands,append([]string{},c.Args...));log(t,"Requested (intercepted)");return};if e:=c.Start();e!=nil{')
once('func message(s string){call(u,"MessageBoxW",hwnd,w(s),w("Keep Screen On"),0x40)}','func message(s string){visualMessage=s;set(50,s)}')
# Exercise real registry API using an isolated value name rather than the release's value.
s=s.replace('"/v","KeepScreenOn"','"/v","KeepScreenOnVisualTest"')
p.write_text(s,encoding='utf-8')
shutil.copyfile(root/'test/visual/windows-harness.go',out/'visual_test.go')
