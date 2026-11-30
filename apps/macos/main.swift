import AppKit
import SwiftUI
import IOKit.pwr_mgt
import ServiceManagement
import Combine

struct TaskItem: Codable, Identifiable {
    var id = UUID()
    var action: Int
    var path: String
    var at: Date
    var repeatMode: Int
}
struct Config: Codable {
    var lang = 0
    var theme = 0
    var tasks: [TaskItem] = []
    var history: [String] = []
}
final class Model: ObservableObject {
    @Published var cfg = Config()
    @Published var tab = 0
    @Published var minutes = "60"
    @Published var unlimited = false
    @Published var action = 0
    @Published var appPath = ""
    @Published var when = Date().addingTimeInterval(3600)
    @Published var repeatMode = 0
    @Published var pending: TaskItem?
    @Published var pendingUntil = Date()
    @Published var now = Date()
    @Published var started: Date?
    @Published var end: Date?
    @Published var error = ""
    @Published var login = false
    private var assertion: IOPMAssertionID = 0
    var reveal: (() -> Void)?
    var capture = CommandLine.arguments.contains("--capture")
    var timer: Timer?
    var url: URL { FileManager.default.homeDirectoryForCurrentUser.appendingPathComponent("Library/Application Support/KeepScreenOnNative/settings.json") }
    init() {
        if !capture, let d = try? Data(contentsOf: url), let v = try? JSONDecoder().decode(Config.self, from: d) { cfg = v }
        if !(0...2).contains(cfg.lang) { cfg.lang = 0 }
        if !(0...2).contains(cfg.theme) { cfg.theme = 0 }; cfg.tasks = cfg.tasks.filter { (0...4).contains($0.action) && (0...2).contains($0.repeatMode) }
        if !capture { login = SMAppService.mainApp.status == .enabled }
        timer = Timer.scheduledTimer(withTimeInterval: 0.5, repeats: true) { [weak self] _ in self?.tick() }
    }
    func t(_ vi: String, _ en: String, _ zh: String) -> String { [vi,en,zh][cfg.lang] }
    var actions: [String] { [t("Mở ứng dụng","Open app","打开应用"),t("Đóng ứng dụng","Close app","关闭应用"),t("Tắt máy","Shut down","关机"),t("Chế độ ngủ","Sleep","睡眠"),t("Khởi động lại","Restart","重启")] }
    var repeats: [String] { [t("Một lần","Once","一次"),t("Hằng ngày","Daily","每天"),t("Hằng tuần","Weekly","每周")] }
    func save() {
        if capture { return }
        do { try FileManager.default.createDirectory(at: url.deletingLastPathComponent(), withIntermediateDirectories: true)
            try JSONEncoder().encode(cfg).write(to: url, options: .atomic)
        } catch { self.error = error.localizedDescription }
    }
    func start(_ n: Int? = nil) {
        if n == nil && !unlimited && !(Int(minutes).map{(1...10080).contains($0)} ?? false) { error = "1–10080"; return }
        stop()
        let duration = n ?? (unlimited ? 0 : Int(minutes)!)
        let result = IOPMAssertionCreateWithName(kIOPMAssertionTypePreventUserIdleDisplaySleep as CFString, IOPMAssertionLevel(kIOPMAssertionLevelOn), "Keep Screen On" as CFString, &assertion)
        if result != kIOReturnSuccess { assertion = 0; error = "IOKit error: \(result)"; return }
        started = Date(); end = duration == 0 ? nil : Date().addingTimeInterval(Double(duration)*60)
    }
    func stop() { if assertion != 0 { IOPMAssertionRelease(assertion); assertion = 0 }; started = nil; end = nil }
    var clock: String {
        if started == nil { return "00:00:00" }; guard let end else { return "∞" }
        let n = max(0, Int(ceil(end.timeIntervalSince(now))))
        return String(format:"%02d:%02d:%02d",n/3600,n/60%60,n%60)
    }
    var progress: Double { guard let started, let end else { return self.started == nil ? 0 : 1 }; return max(0,min(1,end.timeIntervalSince(now)/end.timeIntervalSince(started))) }
    func selectApp() {
        let p = NSOpenPanel(); p.canChooseFiles = true; p.canChooseDirectories = false; p.allowsMultipleSelection = false; p.directoryURL = URL(fileURLWithPath:"/Applications")
        if p.runModal() == .OK, let u = p.url, u.pathExtension == "app" { appPath = u.path } else if p.url != nil { error = t("Chọn tệp .app","Select an .app bundle","请选择 .app") }
    }
    func add() {
        guard when > Date(), action >= 2 || (!appPath.isEmpty && FileManager.default.fileExists(atPath:appPath)), cfg.tasks.count < 200 else { error = t("Kiểm tra thời gian và ứng dụng","Check time and app","检查时间与应用"); return }
        cfg.tasks.append(TaskItem(action:action,path:action<2 ? appPath : "",at:when,repeatMode:repeatMode)); save()
    }
    func log(_ tsk: TaskItem,_ result: String) {
        cfg.history.insert(Date().formatted(date:.abbreviated,time:.shortened)+" · "+actions[tsk.action]+" · "+result,at:0)
        cfg.history = Array(cfg.history.prefix(100)); save()
    }
    func cancel() { if let p = pending { pending = nil; log(p,t("Đã hủy","Cancelled","已取消")) } }
    func tick() {
        now = Date()
        if let end, now >= end { stop() }
        if capture { return }
        if let p = pending, now >= pendingUntil { pending = nil; run(p) }
        if pending != nil { return }
        if let i = cfg.tasks.firstIndex(where: {$0.at <= now}) {
            let task = cfg.tasks[i]
            if task.repeatMode == 0 { cfg.tasks.remove(at:i) } else {
                var n = task.at; let days = task.repeatMode == 2 ? 7 : 1
                repeat { n = Calendar.current.date(byAdding:.day,value:days,to:n) ?? now.addingTimeInterval(86400) } while n <= now
                cfg.tasks[i].at = n
            }
            save()
            if now.timeIntervalSince(task.at)>60 { log(task,t("Quá giờ","Missed","已错过")) }
            else if task.action == 0 { run(task) }
            else { pending = task; pendingUntil = now.addingTimeInterval(60); tab = 1; reveal?() }
        }
    }
    func run(_ task: TaskItem) {
        if task.action == 0 {
            let url = URL(fileURLWithPath:task.path)
            NSWorkspace.shared.openApplication(at:url,configuration:NSWorkspace.OpenConfiguration()) { [weak self] _,e in DispatchQueue.main.async { guard let self else { return }; self.log(task,e?.localizedDescription ?? self.t("Đã gửi yêu cầu","Requested","已发送请求")) } }
        } else if task.action == 1 {
            let url = URL(fileURLWithPath:task.path).standardizedFileURL
            let matches = NSWorkspace.shared.runningApplications.filter { $0.bundleURL?.standardizedFileURL == url }
            let results = matches.map { $0.terminate() }
            log(task,matches.isEmpty ? t("Không chạy","Not running","未运行") : results.allSatisfy{$0} ? t("Đã gửi yêu cầu","Requested","已发送请求") : t("Không đóng được","Close rejected","关闭失败"))
        } else {
            stop()
            let p = Process()
            p.executableURL = URL(fileURLWithPath: task.action == 3 ? "/usr/bin/pmset" : "/usr/bin/osascript")
            p.arguments = task.action == 3 ? ["sleepnow"] : ["-e","tell application \"System Events\" to "+(task.action == 4 ? "restart" : "shut down")]
            p.terminationHandler = { [weak self] p in DispatchQueue.main.async { guard let self else { return }; self.log(task,p.terminationStatus == 0 ? self.t("Đã gửi yêu cầu","Requested","已发送请求") : "Error: \(p.terminationStatus)") } }
            do { try p.run() } catch { log(task,error.localizedDescription) }
        }
    }
    func setLogin(_ on: Bool) {
        if capture { return }
        do { if on { try SMAppService.mainApp.register() } else { try SMAppService.mainApp.unregister() } } catch { self.error = error.localizedDescription }
        login = SMAppService.mainApp.status == .enabled
    }
}
struct Content: View {
    @ObservedObject var m: Model
    var purple = Color(red:0.53,green:0.34,blue:0.91)
    var body: some View {
        VStack(alignment:.leading,spacing:16) {
            HStack(spacing:12) {
                Image(systemName:"display").font(.system(size:26,weight:.semibold)).frame(width:52,height:52).background(purple,in:RoundedRectangle(cornerRadius:15)).foregroundStyle(.white)
                VStack(alignment:.leading){Text("Keep Screen On").font(.title2.bold());Text("APPS SCHEDULE").font(.caption.monospaced()).foregroundStyle(.secondary)}
                Spacer();Text("v2.0 beta.2").font(.caption).foregroundStyle(.secondary)
            }
            Picker("",selection:$m.tab) { Text(m.t("Màn hình","Screen","屏幕")).tag(0);Text(m.t("Lịch tác vụ","Schedules","计划")).tag(1);Text(m.t("Cài đặt","Settings","设置")).tag(2) }.pickerStyle(.segmented)
            if let p=m.pending { HStack{Text(m.actions[p.action]+" · "+String(max(0,Int(ceil(m.pendingUntil.timeIntervalSince(m.now)))))+"s").foregroundStyle(.orange);Spacer();Button(m.t("Hủy tác vụ","Cancel action","取消任务")){m.cancel()}} }
            ScrollView {
                VStack(alignment:.leading,spacing:16) {
                    if m.tab == 0 { screen }
                    else if m.tab == 1 { schedule }
                    else { settings }
                    if !m.error.isEmpty { Text(m.error).foregroundStyle(.red).font(.caption) }
                }.padding(2)
            }
            Text(m.t("Đóng cửa sổ để chạy nền. Chọn Thoát trên menu bar.","Close window to run in background. Quit from menu bar.","关闭窗口后后台运行。通过菜单栏退出。")).font(.caption).foregroundStyle(.secondary)
        }.padding(24).frame(minWidth:550,minHeight:660).tint(purple).preferredColorScheme(m.cfg.theme == 2 ? nil : m.cfg.theme == 0 ? .dark : .light)
    }
    var screen: some View {
        VStack(alignment:.leading,spacing:18) {
            VStack(spacing:12){
                Text(m.started != nil ? m.t("● Đang giữ màn hình sáng","● Keeping screen on","● 正在保持亮屏") : m.t("Chưa bật giữ sáng","Screen awake is off","亮屏已关闭")).foregroundStyle(m.started != nil ? Color.green : Color.secondary)
                Text(m.clock).font(.system(size:56,weight:.semibold,design:.monospaced))
                Text(m.t("Thời gian còn lại","Time remaining","剩余时间")).font(.caption).foregroundStyle(.secondary)
                ProgressView(value:m.progress)
            }.padding(24).frame(maxWidth:.infinity).background(purple.opacity(0.13),in:RoundedRectangle(cornerRadius:20))
            Text(m.t("Giữ màn hình sáng trong","Keep screen on for","保持屏幕亮起")).font(.headline)
            HStack{ForEach([15,30,60,120],id:\.self){n in Button("\(n) "+m.t("phút","min","分钟")){m.unlimited=false;m.minutes=String(n)}.frame(maxWidth:.infinity).controlSize(.large)}}
            Button(m.t("∞ Không giới hạn","∞ Unlimited","∞ 无限制")){m.unlimited=true}.buttonStyle(.borderedProminent).tint(m.unlimited ? purple : .gray)
            HStack{Text(m.t("Tùy chỉnh","Custom","自定义"));Spacer();Button("−"){adjust(-1)};TextField("",text:Binding(get:{m.minutes},set:{m.minutes=$0;m.unlimited=false})).textFieldStyle(.roundedBorder).frame(width:90);Text(m.t("phút","min","分钟"));Button("+"){adjust(1)};Button("+15"){adjust(15)}}
            HStack{Button(m.t("Bắt đầu","Start","开始")){m.start()}.buttonStyle(.borderedProminent).controlSize(.large);Button(m.t("Dừng","Stop","停止")){m.stop()}.controlSize(.large).disabled(m.started == nil)}
        }
    }
    func adjust(_ n:Int){m.unlimited=false;m.minutes=String(max(1,min(10080,(Int(m.minutes) ?? 1)+n)))}
    var schedule: some View {
        VStack(alignment:.leading,spacing:12){
            Text(m.t("Tạo lịch mới","New schedule","新建计划")).font(.headline)
            Picker(m.t("Tác vụ","Action","任务"),selection:$m.action){ForEach(0..<5){Text(m.actions[$0]).tag($0)}}
            if m.action<2 { HStack{Button(m.t("Chọn ứng dụng","Select app","选择应用")){m.selectApp()};Text(m.appPath).lineLimit(1).foregroundStyle(.secondary)} }
            DatePicker(m.t("Thời điểm","Run at","执行时间"),selection:$m.when)
            Picker(m.t("Lặp lại","Repeat","重复"),selection:$m.repeatMode){ForEach(0..<3){Text(m.repeats[$0]).tag($0)}}
            Text(m.t("Đóng ứng dụng và tác vụ nguồn có 60 giây để hủy.","Closing apps and power actions have 60 seconds to cancel.","关闭应用和电源任务可在60秒内取消。")).font(.caption).foregroundStyle(.secondary)
            Button(m.t("Thêm lịch","Add schedule","添加计划")){m.add()}.buttonStyle(.borderedProminent)
            Divider();Text(m.t("Lịch sắp tới","Upcoming","即将执行")).font(.headline)
            ForEach(m.cfg.tasks){a in HStack{VStack(alignment:.leading){Text(m.actions[a.action]+" "+URL(fileURLWithPath:a.path).lastPathComponent);Text(a.at.formatted()+" · "+m.repeats[a.repeatMode]).font(.caption).foregroundStyle(.secondary)};Spacer();Button(m.t("Xóa","Delete","删除")){m.cfg.tasks.removeAll{$0.id==a.id};m.save()}}}
            if m.cfg.tasks.isEmpty {Text(m.t("Chưa có tác vụ","No tasks","没有任务")).foregroundStyle(.secondary)}
            Divider();Text(m.t("Nhật ký","History","记录")).font(.headline)
            ForEach(Array(m.cfg.history.enumerated()),id:\.offset){entry in Text(entry.element).font(.caption)}
        }
    }
    var settings: some View {
        VStack(alignment:.leading,spacing:16){
            Picker(m.t("Ngôn ngữ","Language","语言"),selection:Binding(get:{m.cfg.lang},set:{m.cfg.lang=$0;m.save()})){Text("Tiếng Việt").tag(0);Text("English").tag(1);Text("简体中文").tag(2)}
            Picker(m.t("Giao diện","Appearance","外观"),selection:Binding(get:{m.cfg.theme},set:{m.cfg.theme=$0;m.save()})){Text(m.t("Tối","Dark","深色")).tag(0);Text(m.t("Sáng","Light","浅色")).tag(1);Text(m.t("Theo hệ thống","System","系统")).tag(2)}
            Toggle(m.t("Khởi động khi đăng nhập","Launch at login","登录时启动"),isOn:Binding(get:{m.login},set:{m.setLogin($0)}))
            Text(m.t("Cấu hình lưu cục bộ. Lịch cần ứng dụng đang chạy.","Settings stay local. Schedules require the app to run.","设置保存在本机，计划需要应用运行。")).foregroundStyle(.secondary)
        }.padding(14)
    }
}
final class Delegate:NSObject,NSApplicationDelegate,NSWindowDelegate {
    let model=Model()
    var window:NSWindow!
    var status:NSStatusItem!
    var hosting:NSHostingView<Content>!
    func applicationDidFinishLaunching(_ notification:Notification){
        hosting=NSHostingView(rootView:Content(m:model))
        window=NSWindow(contentRect:NSRect(x:0,y:0,width:600,height:710),styleMask:[.titled,.closable,.miniaturizable,.resizable],backing:.buffered,defer:false)
        window.title="Keep Screen On – Apps Schedule";window.contentView=hosting;window.delegate=self;window.minSize=NSSize(width:550,height:660);window.center()
        status=NSStatusBar.system.statusItem(withLength:NSStatusItem.squareLength)
        status.button?.image=NSImage(systemSymbolName:"display",accessibilityDescription:"Keep Screen On")
        status.button?.image?.isTemplate=true
        let menu=NSMenu();menu.delegate=self;status.menu=menu
        model.reveal={[weak self] in self?.show()}
        show()
        if model.capture { DispatchQueue.main.asyncAfter(deadline:.now()+1){self.capture(0)} }
    }
    @objc func show(){window.makeKeyAndOrderFront(nil);NSApp.activate(ignoringOtherApps:true)}
    @objc func start(){model.start(0)}
    @objc func stop(){model.stop()}
    @objc func cancel(){model.cancel()}
    @objc func quit(){NSApp.terminate(nil)}
    func windowShouldClose(_ sender:NSWindow)->Bool{sender.orderOut(nil);return false}
    func applicationShouldHandleReopen(_ sender:NSApplication,hasVisibleWindows:Bool)->Bool{show();return true}
    func applicationWillTerminate(_ notification:Notification){model.stop();model.save()}
    func capture(_ tab:Int){
        guard tab<3 else {NSApp.terminate(nil);return}
        model.tab=tab
        DispatchQueue.main.asyncAfter(deadline:.now()+0.5){
            self.hosting.layoutSubtreeIfNeeded()
            let bounds=self.hosting.bounds
            guard let rep=self.hosting.bitmapImageRepForCachingDisplay(in:bounds) else {exit(2)}
            self.hosting.cacheDisplay(in:bounds,to:rep)
            guard let data=rep.representation(using:.png,properties:[:]) else {exit(2)}
            let dir=URL(fileURLWithPath:ProcessInfo.processInfo.environment["KSO_CAPTURE_DIR"] ?? "screenshots")
            do {try FileManager.default.createDirectory(at:dir,withIntermediateDirectories:true);try data.write(to:dir.appendingPathComponent("macos-"+["screen","schedule","settings"][tab]+".png"))}catch{exit(2)}
            self.capture(tab+1)
        }
    }
}
extension Delegate:NSMenuDelegate{
    func menuWillOpen(_ menu:NSMenu){
        menu.removeAllItems()
        for (name,action) in [(model.t("Mở cửa sổ","Open window","打开窗口"),#selector(show)),(model.t("Giữ sáng không giới hạn","Keep on indefinitely","无限亮屏"),#selector(start)),(model.t("Dừng","Stop","停止"),#selector(stop)),(model.t("Hủy tác vụ","Cancel action","取消任务"),#selector(cancel)),(model.t("Thoát","Quit","退出"),#selector(quit))] {
            let item=NSMenuItem(title:name,action:action,keyEquivalent:"");item.target=self;menu.addItem(item)
        }
    }
}
let app=NSApplication.shared
let delegate=Delegate()
app.delegate=delegate
app.setActivationPolicy(.regular)
app.run()
