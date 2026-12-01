# Instrument a disposable copy only. Production source and release binaries are unchanged.
from pathlib import Path
root=Path.cwd()
out=root/'visual-work';out.mkdir(exist_ok=True)
s=(root/'apps/macos/main.swift').read_text()
def once(old,new):
    global s
    if s.count(old)!=1: raise RuntimeError('Unexpected source '+old)
    s=s.replace(old,new)
once('FileManager.default.homeDirectoryForCurrentUser.appendingPathComponent("Library/Application Support/KeepScreenOnNative/settings.json")','URL(fileURLWithPath: ProcessInfo.processInfo.environment["KSO_TEST_CONFIG"]!)')
once('do { try p.run() } catch { log(task,error.localizedDescription) }','visualPowerCommands.append([p.executableURL!.path] + (p.arguments ?? [])); log(task,"Requested (intercepted)")')
once('.environment(\.colorScheme,dark ? .dark : .light)', '''.environment(\\.colorScheme,dark ? .dark : .light)
        .onReceive(NotificationCenter.default.publisher(for:Notification.Name("KSOVisualAction"))) { note in
            guard let action=note.object as? String else {return}
            switch action {
            case "edit": if let task=m.cfg.tasks.first {edit(task)}
            case "submit": submit()
            case "cancel-edit": editing=nil
            case "minus": adjust(-1)
            case "plus": adjust(1)
            case "plus15": adjust(15)
            default: break
            }
        }''')
once('window=NSWindow(contentRect:', 'window=VisualWindow(contentRect:')
once('let app=NSApplication.shared\nlet delegate=Delegate()\napp.delegate=delegate\napp.setActivationPolicy(.regular)\napp.run()\n','')
(out/'main.swift').write_text(s+'\n'+(root/'test/visual/macos-harness.swift').read_text())
