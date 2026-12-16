final class VisualWindow: NSWindow {
    override func constrainFrameRect(_ frameRect:NSRect,to screen:NSScreen?)->NSRect {frameRect}
}
var visualPowerCommands:[[String]]=[]
var visualResults:[[String:String]]=[]
let visualApp=NSApplication.shared
let visualDelegate=Delegate()
let reportDir=URL(fileURLWithPath:ProcessInfo.processInfo.environment["KSO_VISUAL_DIR"]!)
let fixture=URL(fileURLWithPath:ProcessInfo.processInfo.environment["KSO_VISUAL_FIXTURE"]!)
func record(_ name:String,_ result:String,_ detail:String=""){
    visualResults.append(["test":name,"result":result,"detail":detail])
    print("\(result) \(name) \(detail)")
    if let data=try? JSONSerialization.data(withJSONObject:visualResults,options:[.prettyPrinted,.sortedKeys]) {try? data.write(to:reportDir.appendingPathComponent("results.json"),options:.atomic)}
}
func check(_ name:String,_ ok:Bool,_ detail:String=""){record(name,ok ? "PASS":"FAIL",detail)}
@MainActor func pause(_ seconds:Double=0.4) async {try? await Task.sleep(nanoseconds:UInt64(seconds*1_000_000_000))}
@MainActor func shot(_ name:String) async {
    await pause()
    let view=visualDelegate.hosting!
    view.layoutSubtreeIfNeeded()
    guard let rep=view.bitmapImageRepForCachingDisplay(in:view.bounds) else {record("screenshot "+name,"FAIL");return}
    view.cacheDisplay(in:view.bounds,to:rep)
    guard let data=rep.representation(using:.png,properties:[:]) else {record("screenshot "+name,"FAIL");return}
    do {try data.write(to:reportDir.appendingPathComponent(name+".png"));print("IMAGE "+name)}catch{record("screenshot "+name,"FAIL",error.localizedDescription)}
}
@MainActor func ui(_ name:String) async {NotificationCenter.default.post(name:Notification.Name("KSOVisualAction"),object:name);await pause(0.15)}
@MainActor func waitFor(_ seconds:Double,_ condition:()->Bool) async ->Bool {
    let until=Date().addingTimeInterval(seconds)
    while Date()<until {if condition(){return true};await pause(0.25)}
    return condition()
}
@MainActor func suite() async {
    let d=visualDelegate,m=d.model
    let scrollFixture=NSScrollView(frame:NSRect(x:0,y:0,width:240,height:150))
    scrollFixture.scrollerStyle = .legacy
    scrollFixture.hasVerticalScroller=true;scrollFixture.hasHorizontalScroller=true
    scrollFixture.borderType = .bezelBorder
    let document=NSView(frame:NSRect(x:0,y:0,width:400,height:800))
    scrollFixture.documentView=document
    KSONativeScrollChrome.strip(in:scrollFixture)
    scrollFixture.contentView.scroll(to:NSPoint(x:0,y:100))
    scrollFixture.reflectScrolledClipView(scrollFixture.contentView)
    check("native scroll chrome removed, scrolling retained",scrollFixture.scrollerStyle == .overlay && !scrollFixture.hasVerticalScroller && !scrollFixture.hasHorizontalScroller && scrollFixture.borderType == .noBorder && scrollFixture.contentView.bounds.origin.y>0)
    m.timer?.invalidate()
    m.cfg=Config();m.cfg.lang=0;m.cfg.theme=0;m.tab=0
    d.window.setContentSize(NSSize(width:850,height:850));d.window.center()
    await shot("01-idle")
    check("wide layout matches Windows breakpoint",Content.usesWideLayout(CGSize(width:1180,height:710)) && !Content.usesWideLayout(CGSize(width:1179,height:900)) && !Content.usesWideLayout(CGSize(width:1400,height:709)))
    check("borderless titlebar retains native controls",d.window.titlebarAppearsTransparent && d.window.styleMask.contains(.fullSizeContentView) && d.window.standardWindowButton(.closeButton) != nil)
    if let zoom=d.window.standardWindowButton(.zoomButton),let parent=zoom.superview{
        let right=parent.convert(zoom.frame,to:nil).maxX
        check("compact header clears native window controls",22+Content.headerControlReserve>=right+8 && Content.headerTop>=10 && Content.headerTop<=14 && Content.headerHeight<=44,"native controls right edge: \(right)")
    }else{check("compact header retains zoom control",false)}
    d.window.setContentSize(NSSize(width:1440,height:900))
    await pause(0.4)
    d.hosting.layoutSubtreeIfNeeded()
    check("wide content available",Content.usesWideLayout(d.hosting.bounds.size),"\(d.hosting.bounds.size)")
    for i in 0..<3{m.tab=i;await shot("00-wide-"+["screen","schedule","settings"][i])}
    d.window.setContentSize(NSSize(width:850,height:850));m.tab=0;await pause(0.3)
    check("compact layout returns after resize",!Content.usesWideLayout(d.hosting.bounds.size))
    let powerFixture=MacPowerSnapshot.parse("Battery Power:\n displaysleep 5\n sleep 10\nAC Power:\n displaysleep 15\n sleep 30")
    check("power parse AC and battery",powerFixture.values == [5,15,10,30])
    check("power summary labels distinguish battery and AC",powerFixture.batteryDisplay==5 && powerFixture.acDisplay==15 && powerFixture.batterySleep==10 && powerFixture.acSleep==30)
    let powerView=Content(m:m)
    check("unknown power value remains unknown",powerView.powerText(nil)=="—")
    check("zero is never, not unknown",powerView.powerText(0)==m.t("Không bao giờ","Never","从不"))
    let oldPower=m.power,oldTasks=m.cfg.tasks
    d.window.setContentSize(NSSize(width:1440,height:900));m.tab=0
    await pause(0.4)
    for lang in 0..<3 {
        m.cfg.lang=lang;m.cfg.theme=0
        m.power=powerFixture
        m.cfg.tasks=[]
        await shot("02-power-card-wide-lang-"+String(lang))
    }
    m.cfg.lang=0;m.cfg.theme=1
    m.power=MacPowerSnapshot(batteryDisplay:0,acDisplay:15,batterySleep:nil,acSleep:30)
    m.cfg.tasks=[TaskItem(action:2,path:"",at:Date().addingTimeInterval(3600),repeatMode:0)]
    await shot("02-power-card-wide-light")
    m.cfg.theme=0;m.power=powerFixture
    d.window.setContentSize(NSSize(width:850,height:1100))
    await pause(0.3)
    await shot("02-power-card-compact")
    m.power=oldPower;m.cfg.tasks=oldTasks;m.cfg.lang=0;m.cfg.theme=0
    d.window.setContentSize(NSSize(width:850,height:850))
    await pause(0.3)
    let sourcePlist = NSDictionary(contentsOfFile: "apps/macos/Info.plist")
    let expectedVersion = sourcePlist?["CFBundleShortVersionString"] as? String
    check("debug contains version",expectedVersion.map { version in m.debugReport().components(separatedBy: "\n").contains("Version: "+version) } ?? false)
    let previousConfig=try! JSONDecoder().decode(Config.self,from:Data("{\"lang\":0,\"theme\":0,\"tasks\":[],\"history\":[]}".utf8))
    check("legacy config migration",previousConfig.accent==nil && Model.validateBackup(previousConfig))
    m.cfg.accent=2;m.cfg.zoom=110;m.cfg.sort=1
    let backup=try! JSONDecoder().decode(Config.self,from:JSONEncoder().encode(m.cfg))
    check("advanced settings backup roundtrip",backup.accent==2 && backup.zoom==110 && backup.sort==1)
    m.cfg=Config()
    await shot("01-power-and-dashboard")
    check("status menu detached by default",d.status.menu == nil && !d.statusExpanded)
    m.minutes="15";m.unlimited=false
    let initialLength=d.status.length
    let nativeGlyphSize=d.status.button?.image?.size
    check("compact menu slot allocated at launch",initialLength==d.statusSlotWidth && nativeGlyphSize==d.statusIdleCanvasSize && initialLength<40)
    d.toggleStatus()
    check("left-click starts assertion immediately",m.started != nil)
    var stableGeometry=true
    for _ in 0..<20{await pause(0.025);stableGeometry = stableGeometry && abs(d.status.length-((d.status.button?.image?.size.width ?? 0)+d.statusPadding))<0.1}
    check("blur animation settles",!d.statusIsAnimating)
    check("all expansion frames fit slot to image",stableGeometry)
    check("left-click starts configured timer",d.statusExpanded && m.started != nil && m.end != nil && abs(m.end!.timeIntervalSince(m.started!)-900)<1 && d.status.length>initialLength && d.status.menu == nil)
    check("expanded countdown indicator",d.statusCountdown.hasPrefix("14:") || d.statusCountdown.hasPrefix("15:"))
    d.toggleStatus()
    check("second left-click releases assertion immediately",m.started==nil)
    stableGeometry=true
    for _ in 0..<20{await pause(0.025);stableGeometry = stableGeometry && abs(d.status.length-((d.status.button?.image?.size.width ?? 0)+d.statusPadding))<0.1}
    check("all collapse frames fit slot to image",stableGeometry)
    check("original monitor canvas size restored",d.status.button?.image?.size==nativeGlyphSize)
    check("second left-click releases assertion and restores original icon",m.started==nil && m.end==nil && !d.statusExpanded && d.status.length==initialLength && d.status.menu == nil)
    d.toggleStatus()
    check("third left-click restarts configured duration",m.started != nil && m.end != nil && abs(m.end!.timeIntervalSince(m.started!)-900)<1)
    d.toggleStatus();m.unlimited=true;d.toggleStatus()
    check("left-click respects configured unlimited mode",d.statusCountdown=="∞" && m.started != nil && m.end==nil && d.status.button?.image != nil)
    await pause(0.50)
    check("unlimited status fits compact pill",d.status.length>initialLength && d.status.length<60 && abs(d.status.length-((d.status.button?.image?.size.width ?? 0)+d.statusPadding))<0.1)
    d.toggleStatus();m.unlimited=false
    m.start(1);m.end=Date().addingTimeInterval(-1);m.tick();d.refreshStatus()
    await pause(0.50)
    check("expiry automatically restores compact status",!d.statusExpanded && d.status.length==initialLength)
    check("duration preferences persisted",m.cfg.durationMinutes==15 && m.cfg.keepUnlimited==false)
    d.toggleStatus();d.toggleStatus();d.toggleStatus();d.toggleStatus()
    await pause(0.50)
    check("rapid toggles converge to compact state",m.started==nil && !d.statusIsAnimating && d.status.length==initialLength)
    m.minutes="60"
    d.menuWillOpen(d.statusMenu)
    check("right-click menu contains all five original actions",d.statusMenu.items.map{$0.action} == [#selector(Delegate.show),#selector(Delegate.start),#selector(Delegate.stop),#selector(Delegate.cancel),#selector(Delegate.quit)].map{Optional($0)})
    d.status.menu=d.statusMenu;d.menuDidClose(d.statusMenu)
    check("menu detaches after closing",d.status.menu == nil)
    for n in [15,30,60,120] {
        m.minutes=String(n);m.unlimited=false;m.start();m.tick()
        check("preset \(n)",m.started != nil && m.end != nil && abs(m.end!.timeIntervalSince(m.started!)-Double(n*60))<1)
        await shot("02-preset-\(n)");m.stop()
    }
    m.minutes="188";m.unlimited=false;m.start();m.tick()
    check("custom 188 minutes IOKit",m.started != nil && m.end != nil && abs(m.end!.timeIntervalSince(m.started!)-11280)<1)
    await shot("03-custom-188-running")
    let first=m.clock;await pause(1.2);m.tick();check("countdown advances",m.clock != first)
    await shot("04-countdown")
    m.stop();check("stop",m.started==nil && m.end==nil);await shot("05-stopped")
    m.minutes="60";await ui("minus");await ui("plus");await ui("plus15");check("minus plus plus15 handlers",m.minutes=="75");await shot("06-adjust-buttons")
    m.unlimited=true;m.start();m.tick();check("unlimited IOKit",m.started != nil && m.end==nil && m.clock=="∞");await shot("07-unlimited");m.stop()
    m.minutes="0";m.unlimited=false;m.error="";m.start();check("invalid duration rejected",m.started==nil && !m.error.isEmpty);await shot("08-invalid-duration");m.error=""
    m.start(1);m.end=Date().addingTimeInterval(-1);m.tick();check("expiry releases assertion",m.started==nil);await shot("09-expired")
    m.tab=1;m.cfg.tasks=[];m.cfg.history=[];m.action=0;m.appPath="";m.when=Date().addingTimeInterval(3600);m.repeatMode=0
    await shot("10-schedule-empty")
    m.add();check("missing app rejected",m.cfg.tasks.isEmpty && !m.error.isEmpty);await shot("11-missing-app");m.error=""
    m.appPath=fixture.path;await shot("12-app-selected")
    m.add();check("add open schedule",m.cfg.tasks.count==1 && m.cfg.tasks.first?.action==0);await shot("13-open-added")
    let id=m.cfg.tasks.first!.id
    await ui("edit");await shot("14-edit-form")
    m.when=Date().addingTimeInterval(7200);m.repeatMode=1;await ui("submit")
    check("edit existing schedule handler",m.cfg.tasks.count==1 && m.cfg.tasks.first?.id==id && m.cfg.tasks.first?.repeatMode==1 && (m.cfg.tasks.first?.at.timeIntervalSinceNow ?? 0)>7100)
    await shot("15-edit-saved")
    await ui("edit");m.repeatMode=2;await ui("cancel-edit");check("cancel edit preserves saved schedule",m.cfg.tasks.first?.repeatMode==1);await shot("16-edit-cancelled")
    m.cfg.tasks.removeAll{$0.id==id};m.save();check("delete schedule model",m.cfg.tasks.isEmpty);await shot("17-deleted")
    m.appPath="";check("clear app state",m.appPath.isEmpty);await shot("18-app-cleared")
    m.when=Date().addingTimeInterval(-60);m.action=2;m.add();check("past date rejected",m.cfg.tasks.isEmpty && !m.error.isEmpty);await shot("19-past-date");m.error=""
    // Real application launch/quit, using an isolated fixture, never user apps.
    let marker=fixture.deletingLastPathComponent()
    let opened=marker.appendingPathComponent("fixture-opened.txt"),closed=marker.appendingPathComponent("fixture-closed.txt")
    m.action=0;m.appPath=fixture.path;m.repeatMode=0;m.when=Date().addingTimeInterval(2);m.add();await shot("20-open-scheduled")
    await pause(2.2);m.tick()
    let openOK=await waitFor(12){FileManager.default.fileExists(atPath:opened.path) && m.cfg.history.contains{$0.contains("Đã gửi yêu cầu")}}
    check("real scheduled launch fixture",openOK);await shot("21-open-result")
    m.action=1;m.when=Date().addingTimeInterval(60);m.add();await shot("22-close-scheduled")
    m.tick();check("close warning",m.pending?.action==1 && m.pendingUntil.timeIntervalSinceNow>57)
    await shot("23-close-warning")
    check("fixture stays running during warning",NSWorkspace.shared.runningApplications.contains{$0.bundleURL?.standardizedFileURL==fixture.standardizedFileURL} && !FileManager.default.fileExists(atPath:closed.path))
    // Advance only the warning deadline here; release CI already tested real 60 s.
    m.tick(at:m.pendingUntil)
    let closeOK=await waitFor(12){FileManager.default.fileExists(atPath:closed.path) && !NSWorkspace.shared.runningApplications.contains{$0.bundleURL?.standardizedFileURL==fixture.standardizedFileURL}}
    check("real graceful close fixture (accelerated warning)",closeOK);await shot("24-close-result")
    for a in [2,3,4] {
        let name=["","","shutdown","sleep","restart"][a]
        m.action=a;m.repeatMode=0;m.when=Date().addingTimeInterval(60);m.add();await shot("25-\(name)-scheduled")
        m.tick();check("\(name) warning",m.pending?.action==a && m.pendingUntil.timeIntervalSinceNow>57);await shot("26-\(name)-warning")
        let count=visualPowerCommands.count;m.cancel()
        check("\(name) cancel",m.pending==nil && visualPowerCommands.count==count);await shot("27-\(name)-cancelled")
        m.when=Date().addingTimeInterval(30);m.add();m.tick();m.start(0);m.tick(at:m.pendingUntil)
        let expected=a==3 ? ["/usr/bin/pmset","sleepnow"] : ["/usr/bin/osascript","-e","tell application \"System Events\" to "+(a==4 ? "restart" : "shut down")]
        check("\(name) safe routing",visualPowerCommands.count==count+1 && visualPowerCommands.last==expected && m.started==nil,"OS execution intercepted")
        await shot("28-\(name)-intercepted")
    }
    for mode in [1,2] {
        m.action=2;m.repeatMode=mode;m.when=Date().addingTimeInterval(30);m.add();m.tick();let due=m.cfg.tasks[0].at;m.cancel()
        check("repeat \(mode)",m.cfg.tasks.count==1 && m.cfg.tasks[0].at>due);await shot("29-repeat-\(mode)");m.cfg.tasks=[]
    }
    m.cfg.tasks=[TaskItem(action:2,path:"",at:Date().addingTimeInterval(-120),repeatMode:0)];let count=visualPowerCommands.count;m.tick()
    check("missed schedule",m.cfg.tasks.isEmpty && m.pending==nil && visualPowerCommands.count==count);await shot("30-missed")
    m.tab=2
    for lang in 0...2 {m.cfg.lang=lang;m.save();check("language \(lang)",m.t("vi","en","zh")==["vi","en","zh"][lang]);await shot("31-language-\(lang)")}
    m.cfg.lang=0
    for theme in KSOTheme.legacyOrder.indices {m.cfg.theme=theme;m.save();check("theme \(theme)",m.cfg.theme==theme);await shot("32-theme-\(theme)")}
    m.cfg.theme=1;m.tab=0;await shot("33-light-screen");m.tab=1;await shot("34-light-schedule")
    m.cfg.theme=0;m.tab=2;m.save()
    if let bytes=try? Data(contentsOf:m.url),let config=try? JSONDecoder().decode(Config.self,from:bytes){check("persistent settings and history",config.theme==0 && config.lang==0 && !config.history.isEmpty)}else{check("persistent settings",false)}
    // Test real AppKit menu construction and callbacks, not mouse automation.
    let menu=d.statusMenu;d.menuWillOpen(menu)
    check("native menu bar item",d.status.button?.image != nil && menu.items.count==5)
    d.start();check("menu start",m.started != nil && m.end==nil);m.tab=0;await shot("35-menu-start")
    d.stop();check("menu stop",m.started==nil)
    _=d.windowShouldClose(d.window);check("hide window without quitting",!d.window.isVisible)
    d.show();await pause();check("reopen from menu callback",d.window.isVisible);await shot("36-menu-reopen")
    m.tab=2;await shot("37-login-setting")
    record("login at actual logout/login","NOT_TESTED","Requires a persistent user session and a signed installed app")
    record("native file chooser interaction","NOT_TESTED","Fixture path assigned programmatically; actual open/close verified")
    record("physical sleep shutdown restart","NOT_TESTED","Power calls intercepted before OS execution")
    record("physical display idle timeout","NOT_TESTED","IOKit assertions actually created; physical panel not observed")
    record("menu bar mouse interaction and screen capture","NOT_TESTED","NSStatusItem and callbacks verified, screenshots are app content")
    record("edit/delete via physical click","NOT_TESTED","Edit/save/cancel invoked through same view handlers; deletion through model")
    m.stop();m.cfg.tasks=[];m.save()
    let fail=visualResults.contains{$0["result"]=="FAIL"}
    print("VISUAL SUITE DONE");exit(fail ? 1:0)
}
try FileManager.default.createDirectory(at:reportDir,withIntermediateDirectories:true)
visualApp.delegate=visualDelegate
visualApp.setActivationPolicy(.regular)
DispatchQueue.main.asyncAfter(deadline:.now()+1){Task { @MainActor in await suite() }}
visualApp.run()
