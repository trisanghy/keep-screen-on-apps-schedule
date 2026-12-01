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
        if let task = pending { pendingUntil = task.at; if revealWindow && (previous?.id != task.id || previous?.at != task.at) { tab = 1; reveal?() } }
    }
    func cancel() {
        if let p = pending { _ = consume(p, at:p.at); pending = nil; log(p,t("Đã hủy","Cancelled","已取消")); updateWarning(Date(), revealWindow:false) }
    }
    func tick(at date: Date = Date()) {
        now = date
        if let end, now >= end { stop() }
        if capture { return }
        for task in cfg.tasks.filter({ $0.at <= date }) {
            guard consume(task, at:date) else { continue }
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
    @Environment(\.isEnabled) private var enabled
    func makeBody(configuration: Configuration) -> some View {
        let accent = Color(red:0.55,green:0.25,blue:0.92)
        let normal = dark ? Color(red:0.16,green:0.12,blue:0.25) : Color.white
        let chosen = dark ? Color(red:0.29,green:0.17,blue:0.46) : Color(red:0.91,green:0.85,blue:1)
        let colors = prominent ? [Color(red:0.68,green:0.34,blue:0.98),Color(red:0.39,green:0.16,blue:0.84)] : [selected ? chosen : normal,selected ? chosen : normal]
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
    var dark: Bool { m.cfg.theme == 2 ? systemScheme == .dark : m.cfg.theme == 0 }
    var accent: Color { Color(red:0.56,green:0.29,blue:0.94) }
    var ink: Color { dark ? Color(red:0.97,green:0.95,blue:1) : Color(red:0.18,green:0.12,blue:0.28) }
    var muted: Color { dark ? Color(red:0.76,green:0.70,blue:0.86) : Color(red:0.39,green:0.33,blue:0.48) }
    var field: Color { dark ? Color(red:0.16,green:0.12,blue:0.25) : .white }
    var edge: Color { accent.opacity(dark ? 0.42 : 0.26) }
    var background: LinearGradient { LinearGradient(colors: dark ? [Color(red:0.12,green:0.075,blue:0.21),Color(red:0.065,green:0.05,blue:0.125)] : [Color(red:0.98,green:0.96,blue:1),Color(red:0.93,green:0.90,blue:0.98)],startPoint:.topLeading,endPoint:.bottomTrailing) }
    var actionIcons: [String] { ["play.fill","stop.fill","power","moon.fill","arrow.clockwise"] }
    var tabs: [String] { [m.t("Màn hình","Screen","屏幕"),m.t("Lịch tác vụ","Schedules","计划任务"),m.t("Cài đặt","Settings","设置")] }
    var body: some View {
        VStack(alignment:.leading,spacing:15) {
            header
            navigation
            if let p=m.pending { warning(p) }
            ScrollView {
                VStack(alignment:.leading,spacing:15) {
                    if m.tab == 0 { screen }
                    else if m.tab == 1 { schedule }
                    else { settings }
                    if !m.error.isEmpty {
                        HStack { Image(systemName:"exclamationmark.circle");Text(m.error).font(.callout);Spacer();Button { m.error="" } label:{Image(systemName:"xmark")}.buttonStyle(.plain) }
                            .foregroundStyle(dark ? Color.orange : Color(red:0.65,green:0.21,blue:0.1)).padding(12).background(field,in:RoundedRectangle(cornerRadius:10))
                    }
                }.padding(2)
            }
            HStack(spacing:7) {
                Image(systemName:"info.circle")
                Text(m.t("Đóng cửa sổ để chạy nền. Điều khiển nhanh từ thanh menu.","Runs in the background. Use the menu bar for quick control.","关闭窗口后继续运行，可通过菜单栏快速控制。"))
            }.font(.system(size:12)).foregroundStyle(muted).frame(maxWidth:.infinity)
        }
        .padding(22).frame(minWidth:660,minHeight:650)
        .foregroundStyle(ink).background(background).tint(accent)
        .environment(\.colorScheme,dark ? .dark : .light)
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
            Text("NATIVE  /  2.0 β17").font(.system(size:10,weight:.semibold,design:.monospaced)).foregroundStyle(muted)
        }
    }
    var navigation: some View {
        HStack(spacing:5) {
            ForEach(0..<3) { i in
                Button { withAnimation(.easeInOut(duration:0.16)){m.tab=i} } label: {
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
    var screen: some View {
        VStack(alignment:.leading,spacing:17) {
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
            }.padding(24).frame(maxWidth:.infinity)
                .background(LinearGradient(colors:dark ? [Color(red:0.34,green:0.18,blue:0.60),Color(red:0.18,green:0.105,blue:0.34),Color(red:0.29,green:0.13,blue:0.49)] : [Color(red:0.93,green:0.86,blue:1),Color.white,Color(red:0.91,green:0.85,blue:1)],startPoint:.topLeading,endPoint:.bottomTrailing),in:RoundedRectangle(cornerRadius:22))
                .overlay(RoundedRectangle(cornerRadius:22).strokeBorder(accent.opacity(0.7),lineWidth:1))
            section(m.t("Chọn thời gian nhanh","Quick presets","快捷预设"),"bolt.fill")
            HStack(spacing:8) {
                ForEach([15,30,60,120],id:\.self){n in
                    Button {m.unlimited=false;m.minutes=String(n)} label:{ Text("\(n) "+m.t("phút","min","分钟")).frame(maxWidth:.infinity) }
                        .buttonStyle(CoffeeButton(selected:!m.unlimited && Int(m.minutes)==n,dark:dark))
                }
                Button {m.unlimited=true} label:{Text("∞  "+m.t("Vô hạn","Unlimited","无限制")).lineLimit(1).minimumScaleFactor(0.75).frame(maxWidth:.infinity)}
                    .buttonStyle(CoffeeButton(selected:m.unlimited,dark:dark))
            }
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
            HStack(spacing:12) {
                Button {minuteFocus=false;m.error="";m.start()} label:{Label(m.t("Bắt đầu","Start","开始"),systemImage:"play.fill").frame(maxWidth:.infinity).padding(.vertical,5)}
                    .buttonStyle(CoffeeButton(prominent:true,dark:dark))
                Button {m.stop()} label:{Label(m.t("Dừng","Stop","停止"),systemImage:"stop.fill").frame(maxWidth:.infinity).padding(.vertical,5)}
                    .buttonStyle(CoffeeButton(dark:dark)).disabled(m.started==nil)
            }
        }
    }
    func adjust(_ n:Int){m.unlimited=false;m.minutes=String(max(1,min(10080,(Int(m.minutes) ?? 1)+n)))}
    func fieldTitle(_ value:String)->some View {Text(value).font(.system(size:12,weight:.medium)).foregroundStyle(muted)}
    var schedule: some View {
        VStack(alignment:.leading,spacing:13) {
            card {
                section(editing == nil ? m.t("Tạo lịch mới","New schedule","新建计划") : m.t("Chỉnh sửa lịch","Edit schedule","编辑计划"),"calendar.badge.plus",m.t("Hẹn giờ ứng dụng hoặc tác vụ nguồn.","Schedule an app or power action.","安排应用或电源任务。"))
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
            upcoming
            history
        }
    }
    var appRow: some View {
        VStack(alignment:.leading,spacing:5) {
            fieldTitle(m.t("Ứng dụng","Application","应用"))
            HStack(spacing:8) {
                Button {m.selectApp()} label:{Label(m.t("Chọn app","Select app","选择应用"),systemImage:"folder")}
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
    func edit(_ a:TaskItem){editing=a.id;m.action=a.action;m.appPath=a.path;m.when=a.at;m.repeatMode=a.repeatMode}
    func empty(_ text:String,_ icon:String)->some View {
        HStack(spacing:8){Image(systemName:icon);Text(text)}.font(.system(size:13)).foregroundStyle(muted).frame(maxWidth:.infinity).padding(.vertical,12)
            .background(field,in:RoundedRectangle(cornerRadius:11))
    }
    var upcoming: some View {
        card {
            HStack {section(m.t("Lịch sắp tới","Upcoming","即将执行"),"calendar");Spacer();Text("\(m.cfg.tasks.count)").font(.caption.monospacedDigit()).padding(.horizontal,10).padding(.vertical,5).background(accent.opacity(0.18),in:Capsule())}
            if m.cfg.tasks.isEmpty {empty(m.t("Chưa có lịch tác vụ","No upcoming schedules","暂无计划"),"calendar")}
            ForEach(m.cfg.tasks.sorted(by:{$0.at<$1.at})){a in
                HStack(spacing:10) {
                    if !a.path.isEmpty {Image(nsImage:NSWorkspace.shared.icon(forFile:a.path)).resizable().frame(width:30,height:30)}
                    else {Image(systemName:actionIcons[a.action]).frame(width:30,height:30).background(accent.opacity(0.18),in:RoundedRectangle(cornerRadius:8))}
                    VStack(alignment:.leading,spacing:3) {
                        Text(m.actions[a.action]+(a.path.isEmpty ? "" : " · "+URL(fileURLWithPath:a.path).deletingPathExtension().lastPathComponent)).font(.system(size:13,weight:.semibold)).lineLimit(1)
                        Text(a.at.formatted(date:.abbreviated,time:.shortened)).font(.system(size:12)).foregroundStyle(muted)
                    }
                    Spacer(minLength:3)
                    Text(m.repeats[a.repeatMode]).font(.caption).padding(.horizontal,9).padding(.vertical,5).background(accent.opacity(0.16),in:Capsule())
                    Menu {
                        Button(m.t("Chỉnh sửa","Edit","编辑")){edit(a)}
                        Button(m.t("Xóa","Delete","删除"),role:.destructive){m.cfg.tasks.removeAll{$0.id==a.id};if editing==a.id{editing=nil};m.save()}
                    } label:{Image(systemName:"ellipsis").frame(width:24,height:25)}.menuStyle(.borderlessButton).menuIndicator(.hidden)
                }.padding(9).background(field,in:RoundedRectangle(cornerRadius:11))
            }
        }
    }
    var history: some View {
        card {
            HStack {section(m.t("Nhật ký","History","记录"),"clock.arrow.circlepath");Spacer();Text("\(m.cfg.history.count)").font(.caption.monospacedDigit()).foregroundStyle(muted)}
            if m.cfg.history.isEmpty {empty(m.t("Chưa có hoạt động","No activity yet","暂无记录"),"clock")}
            ForEach(Array(m.cfg.history.enumerated()),id:\.offset){entry in
                HStack(spacing:8){Image(systemName:"clock").foregroundStyle(muted);Text(entry.element).font(.system(size:12)).fixedSize(horizontal:false,vertical:true);Spacer(minLength:0)}
                    .padding(9).frame(maxWidth:.infinity,alignment:.leading).background(field,in:RoundedRectangle(cornerRadius:10))
            }
        }
    }
    var settings: some View {
        VStack(alignment:.leading,spacing:14) {
            card {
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
            }
            card {
                section(m.t("Chạy nền","Background behavior","后台运行"),"bolt.horizontal.circle",m.t("Quản lý cách tiện ích hoạt động.","Manage background operation.","管理后台行为。"))
                HStack {
                    section(m.t("Khởi động khi đăng nhập","Launch at login","登录时启动"),"power",m.t("Tự mở ứng dụng khi đăng nhập macOS.","Open automatically when you log in.","登录 macOS 时自动启动。"))
                    Spacer()
                    Toggle("",isOn:Binding(get:{m.login},set:{m.setLogin($0)})).toggleStyle(.switch).labelsHidden().tint(accent).accessibilityLabel(m.t("Khởi động khi đăng nhập","Launch at login","登录时启动"))
                }
            }
            card {
                HStack(alignment:.top,spacing:10){Image(systemName:"info.circle").font(.title3);Text(m.t("Cấu hình chỉ lưu trên máy Mac. Lịch tác vụ yêu cầu ứng dụng tiếp tục chạy nền.","Settings stay on your Mac. Schedules require the app to keep running.","设置仅保存在本机，任务需要应用保持后台运行。")).font(.callout)}
                    .foregroundStyle(muted)
            }
            Link("MIT License",destination:URL(string:"https://github.com/trisanghy/keep-screen-on-apps-schedule/blob/main/LICENSE")!).font(.caption).foregroundStyle(accent).frame(maxWidth:.infinity)
        }
    }
}

final class Delegate:NSObject,NSApplicationDelegate,NSWindowDelegate {
    let model=Model()
    var window:NSWindow!
    var status:NSStatusItem!
    var hosting:NSHostingView<Content>!
    var themeObservation: AnyCancellable?
    var statusExpanded = false
    var statusMenu = NSMenu()
    var statusTimer: Timer?
    private var lastStatusKey: String?
    func applicationDidFinishLaunching(_ notification:Notification){
        hosting=NSHostingView(rootView:Content(m:model))
        window=NSWindow(contentRect:NSRect(x:0,y:0,width:790,height:755),styleMask:[.titled,.closable,.miniaturizable,.resizable],backing:.buffered,defer:false)
        window.title="Keep Screen On – Apps Schedule";window.titlebarAppearsTransparent=true;window.contentView=hosting;window.delegate=self;window.minSize=NSSize(width:680,height:680);window.center()
        themeObservation=model.$cfg.map{$0.theme}.removeDuplicates().sink { [weak self] theme in
            self?.window.appearance = theme == 2 ? nil : NSAppearance(named:theme == 0 ? .darkAqua : .aqua)
        }
        status=NSStatusBar.system.statusItem(withLength:NSStatusItem.squareLength)
        statusMenu.delegate=self
        // A status item with a permanently assigned menu opens it on either click.
        // Keep the menu detached until a right-click explicitly requests it.
        status.menu=nil
        status.button?.target=self
        status.button?.action=#selector(statusClicked(_:))
        status.button?.sendAction(on:[.leftMouseUp,.rightMouseUp])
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
            status.menu=statusMenu
            sender.performClick(nil)
        } else { toggleStatus() }
    }
    func toggleStatus(){statusExpanded.toggle();refreshStatus()}
    var statusCountdown: String {
        guard model.started != nil else {return ""}
        guard let end=model.end else {return "∞"}
        let n=max(0,Int(ceil(end.timeIntervalSinceNow)))
        if n>=3600{return String(format:"%dh%02d",n/3600,n/60%60)}
        return String(format:"%02d:%02d",n/60,n%60)
    }
    func refreshStatus(){
        guard let button=status?.button else{return}
        let value=statusExpanded ? statusCountdown : ""
        let key="\(statusExpanded)|\(value)"
        guard key != lastStatusKey else{return};lastStatusKey=key
        let symbol=NSImage(systemSymbolName:"display",accessibilityDescription:"Keep Screen On")
        if !statusExpanded {
            status.length=NSStatusItem.squareLength
            symbol?.isTemplate=true;button.image=symbol;button.imagePosition = .imageOnly
            return
        }
        let font=NSFont.monospacedDigitSystemFont(ofSize:11,weight:.medium)
        let attrs:[NSAttributedString.Key:Any]=[.font:font,.foregroundColor:NSColor.black]
        let size=(value as NSString).size(withAttributes:attrs)
        let width:CGFloat=value.isEmpty ? 32 : ceil(size.width)+35
        let image=NSImage(size:NSSize(width:width,height:20),flipped:false){rect in
            NSColor.black.setStroke()
            let outline=NSBezierPath(roundedRect:rect.insetBy(dx:0.75,dy:1.0),xRadius:9,yRadius:9);outline.lineWidth=1.0;outline.stroke()
            symbol?.draw(in:NSRect(x:value.isEmpty ? (width-16)/2 : 7,y:2,width:16,height:16),from:.zero,operation:.sourceOver,fraction:1)
            if !value.isEmpty{(value as NSString).draw(at:NSPoint(x:27,y:(20-size.height)/2),withAttributes:attrs)}
            return true
        }
        image.isTemplate=true;status.length=width+5;button.image=image;button.imagePosition = .imageOnly
    }
    @objc func show(){window.makeKeyAndOrderFront(nil);NSApp.activate(ignoringOtherApps:true)}
    @objc func start(){model.start(0);refreshStatus()}
    @objc func stop(){model.stop();refreshStatus()}
    @objc func cancel(){model.cancel()}
    @objc func quit(){NSApp.terminate(nil)}
    func windowShouldClose(_ sender:NSWindow)->Bool{sender.orderOut(nil);return false}
    func applicationShouldHandleReopen(_ sender:NSApplication,hasVisibleWindows:Bool)->Bool{show();return true}
    func applicationWillTerminate(_ notification:Notification){statusTimer?.invalidate();model.stop();model.save()}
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
