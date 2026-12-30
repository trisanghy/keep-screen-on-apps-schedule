var commands: [[String]] = []
func recordPower(_ args: [String]) { commands.append(args) }
func check(_ name:String,_ ok:Bool){if !ok{print("FAIL "+name);exit(2)};print("PASS "+name)}
check("automation granted",AutomationPermission.from(0) == .granted)
check("automation needs consent",AutomationPermission.from(-1744) == .needsConsent)
check("automation denied",AutomationPermission.from(-1743) == .denied)
check("automation unknown",AutomationPermission.from(-600) == .unavailable)
let app=NSApplication.shared
app.setActivationPolicy(.regular)
let m=Model();m.timer?.invalidate();m.cfg=Config();m.cfg.lang=1
m.minutes="188";m.start()
check("custom duration and actual IOKit assertion",m.started != nil && m.end != nil && abs(m.end!.timeIntervalSince(m.started!)-11280)<1)
m.stop();check("stop releases active state",m.started==nil && m.end==nil)
m.start(0);check("unlimited",m.started != nil && m.end==nil);m.stop()
for n in [15,30,60,120] {
 m.startPreset(n)
 check("instant preset "+String(n),m.started != nil && m.end != nil && !m.unlimited && m.minutes==String(n) && abs(m.end!.timeIntervalSince(m.started!)-Double(n*60))<1)
}
m.startPreset(0);check("instant unlimited replaces timed session",m.started != nil && m.end==nil && m.unlimited)
m.startPreset(15);check("instant timed replaces unlimited",m.started != nil && m.end != nil && !m.unlimited)
m.stop()
m.start(1);m.end=Date().addingTimeInterval(-1);m.tick();check("timer expiry",m.started==nil)
for i in 0...2 {m.cfg.lang=i;check("language "+String(i),m.actions.count==5 && m.t("vi","en","zh")==["vi","en","zh"][i])}
let dateFixture=Date(timeIntervalSince1970:1796202000)
var dateStrings=Set<String>()
for i in 0...2 {
 m.cfg.lang=i
 let expected=DateFormatter(); expected.locale=Locale(identifier:["vi_VN","en_US","zh_CN"][i]); expected.dateStyle = .medium; expected.timeStyle = .short
 let displayed=m.formatDate(dateFixture)
 check("localized schedule date "+String(i),m.uiLocale.identifier==expected.locale.identifier && displayed==expected.string(from:dateFixture))
 dateStrings.insert(displayed)
}
check("distinct date display for VI EN ZH",dateStrings.count==3)
m.cfg.lang=1
check("20 OCP palettes",Set(KSOTheme.names).count==20 && Set(KSOTheme.names)==Set(KSOTheme.legacyOrder))
for i in KSOTheme.legacyOrder.indices {m.cfg.theme=i;check("theme state "+String(i),m.themeName==KSOTheme.legacyOrder[i] && Model.validateBackup(m.cfg))}
check("theme schemes",KSOTheme.scheme("System")==nil && KSOTheme.scheme("Ivory") == .light && KSOTheme.scheme("UE Violet") == .dark)
m.selectTheme("Ocean");m.applyCustomAccent([0.2,0.4,0.6])
check("custom accent",m.selectedAccent=="Custom" && m.cfg.customRGB==[0.2,0.4,0.6])
m.applyCustomAccent([1,2,3]);check("reject invalid color",m.cfg.customRGB==[0.2,0.4,0.6])
let customRoundtrip=try JSONDecoder().decode(Config.self,from:JSONEncoder().encode(m.cfg))
check("custom color persists",customRoundtrip.customRGB==[0.2,0.4,0.6])
m.selectTheme("Graphite");check("theme restores palette accent",m.selectedAccent=="Theme")
check("login hide default",m.hideAtLogin)
check("hide on login",Model.startsHidden(arguments:[],loginEvent:true,hasLaunchEvent:true,loginEnabled:true,hideAtLogin:true))
check("hide eventless login",Model.startsHidden(arguments:[],loginEvent:false,hasLaunchEvent:false,loginEnabled:true,hideAtLogin:true))
check("manual open shows window",!Model.startsHidden(arguments:[],loginEvent:false,hasLaunchEvent:true,loginEnabled:true,hideAtLogin:true))
check("login hide disabled",!Model.startsHidden(arguments:[],loginEvent:true,hasLaunchEvent:true,loginEnabled:true,hideAtLogin:false))
check("capture opens window",!Model.startsHidden(arguments:["--capture"],loginEvent:true,hasLaunchEvent:true,loginEnabled:true,hideAtLogin:true))
m.setHideAtLogin(false)
let loginRoundtrip=try JSONDecoder().decode(Config.self,from:JSONEncoder().encode(m.cfg))
check("persist login window preference",loginRoundtrip.hideAtLogin==false)
check("default hide after start enabled",m.hideAfterStart)
m.setHideAfterStart(false)
var hideRequests=0
m.hideWindowAfterStart={hideRequests+=1}
m.start(1);check("disabled hide preference",m.started != nil && hideRequests==0);m.stop()
m.setHideAfterStart(true)
let hideRoundtrip=try JSONDecoder().decode(Config.self,from:JSONEncoder().encode(m.cfg))
check("persist hide after start preference",hideRoundtrip.hideAfterStart==true)
m.minutes="invalid";m.unlimited=false;m.start()
check("invalid start leaves window visible",m.started==nil && hideRequests==0)
m.minutes="15";m.start()
check("successful start hides window without stopping assertion",m.started != nil && m.end != nil && hideRequests==1)
m.startPreset(30);check("preset also hides window",m.started != nil && hideRequests==2)
m.startPreset(0);check("unlimited also hides window",m.started != nil && m.end==nil && hideRequests==3)
m.stop();m.setHideAfterStart(false);m.hideWindowAfterStart=nil
for i in 0...2 {m.tab=i;check("tab state "+String(i),m.tab==i)}
m.action=2;m.when=Date().addingTimeInterval(3600);m.repeatMode=0;m.add();check("add schedule",m.cfg.tasks.count==1);m.cfg.tasks.removeAll();m.save();check("delete schedule",m.cfg.tasks.isEmpty)
for a in [2,3,4] {
 m.cfg.tasks=[TaskItem(action:a,path:"",at:Date().addingTimeInterval(60),repeatMode:0)];m.tick()
 check("power warning "+m.actions[a],m.pending?.action==a && m.pendingUntil.timeIntervalSinceNow>58)
 let n=commands.count;m.cancel();check("cancel "+m.actions[a],m.pending==nil && commands.count==n)
 m.cfg.tasks=[TaskItem(action:a,path:"",at:Date().addingTimeInterval(60),repeatMode:0)];m.start(0);m.tick();m.tick(at:m.cfg.tasks[0].at)
 check("dispatch "+m.actions[a],commands.count==n+1 && m.pending==nil && m.started==nil && m.cfg.tasks.isEmpty)
 let actual=commands.last!
 switch a {case 2:check("shutdown command",actual==["/usr/bin/osascript","-e","tell application \"System Events\" to shut down"]);case 3:check("sleep command",actual==["/usr/bin/pmset","sleepnow"]);default:check("restart command",actual==["/usr/bin/osascript","-e","tell application \"System Events\" to restart"])}
}
let n=commands.count;m.cfg.tasks=[TaskItem(action:2,path:"",at:Date().addingTimeInterval(-120),repeatMode:0)];m.tick();check("missed task",m.pending==nil && m.cfg.tasks.isEmpty && commands.count==n)
for mode in [1,2]{m.cfg.tasks=[TaskItem(action:2,path:"",at:Date().addingTimeInterval(30),repeatMode:mode)];m.tick();let due=m.cfg.tasks[0].at;m.cancel();check("recurrence "+String(mode),m.cfg.tasks.count==1 && m.cfg.tasks[0].at>due);m.cfg.tasks=[]}
// Manual update priority must bypass queued work without issuing power commands.
let priorityStart=Date(), beforePriority=commands.count
let recurring=TaskItem(action:2,path:"",at:priorityStart.addingTimeInterval(20),repeatMode:1)
let later=TaskItem(action:3,path:"",at:priorityStart.addingTimeInterval(600),repeatMode:0)
m.cfg.tasks=[recurring,later];m.tick(at:priorityStart)
check("manual update precondition queued schedule",m.pending?.id==recurring.id)
m.start(0);m.beginManualUpdatePriority(at:priorityStart)
check("manual update bypasses active and queued work",m.manualUpdatePriority && m.pending==nil && commands.count==beforePriority)
check("manual update preserves recurring and future schedules",m.cfg.tasks.count==2 && m.cfg.tasks.contains{$0.id==recurring.id && $0.at>recurring.at} && m.cfg.tasks.contains{$0.id==later.id && $0.at==later.at})
let during=TaskItem(action:4,path:"",at:priorityStart.addingTimeInterval(40),repeatMode:0)
m.cfg.tasks.append(during);m.tick(at:priorityStart.addingTimeInterval(41))
check("manual update skips due work without dispatch",commands.count==beforePriority && !m.cfg.tasks.contains{$0.id==during.id})
m.finishManualUpdatePriority(at:priorityStart.addingTimeInterval(42))
check("scheduler resumes after update",!m.manualUpdatePriority && m.cfg.tasks.contains{$0.id==later.id})
m.stop();m.cfg.tasks=[]
m.cfg.lang=1;m.cfg.theme=1;m.save()
let restored=try JSONDecoder().decode(Config.self,from:Data(contentsOf:m.url))
check("persist settings and history",restored.lang==1 && restored.theme==1 && !restored.history.isEmpty)
m.stop()
print("POWER COMMANDS INTERCEPTED BEFORE OS EXECUTION")
