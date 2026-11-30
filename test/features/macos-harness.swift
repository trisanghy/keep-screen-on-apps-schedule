var commands: [[String]] = []
func recordPower(_ args: [String]) { commands.append(args) }
func check(_ name:String,_ ok:Bool){if !ok{print("FAIL "+name);exit(2)};print("PASS "+name)}
let app=NSApplication.shared
app.setActivationPolicy(.regular)
let m=Model();m.timer?.invalidate();m.cfg=Config();m.cfg.lang=1
m.minutes="188";m.start()
check("custom duration and actual IOKit assertion",m.started != nil && m.end != nil && abs(m.end!.timeIntervalSince(m.started!)-11280)<1)
m.stop();check("stop releases active state",m.started==nil && m.end==nil)
m.start(0);check("unlimited",m.started != nil && m.end==nil);m.stop()
m.start(1);m.end=Date().addingTimeInterval(-1);m.tick();check("timer expiry",m.started==nil)
for i in 0...2 {m.cfg.lang=i;check("language "+String(i),m.actions.count==5 && m.t("vi","en","zh")==["vi","en","zh"][i])}
m.cfg.lang=1
for i in 0...2 {m.cfg.theme=i;check("theme state "+String(i),m.cfg.theme==i)}
for i in 0...2 {m.tab=i;check("tab state "+String(i),m.tab==i)}
m.action=2;m.when=Date().addingTimeInterval(3600);m.repeatMode=0;m.add();check("add schedule",m.cfg.tasks.count==1);m.cfg.tasks.removeAll();m.save();check("delete schedule",m.cfg.tasks.isEmpty)
for a in [2,3,4] {
 m.cfg.tasks=[TaskItem(action:a,path:"",at:Date().addingTimeInterval(-1),repeatMode:0)];m.tick()
 check("power warning "+m.actions[a],m.pending?.action==a && m.pendingUntil.timeIntervalSinceNow>58)
 let n=commands.count;m.cancel();check("cancel "+m.actions[a],m.pending==nil && commands.count==n)
 m.cfg.tasks=[TaskItem(action:a,path:"",at:Date().addingTimeInterval(-1),repeatMode:0)];m.start(0);m.tick();m.pendingUntil=Date().addingTimeInterval(-1);m.tick()
 check("dispatch "+m.actions[a],commands.count==n+1 && m.pending==nil && m.started==nil && m.cfg.tasks.isEmpty)
 let actual=commands.last!
 switch a {case 2:check("shutdown command",actual==["/usr/bin/osascript","-e","tell application \"System Events\" to shut down"]);case 3:check("sleep command",actual==["/usr/bin/pmset","sleepnow"]);default:check("restart command",actual==["/usr/bin/osascript","-e","tell application \"System Events\" to restart"])}
}
let n=commands.count;m.cfg.tasks=[TaskItem(action:2,path:"",at:Date().addingTimeInterval(-120),repeatMode:0)];m.tick();check("missed task",m.pending==nil && m.cfg.tasks.isEmpty && commands.count==n)
for mode in [1,2]{m.cfg.tasks=[TaskItem(action:2,path:"",at:Date().addingTimeInterval(-1),repeatMode:mode)];m.tick();check("recurrence "+String(mode),m.cfg.tasks.count==1 && m.cfg.tasks[0].at>Date());m.cancel();m.cfg.tasks=[]}
m.cfg.lang=1;m.cfg.theme=1;m.save()
let restored=try JSONDecoder().decode(Config.self,from:Data(contentsOf:m.url))
check("persist settings and history",restored.lang==1 && restored.theme==1 && !restored.history.isEmpty)
m.stop()
print("POWER COMMANDS INTERCEPTED BEFORE OS EXECUTION")
