# Test-only copy. Never alter the shipped executable or call destructive commands.
import pathlib, shutil, sys
root=pathlib.Path.cwd()
out=root/'feature-work'
out.mkdir(exist_ok=True)
def replace_once(s,old,new):
    if s.count(old)!=1: raise RuntimeError('Unexpected source: '+old)
    return s.replace(old,new)
if sys.argv[1]=='windows':
    d=out/'windows'
    shutil.copytree(root/'apps/windows',d,dirs_exist_ok=True)
    p=d/'main.go';s=p.read_text(encoding='utf-8')
    s=replace_once(s,'if e:=c.Start();e!=nil{','if t.Action>=2{recordPower(c.Args);log(t,"Requested (intercepted)");return};if e:=c.Start();e!=nil{')
    p.write_text(s,encoding='utf-8')
    shutil.copyfile(root/'test/features/windows_test.go',d/'features_test.go')
else:
    p=root/'apps/macos/main.swift';s=p.read_text(encoding='utf-8')
    s=replace_once(s,'FileManager.default.homeDirectoryForCurrentUser.appendingPathComponent("Library/Application Support/KeepScreenOnNative/settings.json")','URL(fileURLWithPath: ProcessInfo.processInfo.environment["KSO_TEST_CONFIG"]!)')
    s=replace_once(s,'do { try p.run() } catch { log(task,error.localizedDescription) }','recordPower([p.executableURL!.path] + (p.arguments ?? [])); log(task,"Requested (intercepted)")')
    s=replace_once(s,'let app=NSApplication.shared\nlet delegate=Delegate()\napp.delegate=delegate\napp.setActivationPolicy(.regular)\napp.run()\n','')
    (out/'main.swift').write_text(s+'\n'+(root/'test/features/macos-harness.swift').read_text(encoding='utf-8'),encoding='utf-8')
