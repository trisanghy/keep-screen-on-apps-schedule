import AppKit
import CoreImage
import SwiftUI
import IOKit.pwr_mgt
import ServiceManagement
import Combine
import UserNotifications
import UniformTypeIdentifiers

struct TaskItem: Codable, Identifiable {
    var id = UUID()
    var action: Int
    var path: String
    var at: Date
    var repeatMode: Int
}
struct ResultStats: Codable {
    var requested=0, failed=0, missed=0, cancelled=0
}
struct Config: Codable {
    var lang = 0
    var vietnameseDefaultV1: Bool? = nil
    var theme = 0
    var tasks: [TaskItem] = []
    var history: [String] = []
    var accent: Int? = nil
    var zoom: Int? = nil
    var sort: Int? = nil
    var notify: Bool? = nil
    var stats: ResultStats? = nil
    var durationMinutes: Int? = nil
    var keepUnlimited: Bool? = nil
}
final class Model: ObservableObject {
    @Published var cfg = Config()
    @Published var tab = 0
    @Published var minutes = "60" {
        didSet {
            if let n=Int(minutes),(1...10080).contains(n),cfg.durationMinutes != n {cfg.durationMinutes=n;save()}
        }
    }
    @Published var unlimited = false {
        didSet {if cfg.keepUnlimited != unlimited {cfg.keepUnlimited=unlimited;save()}}
    }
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
    @Published var power = MacPowerSnapshot()
    @Published var powerBusy = false
    @Published var powerMessage = ""
    @Published var apps: [AppEntry] = []
    @Published var appsLoading = false
    var lastPowerRead = Date.distantPast
    var powerReading = false
    var expectedPower: [Int?]?
    var manualTask: TaskItem?
    var manualDeadline = Date.distantPast
    var trace: [String] = []
    private var assertion: IOPMAssertionID = 0
    var reveal: (() -> Void)?
    var capture = CommandLine.arguments.contains("--capture")
    var timer: Timer?
    var url: URL { FileManager.default.homeDirectoryForCurrentUser.appendingPathComponent("Library/Application Support/KeepScreenOnNative/settings.json") }
    init() {
        var migratedLanguage = false
        if !capture, let d = try? Data(contentsOf: url), let v = try? JSONDecoder().decode(Config.self, from: d) {
            cfg = v
            if cfg.vietnameseDefaultV1 != true {
                if cfg.lang == 1 { cfg.lang = 0 }
                cfg.vietnameseDefaultV1 = true
                migratedLanguage = true
            }
        } else { cfg.vietnameseDefaultV1 = true }
        if !(0...2).contains(cfg.lang) { cfg.lang = 0 }
        if !(0...2).contains(cfg.theme) { cfg.theme = 0 }; cfg.tasks = cfg.tasks.filter { (0...4).contains($0.action) && (0...2).contains($0.repeatMode) }
        if let n=cfg.durationMinutes,(1...10080).contains(n){minutes=String(n)}
        unlimited=cfg.keepUnlimited ?? false
        if !capture { login = SMAppService.mainApp.status == .enabled; if migratedLanguage { save() } }
        timer = Timer.scheduledTimer(withTimeInterval: 0.5, repeats: true) { [weak self] _ in self?.tick() }
    }
    func t(_ vi: String, _ en: String, _ zh: String) -> String { [vi,en,zh][cfg.lang] }
    var uiLocale: Locale { Locale(identifier: ["vi_VN","en_US","zh_CN"][cfg.lang]) }
    func formatDate(_ value: Date) -> String {
        let formatter=DateFormatter(); formatter.locale=uiLocale; formatter.dateStyle = .medium; formatter.timeStyle = .short
        return formatter.string(from:value)
    }
    var actions: [String] { [t("Mở ứng dụng","Open app","打开应用"),t("Đóng ứng dụng","Close app","关闭应用"),t("Tắt máy","Shut down","关机"),t("Chế độ ngủ","Sleep","睡眠"),t("Khởi động lại","Restart","重启")] }
    var repeats: [String] { [t("Một lần","Once","一次"),t("Hằng ngày","Daily","每天"),t("Hằng tuần","Weekly","每周")] }
    func save() {
        if capture { return }
        cfg.vietnameseDefaultV1 = true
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
        let detail = tsk.path.isEmpty ? "" : " · "+URL(fileURLWithPath:tsk.path).lastPathComponent
        var stats=cfg.stats ?? ResultStats()
        if result==t("Quá giờ","Missed","已错过"){stats.missed+=1}
        else if result==t("Đã hủy","Cancelled","已取消"){stats.cancelled+=1}
        else if result==t("Đã gửi yêu cầu","Requested","已发送请求") || result.hasPrefix("Requested ("){stats.requested+=1}
        else if result != t("Không chạy","Not running","未运行"){stats.failed+=1}
        cfg.stats=stats
        let entry=formatDate(Date())+" · "+actions[tsk.action]+detail+" · "+result
        cfg.history.insert(entry,at:0); debugTrace(entry)
        if cfg.notify == true && !capture {
            let n=UNMutableNotificationContent();n.title="Keep Screen On";n.body=actions[tsk.action]+detail+" · "+result
            UNUserNotificationCenter.current().add(UNNotificationRequest(identifier:UUID().uuidString,content:n,trigger:nil))
        }
        cfg.history = Array(cfg.history.prefix(100)); save()
    }
    func consume(_ task: TaskItem, at date: Date) -> Bool {
        guard let i = cfg.tasks.firstIndex(where: {$0.id == task.id && $0.at == task.at}) else { return false }
        if task.repeatMode == 0 { cfg.tasks.remove(at:i) } else {
            var n = task.at; let days = task.repeatMode == 2 ? 7 : 1
            repeat { n = Calendar.current.date(byAdding:.day,value:days,to:n) ?? date.addingTimeInterval(86400) } while n <= date
            cfg.tasks[i].at = n
        }
        save(); return true
    }
    func updateWarning(_ date: Date, revealWindow: Bool) {
        let previous = pending
        pending = cfg.tasks.filter { $0.action != 0 && $0.at > date && $0.at.timeIntervalSince(date) <= 60 }.min { $0.at < $1.at }
        if let task=manualTask, manualDeadline>date, pending == nil || manualDeadline < pending!.at {
            pending=task;pendingUntil=manualDeadline
        } else if let task=pending {pendingUntil=task.at}
        if let task=pending, revealWindow && (previous?.id != task.id || previous?.at != task.at) {tab=1;reveal?()}
    }
    func cancel() {
        if let p = pending {
            if manualTask?.id==p.id && pendingUntil==manualDeadline {manualTask=nil}
            else {_ = consume(p, at:p.at)}
            pending=nil;log(p,t("Đã hủy","Cancelled","已取消"));updateWarning(Date(),revealWindow:false)
        }
    }
    func tick(at date: Date = Date()) {
        now = date
        if let end, now >= end { stop() }
        if capture { return }
        if let task=manualTask,date>=manualDeadline {manualTask=nil;run(task)}
        for task in cfg.tasks.filter({ $0.at <= date }) {
            guard consume(task, at:date) else { continue }
            debugTrace("Scheduled lag: \(Int(date.timeIntervalSince(task.at)*1000)) ms")
            if date.timeIntervalSince(task.at)>60 { log(task,t("Quá giờ","Missed","已错过")) }
            else { run(task) }
        }
        updateWarning(date, revealWindow:true)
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

struct CoffeeButton: ButtonStyle {
    var selected: Bool = false
    var prominent: Bool = false
    var dark: Bool = true
    @Environment(\.macAccent) private var accent
    @Environment(\.isEnabled) private var enabled
    func makeBody(configuration: Configuration) -> some View {
        let normal = dark ? Color(red:0.16,green:0.12,blue:0.25) : Color.white
        let chosen = accent.opacity(dark ? 0.48 : 0.18)
        let colors = prominent ? [accent,accent.opacity(0.78)] : [selected ? chosen : normal,selected ? chosen : normal]
        return configuration.label
            .font(.system(size:14,weight:.semibold))
            .foregroundStyle(prominent ? Color.white : dark ? Color(red:0.97,green:0.94,blue:1) : Color(red:0.19,green:0.12,blue:0.29))
            .padding(.horizontal,12).frame(minHeight:40)
            .background(LinearGradient(colors:colors,startPoint:.topLeading,endPoint:.bottomTrailing),in:RoundedRectangle(cornerRadius:11))
            .overlay(RoundedRectangle(cornerRadius:11).strokeBorder(selected || prominent ? accent.opacity(0.9) : accent.opacity(dark ? 0.28 : 0.20),lineWidth:1))
            .opacity(enabled ? (configuration.isPressed ? 0.72 : 1) : 0.45)
            .scaleEffect(configuration.isPressed ? 0.98 : 1)
    }
}
struct Content: View {
    @ObservedObject var m: Model
    @Environment(\.colorScheme) private var systemScheme
    @State private var editing: UUID?
    @FocusState private var minuteFocus: Bool
    @State private var collapsed=false
    @State private var search=""
    @State private var marked=Set<UUID>()
    @State private var showDelete=false
    @State private var showClear=false
    @State private var showPicker=false
    @State private var appSearch=""
    @State private var runningOnly=false
    @State private var showPower=false
    @State private var showUpdates=false
    @State private var powerInputs=["","","",""]
    @State private var powerBaseline=MacPowerSnapshot()
    @State private var copied=false
    @State private var confirmImport=false
    @State private var importedConfig: Config?
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    var dark: Bool { m.cfg.theme == 2 ? systemScheme == .dark : m.cfg.theme == 0 }
    var accent: Color { macAccent(m.cfg.accent ?? 0) }
    var ink: Color { dark ? Color(red:0.97,green:0.95,blue:1) : Color(red:0.18,green:0.12,blue:0.28) }
    var muted: Color { dark ? Color(red:0.76,green:0.70,blue:0.86) : Color(red:0.39,green:0.33,blue:0.48) }
    var field: Color { dark ? Color(red:0.16,green:0.12,blue:0.25) : .white }
    var edge: Color { accent.opacity(dark ? 0.42 : 0.26) }
    var background: LinearGradient { LinearGradient(colors: dark ? [Color(red:0.12,green:0.075,blue:0.21),Color(red:0.065,green:0.05,blue:0.125)] : [Color(red:0.98,green:0.96,blue:1),Color(red:0.93,green:0.90,blue:0.98)],startPoint:.topLeading,endPoint:.bottomTrailing) }
    var actionIcons: [String] { ["play.fill","stop.fill","power","moon.fill","arrow.clockwise"] }
    var tabs: [String] { [m.t("Màn hình","Screen","屏幕"),m.t("Lịch tác vụ","Schedules","计划任务"),m.t("Cài đặt","Settings","设置")] }
    static func usesWideLayout(_ size:CGSize)->Bool {size.width>=1180 && size.height>=710}
    var body: some View {
        GeometryReader { g in
            let wide=Self.usesWideLayout(g.size)
            VStack(alignment:.leading,spacing:15) {
                header
                if wide {
                    HStack(alignment:.top,spacing:16){
                        wideNavigation.frame(width:196)
                        dashboardContent(wide:true,width:max(0,g.size.width-256),height:max(0,g.size.height-150))
                    }.frame(maxHeight:.infinity,alignment:.top)
                }else{
                    navigation
                    dashboardContent(wide:false,width:max(0,g.size.width-44),height:max(0,g.size.height-190))
                }
                footer
            }.padding(22).frame(width:g.size.width,height:g.size.height,alignment:.topLeading)
        }
        .frame(minWidth:660,minHeight:650)
        .foregroundStyle(ink).background(background).tint(accent)
        .environment(\.colorScheme,dark ? .dark : .light)
        .environment(\.macAccent,accent)
        .onAppear{m.refreshPower()}
        .onChange(of:m.tab){tab in if tab==0{m.refreshPower()}}
        .onReceive(Timer.publish(every:15,on:.main,in:.common).autoconnect()){_ in if m.tab==0{m.refreshPower()}}
        .sheet(isPresented:$showPicker){appPicker}
        .sheet(isPresented:$showPower){powerEditor}
        .sheet(isPresented:$showUpdates){VStack(alignment:.leading){HStack{Spacer();Button(m.t("Đóng","Close","关闭")){showUpdates=false}.keyboardShortcut(.cancelAction)};KSOUpdateView(m:m)}.padding(16).frame(minWidth:540,minHeight:420)}
        .confirmationDialog(m.t("Xóa các lịch đã chọn?","Delete selected schedules?","删除所选计划？"),isPresented:$showDelete){Button(m.t("Xóa","Delete","删除"),role:.destructive){m.removeTasks(marked);marked.removeAll()}}
        .confirmationDialog(m.t("Xóa nhật ký?","Clear history?","清空记录？"),isPresented:$showClear){Button(m.t("Xóa","Delete","删除"),role:.destructive){m.cfg.history=[];m.save()}}
        .confirmationDialog(m.t("Thay thế cấu hình hiện tại?","Replace current configuration?","替换当前配置？"),isPresented:$confirmImport){Button(m.t("Khôi phục","Restore","恢复"),role:.destructive){if let importedConfig{m.restore(importedConfig);marked.removeAll();editing=nil}}}
    }
    var footer:some View {
        HStack(spacing:7){
            Image(systemName:"info.circle")
            Text(m.t("Đóng cửa sổ để chạy nền. Điều khiển nhanh từ thanh menu.","Runs in the background. Use the menu bar for quick control.","关闭窗口后继续运行，可通过菜单栏快速控制。"))
        }.font(.system(size:12)).foregroundStyle(muted).frame(maxWidth:.infinity)
    }
    func dashboardContent(wide:Bool,width:CGFloat,height:CGFloat)->some View{
        VStack(alignment:.leading,spacing:10){
            if let p=m.pending {warning(p)}
            ScrollView {
                VStack(alignment:.leading,spacing:15){
                    Group {
                        if wide {
                            if m.tab==0{wideScreen(width:width,height:height)}
                            else if m.tab==1{wideSchedule(width:width,height:height)}
                            else{wideSettings(width:width)}
                        }else{
                            if m.tab==0{screen}
                            else if m.tab==1{schedule}
                            else{settings}
                        }
                    }.transition(.opacity)
                    if !m.error.isEmpty {
                        HStack {Image(systemName:"exclamationmark.circle");Text(m.error).font(.callout);Spacer();Button{m.error=""}label:{Image(systemName:"xmark")}.buttonStyle(.plain)}
                            .foregroundStyle(dark ? Color.orange : Color(red:0.65,green:0.21,blue:0.1)).padding(12).background(field,in:RoundedRectangle(cornerRadius:10))
                    }
                }.padding(2).frame(maxWidth:.infinity,alignment:.topLeading)
            }.frame(maxWidth:.infinity,maxHeight:.infinity,alignment:.top)
        }.frame(maxWidth:.infinity,maxHeight:.infinity,alignment:.topLeading)
    }
    var wideNavigation:some View{
        VStack(spacing:12){
            ForEach(0..<3){i in
                Button{withAnimation(reduceMotion ? nil : .easeInOut(duration:0.36)){m.tab=i}}label:{
                    HStack{Image(systemName:["display","calendar","gearshape"][i]);Text(tabs[i]);Spacer(minLength:0)}
                        .frame(maxWidth:.infinity,alignment:.leading).padding(.vertical,3)
                }.buttonStyle(CoffeeButton(selected:m.tab==i,prominent:m.tab==i,dark:dark))
            }
            Spacer(minLength:0)
        }.padding(12).frame(maxHeight:.infinity,alignment:.top)
            .background(field,in:RoundedRectangle(cornerRadius:18)).overlay(RoundedRectangle(cornerRadius:18).strokeBorder(edge,lineWidth:1))
    }
    var header: some View {
        HStack(spacing:13) {
            Image(systemName:"display").font(.system(size:25,weight:.semibold)).foregroundStyle(.white)
                .frame(width:51,height:51)
                .background(LinearGradient(colors:[Color(red:0.72,green:0.35,blue:1),Color(red:0.36,green:0.12,blue:0.83)],startPoint:.topLeading,endPoint:.bottomTrailing),in:RoundedRectangle(cornerRadius:14))
                .overlay(RoundedRectangle(cornerRadius:14).strokeBorder(.white.opacity(0.24),lineWidth:1))
            VStack(alignment:.leading,spacing:4) {
                Text("Keep Screen On").font(.system(size:24,weight:.bold))
                Text("APPS SCHEDULE").font(.system(size:10,weight:.semibold)).tracking(2.2).foregroundStyle(muted)
            }
            Spacer()
            Text("NATIVE  /  2.0.2").font(.system(size:10,weight:.semibold,design:.monospaced)).foregroundStyle(muted)
        }
    }
    var navigation: some View {
        HStack(spacing:5) {
            ForEach(0..<3) { i in
                Button { withAnimation(reduceMotion ? nil : .easeInOut(duration:0.36)){m.tab=i} } label: {
                    Label(tabs[i],systemImage:["display","calendar","gearshape"][i]).frame(maxWidth:.infinity)
                }.buttonStyle(CoffeeButton(selected:m.tab==i,prominent:m.tab==i,dark:dark))
            }
        }.padding(4).background(field,in:RoundedRectangle(cornerRadius:15)).overlay(RoundedRectangle(cornerRadius:15).strokeBorder(edge,lineWidth:1))
    }
    func card<V:View>(@ViewBuilder _ content:()->V) -> some View {
        VStack(alignment:.leading,spacing:12,content:content)
            .padding(17).frame(maxWidth:.infinity,alignment:.leading)
            .background(LinearGradient(colors:dark ? [Color(red:0.22,green:0.13,blue:0.37),Color(red:0.13,green:0.095,blue:0.24)] : [Color.white,Color(red:0.96,green:0.93,blue:1)],startPoint:.topLeading,endPoint:.bottomTrailing),in:RoundedRectangle(cornerRadius:19))
            .overlay(RoundedRectangle(cornerRadius:19).strokeBorder(edge,lineWidth:1))
    }
    func section(_ title:String,_ icon:String,_ detail:String?=nil) -> some View {
        HStack(spacing:10) {
            Image(systemName:icon).font(.system(size:16,weight:.semibold)).foregroundStyle(dark ? Color(red:0.88,green:0.76,blue:1) : accent).frame(width:34,height:34)
                .background(accent.opacity(0.18),in:RoundedRectangle(cornerRadius:9))
            VStack(alignment:.leading,spacing:3) {
                Text(title).font(.system(size:17,weight:.bold))
                if let detail {Text(detail).font(.system(size:12)).foregroundStyle(muted)}
            }
        }
    }
    func control<V:View>(@ViewBuilder _ content:()->V) -> some View {
        HStack(spacing:8,content:content).padding(.horizontal,11).frame(minHeight:40)
            .background(field,in:RoundedRectangle(cornerRadius:11))
            .overlay(RoundedRectangle(cornerRadius:11).strokeBorder(edge,lineWidth:1))
    }
    func selector(_ values:[String],_ selection:Binding<Int>) -> some View {
        Menu {
            ForEach(values.indices,id:\.self){i in
                Button {selection.wrappedValue=i} label:{if selection.wrappedValue==i{Label(values[i],systemImage:"checkmark")}else{Text(values[i])}}
            }
        } label: {
            control { Text(values[selection.wrappedValue]).lineLimit(1);Spacer(minLength:8);Image(systemName:"chevron.down").font(.system(size:10,weight:.semibold)).foregroundStyle(muted) }
        }.menuStyle(.borderlessButton).menuIndicator(.hidden)
    }
    func warning(_ p:TaskItem) -> some View {
        HStack {
            Image(systemName:"exclamationmark.triangle.fill").foregroundStyle(.orange)
            Text(m.actions[p.action]+" · "+String(max(0,Int(ceil(m.pendingUntil.timeIntervalSince(m.now)))))+"s").font(.headline)
            Spacer()
            Button(m.t("Hủy tác vụ","Cancel action","取消任务")){m.cancel()}.buttonStyle(CoffeeButton(dark:dark))
        }.padding(10).background(field,in:RoundedRectangle(cornerRadius:12)).overlay(RoundedRectangle(cornerRadius:12).strokeBorder(Color.orange.opacity(0.7),lineWidth:1))
    }
    func timerPanel(height:CGFloat=0)->some View{
        VStack(spacing:9) {
                HStack(spacing:9) {
                    Image(systemName:m.started == nil ? "display" : "display.and.arrow.down").font(.system(size:20,weight:.semibold)).foregroundStyle(dark ? Color.white : accent)
                    Circle().fill(m.started != nil ? Color.green : muted).frame(width:7,height:7)
                    Text(m.started != nil ? m.t("Đang giữ màn hình sáng","Keeping screen on","正在保持亮屏") : m.t("Chưa bật giữ sáng","Screen awake is off","亮屏已关闭")).font(.system(size:17,weight:.semibold))
                }
                Text(m.clock).font(.system(size:62,weight:.bold,design:.rounded)).monospacedDigit().lineLimit(1).minimumScaleFactor(0.5)
                Text(m.t("Thời gian còn lại","Time remaining","剩余时间")).font(.system(size:13)).foregroundStyle(muted)
                GeometryReader { g in
                    ZStack(alignment:.leading) {
                        Capsule().fill(accent.opacity(0.25))
                        Capsule().fill(LinearGradient(colors:[Color(red:0.83,green:0.54,blue:1),accent],startPoint:.leading,endPoint:.trailing)).frame(width:g.size.width * CGFloat(m.progress))
                    }
                }.frame(height:7).padding(.top,10)
            }.padding(24).frame(maxWidth:.infinity,minHeight:height)
                .background(LinearGradient(colors:dark ? [Color(red:0.34,green:0.18,blue:0.60),Color(red:0.18,green:0.105,blue:0.34),Color(red:0.29,green:0.13,blue:0.49)] : [Color(red:0.93,green:0.86,blue:1),Color.white,Color(red:0.91,green:0.85,blue:1)],startPoint:.topLeading,endPoint:.bottomTrailing),in:RoundedRectangle(cornerRadius:22))
                .overlay(RoundedRectangle(cornerRadius:22).strokeBorder(accent.opacity(0.7),lineWidth:1))
    }
    var quickPresets:some View{
        HStack(spacing:8) {
                ForEach([15,30,60,120],id:\.self){n in
                    Button {m.unlimited=false;m.minutes=String(n)} label:{ Text("\(n) "+m.t("phút","min","分钟")).frame(maxWidth:.infinity) }
                        .buttonStyle(CoffeeButton(selected:!m.unlimited && Int(m.minutes)==n,dark:dark))
                }
                Button {m.unlimited=true} label:{Text("∞  "+m.t("Vô hạn","Unlimited","无限制")).lineLimit(1).minimumScaleFactor(0.75).frame(maxWidth:.infinity)}
                    .buttonStyle(CoffeeButton(selected:m.unlimited,dark:dark))
            }
    }
    var customTime:some View{
        HStack(spacing:8) {
                section(m.t("Tùy chỉnh","Custom time","自定义"),"slider.horizontal.3")
                Spacer(minLength:6)
                control {
                    TextField("",text:Binding(get:{m.minutes},set:{m.minutes=$0;m.unlimited=false})).textFieldStyle(.plain).focused($minuteFocus).font(.system(size:20,weight:.semibold)).monospacedDigit().multilineTextAlignment(.center).frame(width:68)
                    Text(m.t("phút","min","分钟")).font(.caption).foregroundStyle(muted)
                }.frame(width:125)
                ForEach([-1,1,15],id:\.self){n in
                    Button(n == -1 ? "−" : n == 1 ? "+" : "+15"){adjust(n)}.buttonStyle(CoffeeButton(dark:dark))
                }
            }
    }
    var screenActions:some View{
        HStack(spacing:12) {
                Button {minuteFocus=false;m.error="";m.start()} label:{Label(m.t("Bắt đầu","Start","开始"),systemImage:"play.fill").frame(maxWidth:.infinity).padding(.vertical,5)}
                    .buttonStyle(CoffeeButton(prominent:true,dark:dark))
                Button {m.stop()} label:{Label(m.t("Dừng","Stop","停止"),systemImage:"stop.fill").frame(maxWidth:.infinity).padding(.vertical,5)}
                    .buttonStyle(CoffeeButton(dark:dark)).disabled(m.started==nil)
            }
    }
    var screen:some View{
        VStack(alignment:.leading,spacing:17){
            timerPanel()
            section(m.t("Chọn thời gian nhanh","Quick presets","快捷预设"),"bolt.fill")
            quickPresets
            customTime
            screenActions
            powerCard
        }
    }
    func dashboardColumns(_ width:CGFloat)->(CGFloat,CGFloat){
        let usable=max(0,width-20)
        let left=floor(usable*0.59)
        return(left,usable-left)
    }
    func wideScreen(width:CGFloat,height:CGFloat)->some View{
        let cols=dashboardColumns(width)
        let panelHeight=max(540,height)
        return HStack(alignment:.top,spacing:16){
            VStack(spacing:14){
                timerPanel(height:max(250,panelHeight-235))
                powerCard
            }.frame(width:cols.0,alignment:.top)
            card{
                section(m.t("Chọn thời gian nhanh","Quick presets","快捷预设"),"bolt.fill")
                LazyVGrid(columns:[GridItem(.flexible()),GridItem(.flexible())],spacing:10){
                    ForEach([15,30,60,120],id:\.self){n in
                        Button{m.unlimited=false;m.minutes=String(n)}label:{Text("\(n) "+m.t("phút","min","分钟")).frame(maxWidth:.infinity).padding(.vertical,4)}
                            .buttonStyle(CoffeeButton(selected:!m.unlimited && Int(m.minutes)==n,dark:dark))
                    }
                }
                Button{m.unlimited=true}label:{Text("∞  "+m.t("Vô hạn","Unlimited","无限制")).frame(maxWidth:.infinity).padding(.vertical,4)}
                    .buttonStyle(CoffeeButton(selected:m.unlimited,dark:dark))
                Divider().overlay(edge.opacity(0.3))
                section(m.t("Tùy chỉnh","Custom time","自定义"),"slider.horizontal.3")
                HStack(spacing:6){
                    control{
                        TextField("",text:Binding(get:{m.minutes},set:{m.minutes=$0;m.unlimited=false})).textFieldStyle(.plain).focused($minuteFocus).font(.system(size:20,weight:.semibold)).monospacedDigit().multilineTextAlignment(.center)
                        Text(m.t("phút","min","分钟")).font(.caption)
                    }.frame(minWidth:70)
                    ForEach([-1,1,15],id:\.self){n in Button(n == -1 ? "−" : n == 1 ? "+" : "+15"){adjust(n)}.buttonStyle(CoffeeButton(dark:dark))}
                }
                Spacer(minLength:15)
                Button{minuteFocus=false;m.error="";m.start()}label:{Label(m.t("Bắt đầu","Start","开始"),systemImage:"play.fill").frame(maxWidth:.infinity).padding(.vertical,6)}.buttonStyle(CoffeeButton(prominent:true,dark:dark))
                Button{m.stop()}label:{Label(m.t("Dừng","Stop","停止"),systemImage:"stop.fill").frame(maxWidth:.infinity).padding(.vertical,6)}.buttonStyle(CoffeeButton(dark:dark)).disabled(m.started==nil)
            }.frame(minHeight:panelHeight,alignment:.top).frame(width:cols.1)
        }
    }
    func adjust(_ n:Int){m.unlimited=false;m.minutes=String(max(1,min(10080,(Int(m.minutes) ?? 1)+n)))}
    func fieldTitle(_ value:String)->some View {Text(value).font(.system(size:12,weight:.medium)).foregroundStyle(muted)}
    var scheduleForm:some View{
        card {
                HStack {
                    section(editing == nil ? m.t("Tạo lịch mới","New schedule","新建计划") : m.t("Chỉnh sửa lịch","Edit schedule","编辑计划"),"calendar.badge.plus")
                    Spacer();Button(collapsed ? m.t("Mở tạo lịch","Expand","展开") : m.t("Thu gọn","Collapse","收起")){collapsed.toggle()}.buttonStyle(CoffeeButton(dark:dark))
                }
                if !collapsed {
                fieldTitle(m.t("Tác vụ","Action","任务"))
                LazyVGrid(columns:[GridItem(.flexible()),GridItem(.flexible()),GridItem(.flexible()),GridItem(.flexible()),GridItem(.flexible())],spacing:6) {
                    ForEach(0..<5){i in
                        Button {m.action=i} label:{VStack(spacing:5){Image(systemName:actionIcons[i]);Text(m.actions[i]).font(.system(size:11)).lineLimit(1).minimumScaleFactor(0.7)}.frame(maxWidth:.infinity).padding(.vertical,4)}
                            .buttonStyle(CoffeeButton(selected:m.action==i,prominent:m.action==i,dark:dark))
                    }
                }
                if m.action<2 { appRow }
                HStack(alignment:.top,spacing:12) {
                    VStack(alignment:.leading,spacing:5) {
                        fieldTitle(m.t("Ngày giờ","Date & time","日期时间"))
                        control {
                            DatePicker("",selection:$m.when,displayedComponents:[.date,.hourAndMinute]).labelsHidden().datePickerStyle(.compact)
                            Spacer(minLength:0)
                        }
                    }.frame(maxWidth:.infinity)
                    VStack(alignment:.leading,spacing:5) {
                        fieldTitle(m.t("Lặp lại","Repeat","重复"))
                        selector(m.repeats,$m.repeatMode)
                    }.frame(width:160)
                }
                HStack(alignment:.top,spacing:6){Image(systemName:"info.circle");Text(m.t("Cảnh báo trước giờ hẹn 60 giây; thực thi đúng giờ.","Warning starts 60 seconds before the scheduled time.","提前60秒提醒，到时立即执行。"))}.font(.system(size:12)).foregroundStyle(muted)
                HStack {
                    if editing != nil {Button(m.t("Hủy sửa","Cancel edit","取消编辑")){editing=nil}.buttonStyle(CoffeeButton(dark:dark))}
                    Button {submit()} label:{Label(editing == nil ? m.t("Thêm lịch","Add schedule","添加计划") : m.t("Lưu thay đổi","Save changes","保存修改"),systemImage:editing == nil ? "plus" : "checkmark").frame(maxWidth:.infinity)}
                        .buttonStyle(CoffeeButton(prominent:true,dark:dark))
                }
                }
            }
    }
    var schedule:some View{
        VStack(alignment:.leading,spacing:13){scheduleForm;upcoming;statusCard;history}
    }
    func wideSchedule(width:CGFloat,height:CGFloat)->some View{
        let cols=dashboardColumns(width)
        let listHeight=max(210,height-(collapsed ? 100 : 355))
        return HStack(alignment:.top,spacing:16){
            VStack(spacing:14){scheduleForm;upcomingPanel(maxListHeight:listHeight)}.frame(width:cols.0,alignment:.top)
            VStack(spacing:14){statusCard;historyPanel(maxListHeight:max(220,height-275))}.frame(width:cols.1,alignment:.top)
        }
    }
    var appRow: some View {
        VStack(alignment:.leading,spacing:5) {
            fieldTitle(m.t("Ứng dụng","Application","应用"))
            HStack(spacing:8) {
                Button {appSearch="";runningOnly=false;showPicker=true;m.scanApps()} label:{Label(m.t("Chọn app","Select app","选择应用"),systemImage:"folder")}
                    .buttonStyle(CoffeeButton(dark:dark))
                control {
                    if !m.appPath.isEmpty {Image(nsImage:NSWorkspace.shared.icon(forFile:m.appPath)).resizable().frame(width:22,height:22)}
                    Text(m.appPath.isEmpty ? m.t("Chưa chọn ứng dụng","No app selected","未选择应用") : m.appPath).font(.system(size:12)).lineLimit(1).truncationMode(.middle).help(m.appPath)
                    Spacer(minLength:0)
                    if !m.appPath.isEmpty {Button {m.appPath=""} label:{Image(systemName:"xmark.circle.fill")}.buttonStyle(.plain).accessibilityLabel(m.t("Bỏ ứng dụng","Clear application","清除应用"))}
                }
            }
        }
    }
    func submit() {
        m.error=""
        guard let id=editing else {m.add();return}
        guard m.when>Date(),m.action>=2 || (!m.appPath.isEmpty && FileManager.default.fileExists(atPath:m.appPath)),let i=m.cfg.tasks.firstIndex(where:{$0.id==id}) else {m.error=m.t("Kiểm tra thời gian, ứng dụng hoặc lịch đã chọn.","Check date, app or selected schedule.","检查时间、应用或所选计划。");return}
        m.cfg.tasks[i]=TaskItem(id:id,action:m.action,path:m.action<2 ? m.appPath : "",at:m.when,repeatMode:m.repeatMode)
        m.save();editing=nil
    }
    func edit(_ a:TaskItem){collapsed=false;editing=a.id;m.action=a.action;m.appPath=a.path;m.when=a.at;m.repeatMode=a.repeatMode}
    func empty(_ text:String,_ icon:String)->some View {
        HStack(spacing:8){Image(systemName:icon);Text(text)}.font(.system(size:13)).foregroundStyle(muted).frame(maxWidth:.infinity).padding(.vertical,12)
            .background(field,in:RoundedRectangle(cornerRadius:11))
    }
    var upcoming:some View{upcomingPanel(maxListHeight:320,fill:false)}
    func upcomingPanel(maxListHeight:CGFloat,fill:Bool=true)->some View{
        card {
            HStack {section(m.t("Lịch sắp tới","Upcoming","即将执行"),"calendar");Spacer();Text("\(m.cfg.tasks.count)").font(.caption.monospacedDigit()).padding(.horizontal,10).padding(.vertical,5).background(accent.opacity(0.18),in:Capsule())}
            TextField(m.t("Tìm lịch tác vụ…","Search schedules…","搜索计划…"),text:$search).textFieldStyle(.roundedBorder)
            HStack {
                selector([m.t("Thời gian","Time","时间"),m.t("Ứng dụng","App","应用"),m.t("Tác vụ","Action","操作")],Binding(get:{min(2,max(0,m.cfg.sort ?? 0))},set:{m.cfg.sort=$0;m.save()}))
                Button(m.t("Chọn tất cả","Select all","全选")){marked.formUnion(filteredTasks.map{$0.id})}.buttonStyle(CoffeeButton(dark:dark))
                Button(m.t("Xóa","Delete","删除")+" (\(marked.count))"){showDelete=true}.buttonStyle(CoffeeButton(dark:dark)).disabled(marked.isEmpty)
            }
            if filteredTasks.isEmpty {empty(m.t("Không có lịch phù hợp","No matching schedules","没有匹配计划"),"calendar")}
            ScrollView { LazyVStack(spacing:5) { ForEach(filteredTasks){a in
                HStack(spacing:10) {
                    Button {if marked.contains(a.id){marked.remove(a.id)}else{marked.insert(a.id)}} label:{Image(systemName:marked.contains(a.id) ? "checkmark.square.fill" : "square")}.buttonStyle(.plain)
                    if !a.path.isEmpty {Image(nsImage:NSWorkspace.shared.icon(forFile:a.path)).resizable().frame(width:30,height:30)}
                    else {Image(systemName:actionIcons[a.action]).frame(width:30,height:30).background(accent.opacity(0.18),in:RoundedRectangle(cornerRadius:8))}
                    VStack(alignment:.leading,spacing:3) {
                        Text(m.actions[a.action]+(a.path.isEmpty ? "" : " · "+URL(fileURLWithPath:a.path).deletingPathExtension().lastPathComponent)).font(.system(size:13,weight:.semibold)).lineLimit(1)
                        Text(m.formatDate(a.at)).font(.system(size:12)).foregroundStyle(muted)
                    }
                    Spacer(minLength:3)
                    Text(m.repeats[a.repeatMode]).font(.caption).padding(.horizontal,9).padding(.vertical,5).background(accent.opacity(0.16),in:Capsule())
                    Button {m.runNow(a)} label:{Image(systemName:"play.circle")}.buttonStyle(.plain).help(m.t("Chạy ngay","Run now","立即运行"))
                    Button {edit(a)} label:{Image(systemName:"pencil")}.buttonStyle(.plain)
                    Menu {
                        Button(m.t("Chỉnh sửa","Edit","编辑")){edit(a)}
                        Button(m.t("Xóa","Delete","删除"),role:.destructive){m.removeTasks(Set([a.id]));marked.remove(a.id);if editing==a.id{editing=nil}}
                    } label:{Image(systemName:"ellipsis").frame(width:24,height:25)}.menuStyle(.borderlessButton).menuIndicator(.hidden)
                }.padding(9).background(field,in:RoundedRectangle(cornerRadius:11))
            }} }.frame(minHeight:fill ? max(170,maxListHeight) : 170,maxHeight:max(170,maxListHeight))
        }
    }
    var history:some View{historyPanel(maxListHeight:340,fill:false)}
    func historyPanel(maxListHeight:CGFloat,fill:Bool=true)->some View{
        card {
            HStack {section(m.t("Nhật ký","History","记录"),"clock.arrow.circlepath");Spacer();Button(m.t("Xóa nhật ký","Clear history","清空记录")){showClear=true}.buttonStyle(CoffeeButton(dark:dark))}
            if m.cfg.history.isEmpty {empty(m.t("Chưa có hoạt động","No activity yet","暂无记录"),"clock")}
            ScrollView { LazyVStack(spacing:5) { ForEach(Array(m.cfg.history.enumerated()),id:\.offset){entry in
                HStack(spacing:8){Image(systemName:"clock").foregroundStyle(muted);Text(entry.element).font(.system(size:12)).fixedSize(horizontal:false,vertical:true);Spacer(minLength:0)}
                    .padding(9).frame(maxWidth:.infinity,alignment:.leading).background(field,in:RoundedRectangle(cornerRadius:10))
            }} }.frame(minHeight:fill ? max(190,maxListHeight) : 190,maxHeight:max(190,maxListHeight))
            Button {m.copyDebug();copied=true} label:{Label(copied ? m.t("Đã sao chép","Copied","已复制") : m.t("Sao chép debug","Copy debug","复制调试"),systemImage:"doc.on.doc").frame(maxWidth:.infinity)}.buttonStyle(CoffeeButton(dark:dark))
        }
    }
    var personalCard:some View{card {
                section(m.t("Cá nhân hóa","Personalization","个性化"),"slider.horizontal.3",m.t("Điều chỉnh theo sở thích của bạn.","Make the app yours.","自定义应用。"))
                HStack {
                    section(m.t("Ngôn ngữ","Language","语言"),"globe",m.t("Ngôn ngữ hiển thị của ứng dụng.","Choose the display language.","选择显示语言。"))
                    Spacer()
                    selector(["Tiếng Việt","English","简体中文"],Binding(get:{m.cfg.lang},set:{m.cfg.lang=$0;m.save()})).frame(width:175)
                }
                Divider().overlay(edge.opacity(0.3))
                HStack {
                    section(m.t("Giao diện","Appearance","外观"),"moon",m.t("Sáng, tối hoặc theo macOS.","Light, dark, or match macOS.","浅色、深色或跟随系统。"))
                    Spacer()
                    selector([m.t("Tối","Dark","深色"),m.t("Sáng","Light","浅色"),m.t("Theo hệ thống","System","系统")],Binding(get:{m.cfg.theme},set:{m.cfg.theme=$0;m.save()})).frame(width:175)
                }
            }}
    var backgroundCard:some View{card {
                section(m.t("Chạy nền","Background behavior","后台运行"),"bolt.horizontal.circle",m.t("Quản lý cách tiện ích hoạt động.","Manage background operation.","管理后台行为。"))
                HStack {
                    section(m.t("Khởi động khi đăng nhập","Launch at login","登录时启动"),"power",m.t("Tự mở ứng dụng khi đăng nhập macOS.","Open automatically when you log in.","登录 macOS 时自动启动。"))
                    Spacer()
                    Toggle("",isOn:Binding(get:{m.login},set:{m.setLogin($0)})).toggleStyle(.switch).labelsHidden().tint(accent).accessibilityLabel(m.t("Khởi động khi đăng nhập","Launch at login","登录时启动"))
                }
            }}
    var infoCard:some View{card {
                HStack(alignment:.top,spacing:10){Image(systemName:"info.circle").font(.title3);Text(m.t("Cấu hình chỉ lưu trên máy Mac. Lịch tác vụ yêu cầu ứng dụng tiếp tục chạy nền.","Settings stay on your Mac. Schedules require the app to keep running.","设置仅保存在本机，任务需要应用保持后台运行。")).font(.callout)}
                    .foregroundStyle(muted)
            }}
    var advancedCard:some View{card {
                section(m.t("Cài đặt nâng cao","Advanced settings","高级设置"),"gearshape.2")
                HStack{Text(m.t("Màu nhấn","Accent","强调色"));Spacer();ForEach(0..<5){i in Button{m.cfg.accent=i;m.save()}label:{Circle().fill(macAccent(i)).frame(width:25,height:25).overlay(Circle().strokeBorder(ink,lineWidth:(m.cfg.accent ?? 0)==i ? 3 : 0))}.buttonStyle(.plain)}}
                HStack{Text(m.t("Kích thước cửa sổ","Window size","窗口大小"));Spacer();selector(["90%","100%","110%","125%"],Binding(get:{[90,100,110,125].firstIndex(of:m.cfg.zoom ?? 100) ?? 1},set:{m.cfg.zoom=[90,100,110,125][$0];m.save()})).frame(width:150)}
                Toggle(m.t("Thông báo kết quả","Result notifications","结果通知"),isOn:Binding(get:{m.cfg.notify ?? false},set:{m.setNotify($0)}))
                HStack{Button(m.t("Xuất cấu hình","Export JSON","导出配置")){m.exportConfig()}.buttonStyle(CoffeeButton(dark:dark));Button(m.t("Nhập cấu hình","Import JSON","导入配置")){if let x=m.readBackup(){importedConfig=x;confirmImport=true}}.buttonStyle(CoffeeButton(dark:dark))}
            }}
    var licenseLink:some View{Link("MIT License",destination:URL(string:"https://github.com/trisanghy/keep-screen-on-apps-schedule/blob/main/LICENSE")!).font(.caption).foregroundStyle(accent).frame(maxWidth:.infinity)}
    var updateCard:some View{card {
        section(m.t("Cập nhật ứng dụng","App updates","应用更新"),"arrow.triangle.2.circlepath",KSOUpdater.installedLabel)
        Button(m.t("Kiểm tra và chọn phiên bản","Check and choose version","检查并选择版本")){showUpdates=true}.buttonStyle(CoffeeButton(dark:dark))
    }}
    var settings:some View{VStack(alignment:.leading,spacing:14){personalCard;backgroundCard;updateCard;infoCard;advancedCard;licenseLink}}
    func wideSettings(width:CGFloat)->some View{
        let cols=dashboardColumns(width)
        return HStack(alignment:.top,spacing:16){
            VStack(spacing:14){personalCard;infoCard;advancedCard;licenseLink}.frame(width:cols.0,alignment:.top)
            VStack(spacing:14){backgroundCard;updateCard}.frame(width:cols.1,alignment:.top)
        }
    }
}


struct KSOUpdateChoice: Identifiable, Hashable {
    let id: String
    let label: String
    let version: String
    let build: String
    let commit: String
    let digest: String
    let url: URL
}
enum KSOUpdater {
    static var installedLabel:String { let info=Bundle.main.infoDictionary ?? [:];return "v"+(info["CFBundleShortVersionString"] as? String ?? "?")+" • build "+(info["CFBundleVersion"] as? String ?? "?") }
    static let repo = "trisanghy/keep-screen-on-apps-schedule"
    static let asset = "Keep-Screen-On-preview-mac-universal.dmg"
    static func validHash(_ s:String,_ length:Int=64)->Bool {
        s.count == length && s.allSatisfy{"0123456789abcdef".contains($0)}
    }
    static func fail(_ message:String)->NSError {
        NSError(domain:"KeepScreenOnUpdater",code:1,userInfo:[NSLocalizedDescriptionKey:message])
    }
    static func json<T:Decodable>(_ url:URL, as type:T.Type) async throws -> T {
        var request=URLRequest(url:url,cachePolicy:.reloadIgnoringLocalCacheData,timeoutInterval:30)
        request.setValue("application/json",forHTTPHeaderField:"Accept")
        let (data,response)=try await URLSession.shared.data(for:request)
        guard let http=response as? HTTPURLResponse,http.statusCode==200 else{throw fail("HTTP \((response as? HTTPURLResponse)?.statusCode ?? 0): \(url.host ?? "")")}
        return try JSONDecoder().decode(type,from:data)
    }
    struct Release:Decodable {
        struct Asset:Decodable {let name:String;let digest:String?;let browser_download_url:String}
        let tag_name:String;let draft:Bool;let prerelease:Bool;let assets:[Asset]
    }
    struct Revision:Decodable {let sha:String}
    struct Preview:Decodable {let version:String;let sha256:String;let source_sha:String;let build:Int}
    static func releaseChoice(_ r:Release)->KSOUpdateChoice? {
        guard !r.draft,r.tag_name.range(of:"^v[0-9]+\\.[0-9]+\\.[0-9]+(?:-[A-Za-z0-9.\\-]+)?$",options:.regularExpression) != nil,
              let a=r.assets.first(where:{$0.name=="Keep-Screen-On-"+String(r.tag_name.dropFirst())+"-mac-universal.dmg"}),let digest=a.digest,digest.hasPrefix("sha256:"),
              validHash(String(digest.dropFirst(7))),a.browser_download_url=="https://github.com/\(repo)/releases/download/\(r.tag_name)/\(a.name)",let url=URL(string:a.browser_download_url) else{return nil}
        let v=String(r.tag_name.dropFirst().split(separator:"-")[0])
        return KSOUpdateChoice(id:r.tag_name,label:r.tag_name+(r.prerelease ? " • Pre-release":" • Stable"),version:v,build:"",commit:"",digest:String(digest.dropFirst(7)),url:url)
    }
    static func previewChoice(_ p:Preview,revision:String)->KSOUpdateChoice? {
        guard validHash(revision,40),validHash(p.source_sha,40),validHash(p.sha256),p.build>0,
              p.version.range(of:"^[0-9]+\\.[0-9]+\\.[0-9]+$",options:.regularExpression) != nil,
              let url=URL(string:"https://raw.githubusercontent.com/\(repo)/\(revision)/macos/\(asset)") else{return nil}
        return KSOUpdateChoice(id:revision,label:"v\(p.version) • Preview \(p.build) • \(p.source_sha.prefix(7))",version:p.version,build:String(p.build),commit:String(p.source_sha.prefix(7)),digest:p.sha256,url:url)
    }
    static func catalog() async -> ([KSOUpdateChoice],[String]) {
        var result:[KSOUpdateChoice]=[],errors:[String]=[]
        do {
            let releases=try await json(URL(string:"https://api.github.com/repos/\(repo)/releases?per_page=30")!,as:[Release].self)
            result += releases.compactMap{releaseChoice($0)}
        } catch {errors.append("Releases: "+error.localizedDescription)}
        do {
            let revisions=try await json(URL(string:"https://api.github.com/repos/\(repo)/commits?sha=macos-preview-builds&path=macos%2Flatest.json&per_page=5")!,as:[Revision].self)
            for revision in revisions where validHash(revision.sha,40) {
                do {
                    let p=try await json(URL(string:"https://raw.githubusercontent.com/\(repo)/\(revision.sha)/macos/latest.json")!,as:Preview.self)
                    if let choice=previewChoice(p,revision:revision.sha),!result.contains(where:{$0.digest==choice.digest}){result.append(choice)}
                } catch {errors.append("Preview "+String(revision.sha.prefix(7))+": "+error.localizedDescription)}
            }
        } catch {errors.append("Preview: "+error.localizedDescription)}
        return (result,errors)
    }
    static func installDestination()->URL? {
        let running=Bundle.main.bundleURL.standardizedFileURL
        let name="Keep Screen On - Apps Schedule.app"
        let system=URL(fileURLWithPath:"/Applications/\(name)")
        let user=FileManager.default.homeDirectoryForCurrentUser.appendingPathComponent("Applications").appendingPathComponent(name)
        let fm=FileManager.default
        guard !(fm.fileExists(atPath:system.path) && fm.fileExists(atPath:user.path)),
              running.path==system.path || running.path==user.path,
              running.resolvingSymlinksInPath().path==running.path,
              fm.isWritableFile(atPath:running.deletingLastPathComponent().path) else{return nil}
        return running
    }
    // The downloaded image is never executed. Stage and verify a replacement while
    // this process is still running, then hand off to the local installer.
    static let helper = #"""
#!/bin/bash
set -euo pipefail
mode="$1"; stage="$2"; dest="$3"; pid="$4"
id=io.github.trisanghy.keepscreenon
plist=/usr/libexec/PlistBuddy
check_app() {
  local app="$1" info="$1/Contents/Info.plist"
  [[ -d "$app" && ! -L "$app" && -f "$info" ]]
  [[ "$("$plist" -c 'Print :CFBundleIdentifier' "$info")" == "$id" ]]
  /usr/bin/codesign --verify --deep --strict "$app"
}
if [[ "$mode" == prepare ]]; then
  dmg="$5"; hash="$6"; version="$7"; build="$8"; commit="$9"
  mounted=0
  trap 'if [[ "$mounted" == 1 ]]; then /usr/bin/hdiutil detach "$stage/mount" >/dev/null 2>&1 || true; fi' EXIT
  [[ "$(/usr/bin/shasum -a 256 "$dmg" | /usr/bin/awk '{print $1}')" == "$hash" ]]
  /usr/bin/hdiutil verify "$dmg"
  /bin/mkdir "$stage/mount"
  /usr/bin/hdiutil attach "$dmg" -readonly -nobrowse -mountpoint "$stage/mount"
  mounted=1
  app="$stage/mount/Keep Screen On - Apps Schedule.app"
  check_app "$app"
  info="$app/Contents/Info.plist"
  [[ "$("$plist" -c 'Print :CFBundleShortVersionString' "$info")" == "$version" ]]
  [[ -z "$build" || "$("$plist" -c 'Print :CFBundleVersion' "$info")" == "$build" ]]
  [[ -z "$commit" || "$("$plist" -c 'Print :KSOCommit' "$info")" == "$commit" ]]
  /usr/bin/ditto "$app" "$stage/new.app"
  check_app "$stage/new.app"
  /usr/bin/hdiutil detach "$stage/mount"
  mounted=0
  /bin/rm -f "$dmg"
  exit 0
fi
[[ "$mode" == install ]]
ok=0
cleanup() {
  if [[ "$ok" == 1 ]]; then /bin/rm -rf "$stage"; return; fi
  if [[ -d "$stage/previous.app" ]]; then
    if [[ -e "$dest" ]]; then /bin/mv "$dest" "$stage/failed.app" || true; fi
    if [[ ! -e "$dest" ]]; then /bin/mv "$stage/previous.app" "$dest" || true; fi
  fi
  if [[ -d "$dest" ]]; then /usr/bin/open "$dest" || true; fi
  /usr/bin/osascript -e 'display alert "Keep Screen On" message "Update failed. The previous application was retained where possible. See the update log in the application folder."' >/dev/null 2>&1 || true
}
trap cleanup EXIT
for ((i=0;i<150;i++)); do
  if ! /bin/kill -0 "$pid" 2>/dev/null; then break; fi
  /bin/sleep 0.2
done
! /bin/kill -0 "$pid" 2>/dev/null
# Do not replace another instance if the user has reopened it during handoff.
! /usr/bin/pgrep -x KeepScreenOn >/dev/null
check_app "$dest"
check_app "$stage/new.app"
/bin/mv "$dest" "$stage/previous.app"
/bin/mv "$stage/new.app" "$dest"
check_app "$dest"
/usr/bin/open "$dest"
# Confirm the replacement remains running before discarding the old app.
for ((i=0;i<30;i++)); do
  if /usr/bin/pgrep -x KeepScreenOn >/dev/null; then
    /bin/sleep 2
    if /usr/bin/pgrep -x KeepScreenOn >/dev/null; then ok=1; exit 0; fi
  fi
  /bin/sleep 0.5
done
exit 1
"""#
    static func prepare(_ choice:KSOUpdateChoice, local:URL?, destination:URL) async throws -> URL {
        let fm=FileManager.default
        let stage=destination.deletingLastPathComponent().appendingPathComponent(".kso-update-"+UUID().uuidString,isDirectory:true)
        try fm.createDirectory(at:stage,withIntermediateDirectories:false,attributes:[.posixPermissions:0o700])
        do {
            let dmg=stage.appendingPathComponent("update.dmg")
            if let local=local {try fm.copyItem(at:local,to:dmg)}
            else {
                let (temp,response)=try await URLSession.shared.download(from:choice.url)
                defer{try? fm.removeItem(at:temp)}
                guard let http=response as? HTTPURLResponse,http.statusCode==200 else{throw fail("DMG download failed")}
                try fm.moveItem(at:temp,to:dmg)
            }
            try helper.write(to:stage.appendingPathComponent("install.sh"),atomically:true,encoding:.utf8)
            let log=stage.appendingPathComponent("update.log")
            try Data().write(to:log)
            let handle=try FileHandle(forWritingTo:log);defer{try? handle.close()}
            let process=Process();process.executableURL=URL(fileURLWithPath:"/bin/bash")
            process.arguments=[stage.appendingPathComponent("install.sh").path,"prepare",stage.path,destination.path,String(ProcessInfo.processInfo.processIdentifier),dmg.path,choice.digest,choice.version,choice.build,choice.commit]
            process.standardOutput=handle;process.standardError=handle
            try process.run();process.waitUntilExit()
            guard process.terminationStatus==0 else{
                let detail=(try? String(contentsOf:log,encoding:.utf8)) ?? ""
                throw fail("DMG verification/staging failed: "+String(detail.suffix(1400)))
            }
            return stage
        } catch {
            // If a mounted image cannot be detached, keep the staging directory.
            let mount=stage.appendingPathComponent("mount")
            let volumes=fm.mountedVolumeURLs(includingResourceValuesForKeys:nil,options:[]) ?? []
            if !volumes.contains(where:{$0.standardizedFileURL.path==mount.standardizedFileURL.path}){try? fm.removeItem(at:stage)}
            throw error
        }
    }
    static func handoff(_ stage:URL,destination:URL) throws {
        let handle=try FileHandle(forWritingTo:stage.appendingPathComponent("update.log"))
        try handle.seekToEnd()
        defer{try? handle.close()}
        let process=Process();process.executableURL=URL(fileURLWithPath:"/bin/bash")
        process.arguments=[stage.appendingPathComponent("install.sh").path,"install",stage.path,destination.path,String(ProcessInfo.processInfo.processIdentifier)]
        process.standardOutput=handle;process.standardError=handle
        try process.run()
    }
}
struct KSOUpdateView: View {
    @ObservedObject var m:Model
    @State private var choices:[KSOUpdateChoice]=[]
    @State private var selected:String=""
    @State private var busy=false
    @State private var notice=""
    @State private var confirm=false
    @State private var localDMG:URL?
    private func t(_ vi:String,_ en:String,_ zh:String? = nil)->String { m.t(vi,en,zh ?? en) }
    private var choice:KSOUpdateChoice?{choices.first{$0.id==selected}}
    private func check(){
        busy=true;notice=t("Đang kiểm tra phiên bản…","Checking versions…")
        Task { @MainActor in
            let (items,errors)=await KSOUpdater.catalog()
            choices=items
            if !items.contains(where:{$0.id==selected}){selected=items.first?.id ?? ""}
            notice=errors.isEmpty ? t("Tìm thấy \(items.count) phiên bản có checksum.","Found \(items.count) verified-checksum versions.") : errors.joined(separator:"\n")
            busy=false
        }
    }
    private func update(){
        guard let c=choice,let destination=KSOUpdater.installDestination() else{
            notice=t("Hãy chạy ứng dụng từ Applications hoặc ~/Applications, chỉ giữ một bản cài có quyền ghi.","Run the app from Applications or ~/Applications, with one writable installation.");return
        }
        guard m.started==nil,m.pending==nil,m.manualTask==nil,!m.powerBusy,!m.cfg.tasks.contains(where:{$0.at.timeIntervalSinceNow >= -1 && $0.at.timeIntervalSinceNow < 120}) else {
            notice=t("Dừng giữ sáng và hoàn tất tác vụ đang chờ/sắp chạy trước khi cập nhật.","Stop keeping the screen awake and finish pending/imminent tasks before updating.");return
        }
        let local=localDMG
        busy=true;notice=t("Đang tải, kiểm tra SHA-256 và mở DMG…","Downloading, verifying SHA-256 and mounting DMG…")
        Task { @MainActor in
            do {
                let stage=try await Task.detached(priority:.userInitiated){try await KSOUpdater.prepare(c,local:local,destination:destination)}.value
                notice=t("Đã xác minh. Đang thoát để cập nhật…","Verified. Quitting to install…")
                guard m.started==nil,m.pending==nil,m.manualTask==nil,!m.powerBusy,!m.cfg.tasks.contains(where:{$0.at.timeIntervalSinceNow >= -1 && $0.at.timeIntervalSinceNow < 120}) else {
                    try? FileManager.default.removeItem(at:stage)
                    notice=t("Có tác vụ mới hoặc giữ sáng đang chạy. Hoãn cập nhật.","An active or imminent task appeared. Update postponed.");busy=false;return
                }
                m.save()
                try KSOUpdater.handoff(stage,destination:destination)
                NSApp.terminate(nil)
            } catch {notice=error.localizedDescription;busy=false}
        }
    }
    var body:some View {
        ScrollView {
            VStack(alignment:.leading,spacing:14){
                Label(t("Cập nhật ứng dụng","App updates"),systemImage:"arrow.triangle.2.circlepath").font(.title2.bold())
                Text(m.t("Đang sử dụng: ","Installed: ","当前版本：")+KSOUpdater.installedLabel).font(.system(.caption,design:.monospaced))
                Button(t("Kiểm tra phiên bản","Check for versions")){check()}.disabled(busy)
                if !choices.isEmpty {
                    Picker(t("Chọn phiên bản","Choose version"),selection:$selected){
                        ForEach(choices){c in Text(c.label).tag(c.id)}
                    }.disabled(busy)
                    if let c=choice{
                        Text("SHA-256: "+c.digest).font(.system(.caption2,design:.monospaced)).textSelection(.enabled)
                        HStack{
                            Button(t("Tải và cập nhật","Download & install")){localDMG=nil;confirm=true}.buttonStyle(.borderedProminent)
                            Button(t("Chọn DMG đã tải…","Choose downloaded DMG…")){
                                let panel=NSOpenPanel();panel.allowedContentTypes=[UTType(filenameExtension:"dmg") ?? .data];panel.allowsMultipleSelection=false
                                if panel.runModal() == .OK {localDMG=panel.url;confirm=true}
                            }
                        }.disabled(busy)
                    }
                }
                if busy{ProgressView().controlSize(.small)}
                if !notice.isEmpty{Text(notice).font(.caption).textSelection(.enabled)}
                Text(t("Ứng dụng chỉ thoát sau khi xác minh và chuẩn bị bản thay thế. Không xóa lịch tác vụ, nhật ký hoặc cài đặt. Có thể phải cấp lại quyền hệ thống sau khi cập nhật. Bản cũ có thể không đọc được dữ liệu do bản mới tạo; nên sao lưu trước khi hạ phiên bản.","The app quits only after verification and staging. Schedules, history and preferences are not removed. System permissions may need to be granted again. Older versions may not read newer data; back up before downgrading.")).font(.caption).foregroundStyle(.secondary)
            }.frame(maxWidth:.infinity,alignment:.leading).padding(16)
        }.alert(t("Cài phiên bản đã chọn?","Install selected version?"),isPresented:$confirm){
            Button(t("Hủy","Cancel","取消"),role:.cancel){}
            Button(t("Cập nhật và mở lại","Install and relaunch")){update()}
        }message:{Text((choice?.label ?? "")+"\n"+t("Ứng dụng sẽ tự thoát khi DMG đã được kiểm tra. Bạn có thể đang hạ phiên bản.","The app will quit after DMG verification. This may be a downgrade."))}
    }
}


func macAccent(_ n:Int)->Color{[Color(red:0.56,green:0.29,blue:0.94),.teal,.blue,.pink,.orange][min(4,max(0,n))]}
private struct MacAccentKey:EnvironmentKey{static let defaultValue=macAccent(0)}
extension EnvironmentValues{var macAccent:Color{get{self[MacAccentKey.self]}set{self[MacAccentKey.self]=newValue}}}
struct AppEntry:Identifiable{var id:String{path};let name:String;let path:String;let running:Bool}
struct MacPowerSnapshot:Equatable{
    var batteryDisplay:Int?;var acDisplay:Int?;var batterySleep:Int?;var acSleep:Int?
    var values:[Int?]{[batteryDisplay,acDisplay,batterySleep,acSleep]}
    static func parse(_ s:String)->Self{
        var x=Self();var source=""
        for line in s.components(separatedBy:.newlines){
            let l=line.trimmingCharacters(in:.whitespaces)
            if l.hasPrefix("Battery Power"){source="b";continue}
            if l.hasPrefix("AC Power"){source="c";continue}
            if l.hasSuffix(":"){source="";continue}
            let p=l.split(whereSeparator:{$0.isWhitespace});guard p.count>=2,let n=Int(p[1]) else{continue}
            switch (source,String(p[0])){case ("b","displaysleep"):x.batteryDisplay=n;case ("c","displaysleep"):x.acDisplay=n;case ("b","sleep"):x.batterySleep=n;case ("c","sleep"):x.acSleep=n;default:break}
        };return x
    }
}
extension Model{
    func debugTrace(_ s:String){trace.append(s.replacingOccurrences(of:NSHomeDirectory(),with:"~"));if trace.count>150{trace.removeFirst()}}
    func debugReport()->String{
        let lines=["Keep Screen On macOS debug","Version: 2.0.2","OS: "+ProcessInfo.processInfo.operatingSystemVersionString,"Time: "+ISO8601DateFormatter().string(from:Date()),"Active: \(started != nil) | clock: \(clock) | tab: \(tab)","Power minutes (battery display, AC display, battery sleep, AC sleep): \(power.values)","Schedules: \(cfg.tasks.count)","Error: "+error]+cfg.history+trace
        return lines.joined(separator:"\n").replacingOccurrences(of:NSHomeDirectory(),with:"~")
    }
    func copyDebug(){NSPasteboard.general.clearContents();NSPasteboard.general.setString(debugReport(),forType:.string)}
    func runNow(_ a:TaskItem){guard pending==nil,manualTask==nil else{error=t("Đang có tác vụ chờ","Another action is pending","已有等待任务");return};if a.action==0{run(a)}else{manualTask=a;manualDeadline=Date().addingTimeInterval(60);updateWarning(Date(),revealWindow:true)}}
    func removeTasks(_ ids:Set<UUID>){cfg.tasks.removeAll{ids.contains($0.id)};save();updateWarning(Date(),revealWindow:false)}
    func setNotify(_ on:Bool){
        if !on{cfg.notify=false;save();return}
        UNUserNotificationCenter.current().requestAuthorization(options:[.alert,.sound]){[weak self] granted,_ in DispatchQueue.main.async{guard let self else{return};self.cfg.notify=granted;self.save();if !granted{self.error=self.t("Chưa cấp quyền thông báo","Notification permission denied","通知权限未授予")}}}
    }
    func exportConfig(){let p=NSSavePanel();p.nameFieldStringValue="keep-screen-on-backup.json";guard p.runModal() == .OK,let u=p.url else{return};do{try JSONEncoder().encode(cfg).write(to:u,options:.atomic)}catch{self.error=error.localizedDescription}}
    static func validateBackup(_ x:Config)->Bool{(0...2).contains(x.lang) && (0...2).contains(x.theme) && x.tasks.count<=200 && Set(x.tasks.map{$0.id}).count==x.tasks.count && x.tasks.allSatisfy{(0...4).contains($0.action) && (0...2).contains($0.repeatMode) && ($0.action>=2 || ($0.path.hasPrefix("/") && $0.path.hasSuffix(".app")))}}
    func readBackup()->Config?{let p=NSOpenPanel();p.canChooseDirectories=false;p.allowsMultipleSelection=false;guard p.runModal() == .OK,let u=p.url else{return nil};do{let d=try Data(contentsOf:u);guard d.count<=4*1024*1024 else{throw CocoaError(.fileReadTooLarge)};let x=try JSONDecoder().decode(Config.self,from:d);guard Self.validateBackup(x) else{throw CocoaError(.fileReadCorruptFile)};return x}catch{self.error=error.localizedDescription;return nil}}
    func restore(_ x:Config){do{try FileManager.default.createDirectory(at:url.deletingLastPathComponent(),withIntermediateDirectories:true);try JSONEncoder().encode(cfg).write(to:url.appendingPathExtension("before-import.json"),options:.atomic);cfg=x;minutes=String(min(10080,max(1,x.durationMinutes ?? 60)));unlimited=x.keepUnlimited ?? false;cfg.tasks.removeAll{$0.at<=Date()};cfg.history=Array(cfg.history.prefix(100));manualTask=nil;pending=nil;save();updateWarning(Date(),revealWindow:false)}catch{self.error=error.localizedDescription}}
    func scanApps(){
        guard !appsLoading else{return};appsLoading=true
        let running=NSWorkspace.shared.runningApplications.compactMap{$0.bundleURL?.standardizedFileURL.path}
        DispatchQueue.global(qos:.userInitiated).async{[weak self] in
            let fm=FileManager.default;var paths=Set(running)
            for root in ["/Applications","/System/Applications","/System/Library/CoreServices",NSHomeDirectory()+"/Applications"]{
                if let e=fm.enumerator(at:URL(fileURLWithPath:root),includingPropertiesForKeys:[.isDirectoryKey],options:[.skipsHiddenFiles]){for case let u as URL in e{if u.pathExtension.lowercased()=="app"{paths.insert(u.standardizedFileURL.path);e.skipDescendants()}}}
            }
            let rows=paths.filter{$0.hasSuffix(".app")}.map{AppEntry(name:URL(fileURLWithPath:$0).deletingPathExtension().lastPathComponent,path:$0,running:running.contains($0))}.sorted{$0.name.localizedStandardCompare($1.name) == .orderedAscending}
            DispatchQueue.main.async{self?.apps=rows;self?.appsLoading=false}
        }
    }
    func refreshPower(force:Bool=false){
        guard !powerBusy,!powerReading,force || Date().timeIntervalSince(lastPowerRead)>=15 else{return}
        powerReading=true;lastPowerRead=Date()
        DispatchQueue.global(qos:.utility).async{[weak self] in
            let p=Process();let pipe=Pipe();p.executableURL=URL(fileURLWithPath:"/usr/bin/pmset");p.arguments=["-g","custom"];p.standardOutput=pipe
            do{try p.run();let data=pipe.fileHandleForReading.readDataToEndOfFile();p.waitUntilExit();let x=MacPowerSnapshot.parse(String(decoding:data,as:UTF8.self));DispatchQueue.main.async{
                guard let self else{return};self.powerReading=false
                if p.terminationStatus==0{
                    self.power=x
                    if let expected=self.expectedPower{
                        self.powerMessage=x.values==expected ? self.t("Đã áp dụng và xác minh","Applied and verified","已应用并验证") : self.t("Giá trị đọc lại không khớp","Readback did not match","读取值不一致")
                        self.expectedPower=nil
                    }
                }else{self.expectedPower=nil;self.powerMessage=self.t("Không đọc được cấu hình nguồn","Unable to read power settings","无法读取电源设置");self.debugTrace("pmset read failed")}
            }}catch{DispatchQueue.main.async{self?.powerReading=false;self?.expectedPower=nil;self?.powerMessage=error.localizedDescription;self?.debugTrace(error.localizedDescription)}}
        }
    }
    func applyPower(_ inputs:[String],baseline:MacPowerSnapshot){
        guard !powerBusy,!powerReading,inputs.count==4,baseline==power else{powerMessage=t("Cấu hình đã đổi, hãy đọc lại","Settings changed; reload","设置已更改，请重新读取");return}
        var values=baseline.values
        for i in 0..<4 where baseline.values[i] != nil{guard let n=Int(inputs[i]),(0...10080).contains(n) else{powerMessage="0–10080 min";return};values[i]=n}
        // All shell arguments originate from validated integers; no arbitrary user commands.
        var commands:[String]=[];var restore:[String]=[]
        for (flag,di,si) in [("b",0,2),("c",1,3)]{
            var args:[String]=[],old:[String]=[]
            for (key,i) in [("displaysleep",di),("sleep",si)]{if let n=values[i],let before=baseline.values[i],n != before{args += [key,String(n)];old += [key,String(before)]}}
            if !args.isEmpty{commands.append("/usr/bin/pmset -\(flag) "+args.joined(separator:" "));restore.append("/usr/bin/pmset -\(flag) "+old.joined(separator:" "))}
        }
        guard !commands.isEmpty else{powerMessage=t("Không có thay đổi","No changes","没有更改");return}
        powerBusy=true;powerMessage=t("Đang áp dụng…","Applying…","正在应用…")
        let shell="("+commands.joined(separator:" && ")+") || { "+restore.joined(separator:"; ")+"; exit 1; }"
        DispatchQueue.global(qos:.userInitiated).async{[weak self] in
            let p=Process();let pipe=Pipe();p.executableURL=URL(fileURLWithPath:"/usr/bin/osascript");p.arguments=["-e","do shell script \"\(shell)\" with administrator privileges"];p.standardError=pipe
            do{try p.run();let data=pipe.fileHandleForReading.readDataToEndOfFile();p.waitUntilExit();let err=String(decoding:data,as:UTF8.self);DispatchQueue.main.async{guard let self else{return};self.powerBusy=false;self.lastPowerRead = .distantPast;self.expectedPower=p.terminationStatus==0 ? values : nil;self.powerMessage=p.terminationStatus==0 ? self.t("Đã gửi thiết lập, đang đọc lại","Applied; reading back","已应用，正在重新读取") : err;self.refreshPower(force:true);self.debugTrace("Power apply: \(p.terminationStatus)")}}catch{DispatchQueue.main.async{self?.powerBusy=false;self?.powerMessage=error.localizedDescription}}
        }
    }
}
extension Content{
    var filteredTasks:[TaskItem]{
        let q=search.folding(options:[.caseInsensitive,.diacriticInsensitive],locale:.current)
        return m.cfg.tasks.filter{q.isEmpty || (m.actions[$0.action]+" "+$0.path+" "+m.formatDate($0.at)+" "+m.repeats[$0.repeatMode]).folding(options:[.caseInsensitive,.diacriticInsensitive],locale:.current).contains(q)}.sorted{a,b in
            if m.cfg.sort==1 && a.path != b.path{return a.path.localizedStandardCompare(b.path) == .orderedAscending}
            if m.cfg.sort==2 && a.action != b.action{return a.action<b.action};return a.at<b.at
        }
    }
    var statusCard:some View{card{
        section(m.t("Trạng thái","Status","状态"),"display")
        Text(m.clock).monospacedDigit()
        let st=m.cfg.stats ?? ResultStats()
        Text(m.t("Đã gửi","Sent","已发送")+" \(st.requested) · "+m.t("Lỗi","Errors","错误")+" \(st.failed) · "+m.t("Bỏ lỡ","Missed","错过")+" \(st.missed)").font(.caption)
        Button(m.started==nil ? m.t("Giữ sáng 60 phút","Keep awake 60 min","保持亮屏60分钟") : m.t("Dừng","Stop","停止")){if m.started==nil{m.start(60)}else{m.stop()}}.buttonStyle(CoffeeButton(dark:dark))
    }}
    func powerText(_ v:Int?)->String{guard let v else{return "—"};return v==0 ? m.t("Không bao giờ","Never","从不") : "\(v) "+m.t("phút","min","分钟")}
    func powerSummaryValue(_ value:Int?)->some View {
        Text(powerText(value))
            .font(.system(size:13,weight:.semibold,design:.rounded))
            .monospacedDigit()
            .foregroundStyle(value == nil ? muted : ink)
            .frame(maxWidth:.infinity,alignment:.center)
            .fixedSize(horizontal:false,vertical:true)
    }
    var powerCard:some View{card{
        HStack(spacing:8){
            section(m.t("Thiết lập nguồn","Power settings","电源设置"),"battery.75percent")
            Spacer(minLength:4)
            Button(m.t("Điều chỉnh","Edit","调整")){
                powerBaseline=m.power;powerInputs=m.power.values.map{$0.map(String.init) ?? ""}
                showPower=true;m.refreshPower(force:true)
            }.buttonStyle(CoffeeButton(dark:dark))
        }
        VStack(spacing:0){
            Grid(alignment:.leading,horizontalSpacing:12,verticalSpacing:8){
                GridRow{
                    Color.clear.frame(width:0,height:1)
                    Label(m.t("Dùng pin","Battery","电池"),systemImage:"battery.75percent")
                        .font(.system(size:11,weight:.semibold)).foregroundStyle(muted)
                        .frame(maxWidth:.infinity)
                    Label(m.t("Cắm sạc","AC power","接电"),systemImage:"powerplug")
                        .font(.system(size:11,weight:.semibold)).foregroundStyle(muted)
                        .frame(maxWidth:.infinity)
                }
                Divider().overlay(edge.opacity(0.3)).gridCellUnsizedAxes(.horizontal)
                GridRow{
                    Label(m.t("Tắt màn hình","Display off","关闭屏幕"),systemImage:"display")
                        .font(.system(size:13)).fixedSize(horizontal:false,vertical:true)
                    powerSummaryValue(m.power.batteryDisplay)
                    powerSummaryValue(m.power.acDisplay)
                }
                Divider().overlay(edge.opacity(0.3)).gridCellUnsizedAxes(.horizontal)
                GridRow{
                    Label(m.t("Chế độ ngủ","Sleep","睡眠"),systemImage:"moon")
                        .font(.system(size:13)).fixedSize(horizontal:false,vertical:true)
                    powerSummaryValue(m.power.batterySleep)
                    powerSummaryValue(m.power.acSleep)
                }
            }.frame(maxWidth:.infinity,alignment:.leading)
                .padding(.horizontal,11).padding(.vertical,9)
                .background(field.opacity(0.72),in:RoundedRectangle(cornerRadius:11))
                .overlay(RoundedRectangle(cornerRadius:11).strokeBorder(edge.opacity(0.65),lineWidth:1))
        }
        HStack(alignment:.firstTextBaseline,spacing:8){
            Label(m.t("Lịch tắt máy","Shutdown schedule","关机计划"),systemImage:"clock")
                .font(.system(size:12,weight:.medium)).foregroundStyle(muted)
            Spacer(minLength:8)
            if let next=m.cfg.tasks.filter({$0.action==2 && $0.at>Date()}).map({$0.at}).min(){
                Text(m.formatDate(next))
                    .font(.system(size:12,weight:.semibold)).multilineTextAlignment(.trailing)
                    .fixedSize(horizontal:false,vertical:true)
            }else{
                Text(m.t("Chưa đặt lịch","Not scheduled","尚未安排"))
                    .font(.system(size:12)).foregroundStyle(muted).multilineTextAlignment(.trailing)
            }
        }.padding(.horizontal,3)
    }}
    var powerEditor:some View{VStack(alignment:.leading,spacing:15){
        Text(m.t("Thiết lập nguồn macOS","macOS power settings","macOS 电源设置")).font(.title2.bold())
        Grid(alignment:.leading,horizontalSpacing:16,verticalSpacing:12){
            GridRow{Text("");Text(m.t("Dùng pin","Battery","电池"));Text(m.t("Cắm sạc","AC","接电"))}
            GridRow{Text(m.t("Tắt màn hình","Display off","关闭屏幕"));powerInput(0);powerInput(1)}
            GridRow{Text("Sleep");powerInput(2);powerInput(3)}
        }
        Text(m.t("Nhập phút; 0 = Không bao giờ. macOS có thể yêu cầu quyền quản trị.","Minutes; 0 = Never. macOS may request administrator authorization.","分钟；0 = 从不。macOS 可能需要管理员授权。")).font(.caption)
        Text(m.powerMessage).font(.caption)
        HStack{Button(m.t("Đọc lại","Reload","重新读取")){powerBaseline=m.power;m.refreshPower(force:true);powerInputs=m.power.values.map{$0.map(String.init) ?? ""}};Spacer();Button(m.t("Đóng","Close","关闭")){showPower=false};Button(m.t("Áp dụng","Apply","应用")){m.applyPower(powerInputs,baseline:powerBaseline)}.buttonStyle(.borderedProminent).disabled(m.powerBusy || m.power.values.allSatisfy{$0==nil})}
    }.padding(24).frame(width:560).onChange(of:m.power){x in powerBaseline=x;powerInputs=x.values.map{$0.map(String.init) ?? ""}}}
    func powerInput(_ i:Int)->some View{HStack{TextField("—",text:$powerInputs[i]).frame(width:65);Menu{ForEach([1,2,5,10,15,30,60,120,0],id:\.self){n in Button(powerText(n)){powerInputs[i]=String(n)}}}label:{Image(systemName:"chevron.down")}.menuStyle(.borderlessButton).frame(width:30)}.disabled(m.power.values[i]==nil || m.powerBusy)}
    var appPicker:some View{VStack(alignment:.leading,spacing:12){
        Text(m.t("Chọn ứng dụng","Choose application","选择应用")).font(.title2.bold())
        TextField(m.t("Tìm ứng dụng…","Search apps…","搜索应用…"),text:$appSearch)
        HStack{Toggle(m.t("Đang chạy","Running","运行中"),isOn:$runningOnly);Spacer();Button(m.t("Làm mới","Refresh","刷新")){m.scanApps()}}
        if m.appsLoading{ProgressView(m.t("Đang quét ứng dụng…","Scanning applications…","正在扫描应用…")).frame(maxWidth:.infinity)}
        List(m.apps.filter{(!runningOnly || $0.running) && (appSearch.isEmpty || ($0.name+" "+$0.path).localizedCaseInsensitiveContains(appSearch))}){a in
            Button{m.appPath=a.path;showPicker=false}label:{HStack{Image(nsImage:NSWorkspace.shared.icon(forFile:a.path)).resizable().frame(width:30,height:30);VStack(alignment:.leading){Text(a.name);Text(a.path).font(.caption).lineLimit(1)};Spacer();if a.running{Circle().fill(.green).frame(width:6,height:6)}}}.buttonStyle(.plain)
        }
        HStack{Button(m.t("Duyệt thủ công","Browse manually","手动浏览")){m.selectApp();showPicker=false};Spacer();Button(m.t("Hủy","Cancel","取消")){showPicker=false}}
    }.padding(22).frame(width:660,height:520)}
}

final class Delegate:NSObject,NSApplicationDelegate,NSWindowDelegate {
    let model=Model()
    var window:NSWindow!
    var status:NSStatusItem!
    var hosting:NSHostingView<Content>!
    var themeObservation: AnyCancellable?
    var zoomObservation: AnyCancellable?
    var statusExpanded: Bool {model.started != nil}
    var statusMenu = NSMenu()
    var statusTimer: Timer?
    private var lastStatusKey: String?
    private var statusVisualExpanded: Bool?
    private var statusAnimation: Timer?
    private var statusTargetImage: NSImage?
    let statusIdleCanvasSize=NSSize(width:26,height:20)
    let statusPadding: CGFloat = 8
    var statusSlotWidth: CGFloat { statusIdleCanvasSize.width + statusPadding }
    private lazy var statusCIContext=CIContext(options:[.cacheIntermediates:false])
    var statusIsAnimating: Bool {statusAnimation != nil}
    func applicationDidFinishLaunching(_ notification:Notification){
        hosting=NSHostingView(rootView:Content(m:model))
        window=NSWindow(contentRect:NSRect(x:0,y:0,width:790,height:755),styleMask:[.titled,.closable,.miniaturizable,.resizable],backing:.buffered,defer:false)
        window.title="Keep Screen On – Apps Schedule";window.titlebarAppearsTransparent=false;window.collectionBehavior.insert(.fullScreenPrimary);window.contentView=hosting;window.delegate=self;window.minSize=NSSize(width:680,height:680);window.center()
        themeObservation=model.$cfg.map{$0.theme}.removeDuplicates().sink { [weak self] theme in
            self?.window.appearance = theme == 2 ? nil : NSAppearance(named:theme == 0 ? .darkAqua : .aqua)
        }
        zoomObservation=model.$cfg.map{$0.zoom ?? 100}.removeDuplicates().sink{[weak self] n in
            guard let self else{return};let factor=CGFloat(min(125,max(90,n)))/100
            let bounds=self.window.screen?.visibleFrame ?? NSScreen.main?.visibleFrame ?? NSRect(x:0,y:0,width:1600,height:1000)
            self.window.setContentSize(NSSize(width:min(bounds.width,max(680,790*factor)),height:min(max(680,bounds.height-36),max(680,755*factor))))
        }
        status=NSStatusBar.system.statusItem(withLength:statusSlotWidth)
        statusMenu.delegate=self
        // A status item with a permanently assigned menu opens it on either click.
        // Keep the menu detached until a right-click explicitly requests it.
        status.menu=nil
        status.button?.target=self
        status.button?.action=#selector(statusClicked(_:))
        status.button?.sendAction(on:[.leftMouseUp,.rightMouseUp])
        status.button?.imageScaling = .scaleNone
        refreshStatus()
        let timer=Timer(timeInterval:0.5,repeats:true){[weak self] _ in self?.refreshStatus()}
        RunLoop.main.add(timer,forMode:.common)
        statusTimer=timer
        model.reveal={[weak self] in self?.show()}
        show()
        if model.capture { DispatchQueue.main.asyncAfter(deadline:.now()+1){self.capture(0)} }
    }
    @objc func statusClicked(_ sender:NSStatusBarButton){
        if NSApp.currentEvent?.type == .rightMouseUp || NSApp.currentEvent?.modifierFlags.contains(.control) == true {
            statusMenu.popUp(positioning:nil,at:NSPoint(x:0,y:sender.bounds.minY),in:sender)
        } else { toggleStatus() }
    }
    func toggleStatus(){
        if model.started != nil {model.stop()}
        else {
            model.error=""
            model.start()
            if model.started == nil {model.tab=0;show()}
        }
        refreshStatus()
    }
    var statusCountdown: String {
        guard model.started != nil else {return ""}
        guard let end=model.end else {return "∞"}
        let n=max(0,Int(ceil(end.timeIntervalSinceNow)))
        if n>=3600{return String(format:"%dh%02d",n/3600,n/60%60)}
        return String(format:"%02d:%02d",n/60,n%60)
    }
    func refreshStatus(){
        guard let button=status?.button else{return}
        let expanded=statusExpanded
        let value=expanded ? statusCountdown : ""
        let key="\(expanded)|\(value)"
        guard key != lastStatusKey else{return};lastStatusKey=key
        let changed=statusVisualExpanded != nil && statusVisualExpanded != expanded
        statusVisualExpanded=expanded
        let symbol=NSImage(systemSymbolName:"display",accessibilityDescription:"Keep Screen On") ?? NSImage(size:NSSize(width:18,height:14))
        symbol.isTemplate=true
        let font=NSFont.monospacedDigitSystemFont(ofSize:11,weight:.medium)
        let attrs:[NSAttributedString.Key:Any]=[.font:font,.foregroundColor:NSColor.black]
        let textSize=(value as NSString).size(withAttributes:attrs)
        let canvasSize=expanded ? NSSize(width:ceil(textSize.width)+35.0,height:20) : statusIdleCanvasSize
        let image=NSImage(size:canvasSize,flipped:false){rect in
            if expanded {
                let pillWidth=min(rect.width-1.5,ceil(textSize.width)+35)
                NSColor.black.setStroke()
                let outline=NSBezierPath(roundedRect:NSRect(x:0.75,y:1,width:pillWidth,height:18),xRadius:9,yRadius:9)
                outline.lineWidth=1;outline.stroke()
                (value as NSString).draw(at:NSPoint(x:27,y:(20-textSize.height)/2),withAttributes:attrs)
            }
            let scale=min(18/max(1,symbol.size.width),16/max(1,symbol.size.height))
            let w=symbol.size.width*scale,h=symbol.size.height*scale
            symbol.draw(in:NSRect(x:(expanded ? 7.0 : 4.0)+(18-w)/2,y:(20-h)/2,width:w,height:h),from:.zero,operation:.sourceOver,fraction:1)
            return true
        }
        image.isTemplate=true
        statusTargetImage=image
        button.toolTip=expanded ? model.t("Bấm để dừng giữ sáng","Click to stop keeping screen on","点击停止保持亮屏") : model.t("Bấm để bắt đầu giữ sáng","Click to keep screen on","点击保持亮屏")
        if changed && !NSWorkspace.shared.accessibilityDisplayShouldReduceMotion && !model.capture {
            animateStatus()
        }else if !statusIsAnimating{
            applyStatusTarget()
        }
    }
    private func applyStatusTarget(){
        guard let button=status?.button,let image=statusTargetImage else{return}
        setStatusImage(image,on:button)
        button.imagePosition = .imageOnly
    }
    private func setStatusImage(_ image:NSImage,on button:NSStatusBarButton){
        let length=image.size.width+statusPadding
        if abs(status.length-length)>0.1 { status.length=length }
        button.image=image
    }
    private func blurredStatus(_ source:NSImage,input:CIImage?,radius:CGFloat)->NSImage{
        guard radius>0.03,let input else{return source}
        let scaledRadius=radius*input.extent.width/max(1,source.size.width)
        let output=input.applyingFilter("CIGaussianBlur",parameters:[kCIInputRadiusKey:scaledRadius]).cropped(to:input.extent)
        guard let cg=statusCIContext.createCGImage(output,from:input.extent) else{return source}
        let image=NSImage(cgImage:cg,size:source.size);image.isTemplate=true;return image
    }
    private func animateStatus(){
        statusAnimation?.invalidate()
        guard let button=status?.button,let old=button.image,let target=statusTargetImage else{statusAnimation=nil;applyStatusTarget();return}
        let oldInput=old.tiffRepresentation.flatMap{CIImage(data:$0)}
        let targetInput=target.tiffRepresentation.flatMap{CIImage(data:$0)}
        let start=ProcessInfo.processInfo.systemUptime
        let duration=0.32
        // Switch native width only at peak blur. Each raster keeps its own size.
        let timer=Timer(timeInterval:1.0/60.0,repeats:true){[weak self] timer in
            guard let self,let button=self.status?.button else{timer.invalidate();return}
            let p=max(0,min(1,(ProcessInfo.processInfo.systemUptime-start)/duration))
            if p>=1{timer.invalidate();self.statusAnimation=nil;self.applyStatusTarget();return}
            let phase=CGFloat(p<0.5 ? p*2 : (1-p)*2)
            let eased=phase*phase*(3-2*phase)
            self.setStatusImage(self.blurredStatus(p<0.5 ? old : target,input:p<0.5 ? oldInput : targetInput,radius:2.0*eased),on:button)
        }
        statusAnimation=timer
        RunLoop.main.add(timer,forMode:.common)
    }
    @objc func show(){window.makeKeyAndOrderFront(nil);NSApp.activate(ignoringOtherApps:true)}
    @objc func start(){model.start(0);refreshStatus()}
    @objc func stop(){model.stop();refreshStatus()}
    @objc func cancel(){model.cancel()}
    @objc func quit(){NSApp.terminate(nil)}
    func windowShouldClose(_ sender:NSWindow)->Bool{sender.orderOut(nil);return false}
    func applicationShouldHandleReopen(_ sender:NSApplication,hasVisibleWindows:Bool)->Bool{show();return true}
    func applicationWillTerminate(_ notification:Notification){statusTimer?.invalidate();statusAnimation?.invalidate();model.stop();model.save()}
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
    func menuDidClose(_ menu:NSMenu){ if menu === statusMenu {status.menu=nil} }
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
