import AppKit
import CoreImage
import SwiftUI
import IOKit.pwr_mgt
import ServiceManagement
import Combine
import Carbon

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
    var accentName: String? = nil
    var customRGB: [Double]? = nil
    var zoom: Int? = nil
    var sort: Int? = nil
    var notify: Bool? = nil
    var stats: ResultStats? = nil
    var durationMinutes: Int? = nil
    var keepUnlimited: Bool? = nil
    var autoUpdate: Bool? = nil
    var hideAtLogin: Bool? = nil
    var hideAfterStart: Bool? = nil
}
enum AutomationPermission: Equatable {
    case unchecked, granted, needsConsent, denied, unavailable
    static func from(_ status:OSStatus)->Self{
        switch status {
        case noErr:return .granted
        case OSStatus(errAEEventWouldRequireUserConsent):return .needsConsent
        case OSStatus(errAEEventNotPermitted):return .denied
        default:return .unavailable
        }
    }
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
    @Published var updateMessage = ""
    @Published var updateBusy = false
    @Published var updateFraction:Double?
    private(set) var manualUpdatePriority=false
    struct UpdateBuild:Decodable,Identifiable {
        let build:Int
        let version:String
        var id:Int{build}
    }
    @Published var updateBuilds:[UpdateBuild]=[]
    @Published var selectedUpdateBuild=0
    @Published var updateListBusy=false
    @Published var updateCatalogLoaded=false
    struct UpdateCI:Decodable{
        let run_number:Int
        let status:String
        let conclusion:String?
        var build:Int{100000+run_number}
    }
    struct UpdateCIResponse:Decodable{let workflow_runs:[UpdateCI]}
    @Published var latestCI:UpdateCI?
    var pendingCIText:String?{
        guard updateCatalogLoaded,let ci=latestCI,ci.build>(latestUpdate?.build ?? 0) else{return nil}
        if ci.status != "completed"{
            return t("CI đang tạo bản mới. Chưa có DMG để cài.","CI is preparing a newer build. No DMG yet.","CI 正在生成新版，DMG 尚未就绪。")
        }
        if ci.conclusion != "success"{
            return t("CI bản mới chưa thành công. Đang giữ bản đã kiểm thử.","The newer CI build did not succeed. Keeping the verified version.","新版 CI 未成功，保留已验证版本。")
        }
        return t("Bản mới chưa xuất hiện trong danh sách DMG.","The newer build is not in the DMG catalog yet.","新版尚未出现在 DMG 列表。")
    }
    private func refreshCIStatus(){
        guard let url=URL(string:"https://api.github.com/repos/trisanghy/keep-screen-on-apps-schedule/actions/workflows/release.yml/runs?branch=main&per_page=1") else{return}
        var request=URLRequest(url:url,cachePolicy:.reloadIgnoringLocalCacheData,timeoutInterval:12)
        request.setValue("application/vnd.github+json",forHTTPHeaderField:"Accept")
        request.setValue("no-cache",forHTTPHeaderField:"Cache-Control")
        URLSession.shared.dataTask(with:request){[weak self] data,response,_ in
            guard let data,let http=response as? HTTPURLResponse,http.statusCode==200,
                let ci=try? JSONDecoder().decode(UpdateCIResponse.self,from:data) else{return}
            DispatchQueue.main.async{self?.latestCI=ci.workflow_runs.first}
        }.resume()
    }
    @Published var showUpdateConsent=false
    private var consentBuild:Int?
    var installedVersion:String {Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String ?? "—"}
    var latestUpdate:UpdateBuild? {updateBuilds.max{$0.build<$1.build}}
    var selectedUpdate:UpdateBuild? {selectedUpdateBuild==0 ? latestUpdate : selectableBuilds.first{$0.build==selectedUpdateBuild}}
    var canInstallUpdate:Bool {updateCatalogLoaded && (selectedUpdate?.build ?? 0)>installedBuild && !updateBusy && !updateListBusy}
    var updateStatusText:String{
        if updateBusy{return updateMessage.isEmpty ? t("Đang chuẩn bị cập nhật…","Preparing update…","正在准备更新…") : updateMessage}
        if updateListBusy{return t("Đang kiểm tra…","Checking…","正在检查…")}
        if !updateCatalogLoaded{return t("Chưa kiểm tra phiên bản","Versions not checked","尚未检查版本")}
        guard let latest=latestUpdate else{return t("Chưa có DMG","No DMG available","暂无 DMG")}
        return latest.build>installedBuild ? t("Có bản cập nhật","Update available","有可用更新") : t("Đã dùng DMG mới nhất","Latest DMG installed","已安装最新 DMG")
    }
    func cancelUpdateMigration(){
        consentBuild=nil;showUpdateConsent=false
        finishManualUpdatePriority()
        updateMessage=t("Đã hủy cập nhật.","Update cancelled.","已取消更新。")
    }
    func confirmUpdateMigration(){
        guard let build=consentBuild else{return}
        consentBuild=nil;showUpdateConsent=false
        checkUpdate(manual:true,confirmedBuild:build)
    }
    var installedBuild:Int {Int(Bundle.main.infoDictionary?["CFBundleVersion"] as? String ?? "") ?? 0}
    var selectableBuilds:[UpdateBuild]{updateBuilds.filter{$0.build>installedBuild}.sorted{$0.build>$1.build}}
    func refreshUpdateBuilds(){
        guard !capture,!updateListBusy,!updateBusy,ProcessInfo.processInfo.environment["KSO_TEST_CONFIG"] == nil,
            let helper=Bundle.main.resourceURL?.appendingPathComponent("UPDATE_MAC.sh") else{return}
        updateListBusy=true;updateMessage="";latestCI=nil
        refreshCIStatus()
        let bundle=Bundle.main.bundleURL.path
        DispatchQueue.global(qos:.utility).async{[weak self] in
            let p=Process();let pipe=Pipe();p.executableURL=URL(fileURLWithPath:"/bin/bash")
            p.arguments=[helper.path,"--list",bundle];p.standardOutput=pipe;p.standardError=pipe
            var data=Data();var status:Int32=1
            do{try p.run();data=pipe.fileHandleForReading.readDataToEndOfFile();p.waitUntilExit();status=p.terminationStatus}catch{data=Data(error.localizedDescription.utf8)}
            let builds=status==0 ? try? JSONDecoder().decode([UpdateBuild].self,from:data) : nil
            let message=String(data:data,encoding:.utf8) ?? ""
            DispatchQueue.main.async{
                guard let self else{return}
                self.updateListBusy=false
                if let builds{
                    self.updateCatalogLoaded=true;self.updateBuilds=builds
                    if !self.selectableBuilds.contains(where:{$0.build==self.selectedUpdateBuild}){self.selectedUpdateBuild=0}
                    self.updateMessage=""
                }else{self.updateCatalogLoaded=false;self.updateMessage=message.isEmpty ? self.t("Không đọc được danh sách DMG.","Unable to load DMG list.","无法读取 DMG 列表。") : message}
            }
        }
    }
    private var updateTimer: Timer?
    @Published var login = false
    @Published var loginPermission: SMAppService.Status = .notRegistered
    @Published var automationPermission: AutomationPermission = .unchecked
    @Published var permissionBusy = false
    func refreshLoginPermission(){
        loginPermission=SMAppService.mainApp.status
        login=loginPermission == .enabled
    }
    func openAutomationSettings(){
        if let url=URL(string:"x-apple.systempreferences:com.apple.preference.security?Privacy_Automation"){NSWorkspace.shared.open(url)}
    }
    func checkPermissions(request:Bool=false){
        guard !capture,!permissionBusy,ProcessInfo.processInfo.environment["KSO_TEST_CONFIG"] == nil else{return}
        refreshLoginPermission()
        permissionBusy=true
        let probe:()->Void = { [weak self] in
            DispatchQueue.global(qos:.userInitiated).async {
                let target=NSAppleEventDescriptor(bundleIdentifier:"com.apple.systemevents")
                let result=AutomationPermission.from(AEDeterminePermissionToAutomateTarget(target.aeDesc,typeWildCard,typeWildCard,request))
                DispatchQueue.main.async {
                    guard let self else{return}
                    self.automationPermission=result;self.permissionBusy=false
                    if request && result != .granted {self.openAutomationSettings()}
                }
            }
        }
        if NSRunningApplication.runningApplications(withBundleIdentifier:"com.apple.systemevents").isEmpty {
            guard let url=NSWorkspace.shared.urlForApplication(withBundleIdentifier:"com.apple.systemevents") else{automationPermission = .unavailable;permissionBusy=false;return}
            let config=NSWorkspace.OpenConfiguration();config.activates=false
            NSWorkspace.shared.openApplication(at:url,configuration:config){[weak self] app,error in
                DispatchQueue.main.async{
                    guard let self else{return}
                    guard app != nil,error == nil else{self.automationPermission = .unavailable;self.permissionBusy=false;return}
                    probe()
                }
            }
        }else{probe()}
    }
    var automationText:String{
        switch automationPermission{
        case .unchecked:return t("Chưa kiểm tra","Not checked","尚未检查")
        case .granted:return t("Đã cấp quyền","Granted","已授权")
        case .needsConsent:return t("Chưa cấp quyền","Needs permission","需要授权")
        case .denied:return t("Quyền bị từ chối","Denied","已拒绝")
        case .unavailable:return t("Chưa xác định được","Unable to determine","无法确定")
        }
    }
    var loginPermissionText:String{
        switch loginPermission{
        case .enabled:return t("Đã bật","Enabled","已启用")
        case .requiresApproval:return t("Cần cho phép trong macOS","Needs approval in macOS","需要系统批准")
        case .notRegistered:return t("Chưa bật (tùy chọn)","Not enabled (optional)","未启用（可选）")
        default:return t("Chưa xác định được","Unable to determine","无法确定")
        }
    }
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
    var hideWindowAfterStart: (() -> Void)?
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
        if !KSOTheme.legacyOrder.indices.contains(cfg.theme) { cfg.theme = 0 }; cfg.tasks = cfg.tasks.filter { (0...4).contains($0.action) && (0...2).contains($0.repeatMode) }
        if let n=cfg.durationMinutes,(1...10080).contains(n){minutes=String(n)}
        unlimited=cfg.keepUnlimited ?? false
        if !capture { refreshLoginPermission(); if migratedLanguage { save() } }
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
    // Presets select and start in one action, replacing any running timer.
    func startPreset(_ n:Int) {
        guard [0,15,30,60,120].contains(n) else{return}
        error=""
        unlimited=n==0
        if n>0{minutes=String(n)}
        start(n)
        now=Date()
    }
    func start(_ n: Int? = nil) {
        if n == nil && !unlimited && !(Int(minutes).map{(1...10080).contains($0)} ?? false) { error = "1–10080"; return }
        stop()
        let duration = n ?? (unlimited ? 0 : Int(minutes)!)
        let result = IOPMAssertionCreateWithName(kIOPMAssertionTypePreventUserIdleDisplaySleep as CFString, IOPMAssertionLevel(kIOPMAssertionLevelOn), "Keep Screen On" as CFString, &assertion)
        if result != kIOReturnSuccess { assertion = 0; error = "IOKit error: \(result)"; return }
        started = Date(); end = duration == 0 ? nil : Date().addingTimeInterval(Double(duration)*60)
        if hideAfterStart && !capture { hideWindowAfterStart?() }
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
        if manualUpdatePriority{skipDueUpdateTasks(at:date);return}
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
    // Explicit manual install takes precedence over scheduled/queued actions.
    // Preserve future schedules and advance recurring occurrences through consume().
    func beginManualUpdatePriority(at date:Date=Date()){
        guard !manualUpdatePriority else{return}
        manualUpdatePriority=true
        let queued=manualTask
        let warning=pending
        let warningIsManual=queued?.id==warning?.id && pendingUntil==manualDeadline
        manualTask=nil;pending=nil
        if let queued{log(queued,t("Đã hủy","Cancelled","已取消"))}
        if let warning,!warningIsManual,consume(warning,at:warning.at){log(warning,t("Đã hủy","Cancelled","已取消"))}
        skipDueUpdateTasks(at:date)
    }
    private func skipDueUpdateTasks(at date:Date){
        for task in cfg.tasks.filter({$0.at<=date}){
            if consume(task,at:date){log(task,t("Đã hủy","Cancelled","已取消"))}
        }
    }
    func finishManualUpdatePriority(at date:Date=Date()){
        guard manualUpdatePriority else{return}
        skipDueUpdateTasks(at:date)
        manualUpdatePriority=false
        updateWarning(date,revealWindow:false)
    }
    private func receiveUpdatePhase(_ phase:String){
        updateFraction=nil
        switch phase{
        case "checking":updateMessage=t("Đang kiểm tra bản cập nhật…","Checking update…","正在检查更新…")
        case "downloading":updateMessage=t("Đang tải DMG…","Downloading DMG…","正在下载 DMG…")
        case "verifying":updateMessage=t("Đang xác minh DMG…","Verifying DMG…","正在验证 DMG…")
        case "mounting":updateMessage=t("Đang mở và sao chép ứng dụng…","Opening and copying app…","正在打开并复制应用…")
        case "signing":updateMessage=t("Đang kiểm tra chữ ký…","Checking signature…","正在检查签名…")
        case "ready":updateMessage=t("Đang chuẩn bị cài đặt…","Preparing installation…","正在准备安装…")
        default:break
        }
    }
    private var idleForUpdate: Bool {
        let limit=Date().addingTimeInterval(300)
        return started == nil && pending == nil && manualTask == nil && !powerBusy && !cfg.tasks.contains{$0.at <= limit}
    }
    func beginUpdates(){
        guard !capture,ProcessInfo.processInfo.environment["KSO_TEST_CONFIG"] == nil else{return}
        updateTimer=Timer.scheduledTimer(withTimeInterval:900,repeats:true){[weak self] _ in self?.checkUpdate(manual:false)}
        DispatchQueue.main.asyncAfter(deadline:.now()+20){[weak self] in self?.checkUpdate(manual:false)}
    }
    func checkUpdate(manual:Bool,confirmedBuild:Int?=nil){
        guard !capture,!updateBusy,!updateListBusy,!showUpdateConsent,manual || (!manualUpdatePriority && (cfg.autoUpdate ?? true)) else{return}
        if manual && confirmedBuild==nil && (!updateCatalogLoaded || !canInstallUpdate) {refreshUpdateBuilds();return}
        guard manual || idleForUpdate else{return}
        guard let helper=Bundle.main.resourceURL?.appendingPathComponent("UPDATE_MAC.sh"),FileManager.default.fileExists(atPath:helper.path) else{finishManualUpdatePriority();updateMessage=t("Thiếu bộ cập nhật.","Updater missing.","缺少更新器。");return}
        if manual{beginManualUpdatePriority()}
        updateBusy=true;receiveUpdatePhase("checking")
        let bundle=Bundle.main.bundleURL.path
        let task=Process();let pipe=Pipe();task.executableURL=URL(fileURLWithPath:"/bin/bash")
        let chosen=confirmedBuild ?? (manual ? selectedUpdate?.build : nil)
        task.arguments=[helper.path,confirmedBuild==nil ? "--prepare" : "--prepare-confirmed",bundle,chosen.map{String($0)} ?? "latest"];task.standardOutput=pipe;task.standardError=pipe
        DispatchQueue.global(qos:.utility).async{[weak self] in
            var output="";var code:Int32=1
            do{
                try task.run()
                var all=Data(),line=Data(),lastPercent = -1
                func emit(_ bytes:Data){
                    let text=String(decoding:bytes,as:UTF8.self).trimmingCharacters(in:.whitespacesAndNewlines)
                    if text.hasPrefix("KSO_PROGRESS="){
                        let phase=String(text.dropFirst("KSO_PROGRESS=".count))
                        lastPercent = -1
                        DispatchQueue.main.async{self?.receiveUpdatePhase(phase)}
                    }else if let token=text.split(whereSeparator:{$0.isWhitespace}).last,token.hasSuffix("%"),
                        let percent=Double(token.dropLast()),percent.isFinite,(0...100).contains(percent){
                        let rounded=Int(percent)
                        if rounded != lastPercent{
                            lastPercent=rounded
                            DispatchQueue.main.async{self?.updateFraction=percent/100}
                        }
                    }
                }
                while true{
                    let chunk=pipe.fileHandleForReading.availableData
                    if chunk.isEmpty{break}
                    all.append(chunk)
                    for byte in chunk{
                        if byte==10 || byte==13{if !line.isEmpty{emit(line);line.removeAll(keepingCapacity:true)}}
                        else{line.append(byte)}
                    }
                }
                if !line.isEmpty{emit(line)}
                task.waitUntilExit();code=task.terminationStatus;output=String(decoding:all,as:UTF8.self)
            }catch{output=error.localizedDescription}
            let result=output;let status=code
            DispatchQueue.main.async{
                guard let self else{return}
                self.updateFraction=nil
                let lines=result.split(whereSeparator:{$0.isNewline}).map(String.init)
                guard status==0,let ready=lines.last(where:{$0.hasPrefix("KSO_READY=")}) else{
                    self.updateBusy=false
                    if lines.contains("KSO_SIGNING_CONSENT_REQUIRED"){
                        if manual,confirmedBuild==nil {
                            let build=chosen ?? lines.compactMap { $0.hasPrefix("KSO_CONSENT_BUILD=") ? Int($0.dropFirst("KSO_CONSENT_BUILD=".count)) : nil }.last
                            if let build {self.consentBuild=build;self.showUpdateConsent=true}
                        }
                        self.updateMessage=self.t("Chữ ký ad-hoc: cần xác nhận cập nhật thủ công; macOS có thể yêu cầu cấp lại quyền.","Ad-hoc signature: manual confirmation required; macOS may ask for permissions again.","临时签名：需手动确认更新，macOS 可能要求重新授权。")
                    }else if lines.contains("KSO_UP_TO_DATE"){
                        self.updateMessage=""
                        if self.tab==2 || !self.updateCatalogLoaded{self.refreshUpdateBuilds()}
                    }else{self.updateMessage=lines.last ?? self.t("Không có bản mới.","No update available.","没有更新。")}
                    if !self.showUpdateConsent{self.finishManualUpdatePriority()}
                    return
                }
                let stage=String(ready.dropFirst("KSO_READY=".count))
                guard manual || (self.idleForUpdate && (self.cfg.autoUpdate ?? true)) else{self.updateBusy=false;try? FileManager.default.removeItem(atPath:stage);self.updateMessage=self.t("Hoãn cập nhật vì đang bận.","Update deferred until idle.","忙碌，已推迟更新。");return}
                self.updateMessage=self.t("Đang cài đặt và khởi động lại…","Installing and relaunching…","正在安装并重新启动…")
                if manual{self.skipDueUpdateTasks(at:Date())}
                let p=Process();p.executableURL=URL(fileURLWithPath:"/bin/bash")
                p.arguments=[stage+"/apply.sh","--apply",bundle,stage,String(ProcessInfo.processInfo.processIdentifier)]
                let log=URL(fileURLWithPath:stage+"/apply.log")
                FileManager.default.createFile(atPath:log.path,contents:nil)
                if let handle=try? FileHandle(forWritingTo:log){p.standardOutput=handle;p.standardError=handle}
                do{self.save();try p.run();self.stop();NSApp.terminate(nil)}catch{self.updateBusy=false;self.finishManualUpdatePriority();self.updateMessage=error.localizedDescription}
            }
        }
    }
    var hideAtLogin: Bool { cfg.hideAtLogin ?? true }
    func setHideAtLogin(_ enabled:Bool){cfg.hideAtLogin=enabled;save()}
    var hideAfterStart: Bool { cfg.hideAfterStart ?? true }
    func setHideAfterStart(_ enabled:Bool){cfg.hideAfterStart=enabled;save()}
    static func startsHidden(arguments:[String],loginEvent:Bool,hasLaunchEvent:Bool,loginEnabled:Bool,hideAtLogin:Bool)->Bool{
        if arguments.contains("--capture") || arguments.contains("--temporary"){return false}
        if arguments.contains("--start-hidden"){return true}
        if arguments.contains("--show-window"){return false}
        return hideAtLogin && (loginEvent || (!hasLaunchEvent && loginEnabled))
    }
    var themeName: String { KSOTheme.name(cfg.theme) }
    var selectedAccent: String { cfg.accentName ?? cfg.accent.map{["Purple","Green","Blue","Pink","Orange"][min(4,max(0,$0))]} ?? "Theme" }
    func selectTheme(_ name:String){
        guard let index=KSOTheme.legacyOrder.firstIndex(of:name) else{return}
        cfg.theme=index;cfg.accent=nil;cfg.accentName="Theme";save()
    }
    func selectAccent(_ name:String){
        guard KSOTheme.accents.contains(name) else{return}
        cfg.accent=nil;cfg.accentName=name;save()
    }
    func applyCustomAccent(_ rgb:[Double]){
        guard KSOTheme.validRGB(rgb) else{return}
        if cfg.customRGB==rgb && selectedAccent=="Custom"{return}
        cfg.customRGB=rgb;cfg.accent=nil;cfg.accentName="Custom";save()
    }
    func setLogin(_ on: Bool) {
        if capture { return }
        do { if on { try SMAppService.mainApp.register() } else { try SMAppService.mainApp.unregister() } } catch { self.error = error.localizedDescription }
        refreshLoginPermission()
    }
}

struct CoffeeButton: ButtonStyle {
    var selected: Bool = false
    var prominent: Bool = false
    var dark: Bool = true
    @Environment(\.macAccent) private var accent
    @Environment(\.macSurface) private var surface
    @Environment(\.isEnabled) private var enabled
    func makeBody(configuration: Configuration) -> some View {
        let normal = (dark ? Color.white : Color.black).opacity(configuration.isPressed ? (dark ? 0.15 : 0.12) : (dark ? 0.075 : 0.065))
        let chosen = accent.opacity(dark ? 0.24 : 0.13)
        let fill = prominent ? accent : selected ? chosen : normal
        return configuration.label
            .font(.system(size:14,weight:.semibold))
            .foregroundStyle(prominent ? KSOTheme.contrastText(accent) : selected ? accent : Color.primary)
            .padding(.horizontal,12).frame(minHeight:40)
            .background(fill,in:RoundedRectangle(cornerRadius:14))
            .opacity(enabled ? (configuration.isPressed ? 0.72 : 1) : 0.45)
            .scaleEffect(configuration.isPressed ? 0.96 : 1)
            .animation(.easeOut(duration:0.13),value:configuration.isPressed)
    }
}
// Keep scrolling native, but remove the permanent legacy scrollbar gutter and
// soften both viewport edges. Internal padding keeps first/last rows fully legible.
// App-local AppKit fallback: SwiftUI can leave a legacy scroller track on macOS.
final class KSONativeScrollChrome: NSView {
    private static let pendingWindows = NSHashTable<NSWindow>.weakObjects()
    static func strip(in view:NSView) {
        if let scroll = view as? NSScrollView {
            if scroll.scrollerStyle != .overlay { scroll.scrollerStyle = .overlay }
            if scroll.hasVerticalScroller { scroll.hasVerticalScroller = false }
            if scroll.hasHorizontalScroller { scroll.hasHorizontalScroller = false }
            if !scroll.autohidesScrollers { scroll.autohidesScrollers = true }
            if scroll.borderType != .noBorder { scroll.borderType = .noBorder }
        }
        for child in view.subviews { strip(in:child) }
    }
    func refresh() {
        guard let window, !Self.pendingWindows.contains(window) else { return }
        Self.pendingWindows.add(window)
        DispatchQueue.main.async { [weak window] in
            guard let window else { return }
            if let root = window.contentView { Self.strip(in:root) }
            Self.pendingWindows.remove(window)
        }
    }
    override func viewDidMoveToWindow() { super.viewDidMoveToWindow(); refresh() }
    override func layout() { super.layout(); refresh() }
    override func hitTest(_ point:NSPoint)->NSView? { nil }
}
struct KSOScrollChromeProbe: NSViewRepresentable {
    func makeNSView(context:Context)->KSONativeScrollChrome { KSONativeScrollChrome(frame:.zero) }
    func updateNSView(_ view:KSONativeScrollChrome, context:Context) { view.refresh() }
}
private extension View {
    func softScrollEdges(_ fade:CGFloat=12)->some View{
        self.scrollIndicators(.hidden)
            .background(KSOScrollChromeProbe().allowsHitTesting(false))
            .clipShape(RoundedRectangle(cornerRadius:12,style:.continuous))
            .mask {
                VStack(spacing:0){
                    LinearGradient(colors:[Color.clear,Color.black],startPoint:.top,endPoint:.bottom).frame(height:fade)
                    Rectangle().fill(Color.black)
                    LinearGradient(colors:[Color.black,Color.clear],startPoint:.top,endPoint:.bottom).frame(height:fade)
                }.allowsHitTesting(false)
            }
    }
}
struct Content: View {
    @ObservedObject var m: Model
    @Environment(\.colorScheme) private var systemScheme
    @State private var editing: UUID?
    @FocusState private var minuteFocus: Bool
    @State private var collapsed=false
    @State private var appearanceExpanded=false
    @State private var search=""
    @State private var marked=Set<UUID>()
    @State private var showDelete=false
    @State private var showClear=false
    @State private var showPicker=false
    @State private var appSearch=""
    @State private var runningOnly=false
    @State private var showPower=false
    @State private var powerInputs=["","","",""]
    @State private var powerBaseline=MacPowerSnapshot()
    @State private var copied=false
    @State private var confirmImport=false
    @State private var importedConfig: Config?
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    var dark: Bool { KSOTheme.scheme(m.themeName).map{$0 == .dark} ?? (systemScheme == .dark) }
    var palette: KSOTheme { KSOTheme.palette(m.themeName,light:!dark) }
    var accent: Color { KSOTheme.accentColor(m.selectedAccent,rgb:m.cfg.customRGB,palette:palette) }
    var ink: Color { dark ? .white : Color.black.opacity(0.86) }
    var muted: Color { ink.opacity(0.65) }
    var field: Color { palette.surface }
    var edge: Color { ink.opacity(0.12) }
    var background: Color { palette.canvas }
    var actionIcons: [String] { ["play.fill","stop.fill","power","moon.fill","arrow.clockwise"] }
    var tabs: [String] { [m.t("Màn hình","Screen","屏幕"),m.t("Lịch tác vụ","Schedules","计划任务"),m.t("Cài đặt","Settings","设置")] }
    static func usesWideLayout(_ size:CGSize)->Bool {size.width>=1180 && size.height>=710}
    static let headerTop:CGFloat=18
    static let headerControlReserve:CGFloat=76
    static let headerHeight:CGFloat=42
    var body: some View {
        GeometryReader { g in
            let wide=Self.usesWideLayout(g.size)
            VStack(alignment:.leading,spacing:10) {
                header.padding(.leading,Self.headerControlReserve).frame(height:Self.headerHeight)
                if wide {
                    HStack(alignment:.top,spacing:16){
                        wideNavigation.frame(width:196)
                        dashboardContent(wide:true,width:max(0,g.size.width-256),height:max(0,g.size.height-(52+Self.headerTop)))
                    }.frame(maxHeight:.infinity,alignment:.top)
                }else{
                    navigation
                    dashboardContent(wide:false,width:max(0,g.size.width-44),height:max(0,g.size.height-(102+Self.headerTop)))
                }
            }.padding(.horizontal,22).padding(.top,Self.headerTop).frame(width:g.size.width,height:g.size.height,alignment:.topLeading)
        }
        .ignoresSafeArea(.container,edges:.top)
        .frame(minWidth:660,minHeight:650)
        .foregroundStyle(ink).background(background).tint(accent)
        .environment(\.colorScheme,dark ? .dark : .light)
        .environment(\.macAccent,accent)
        .environment(\.macSurface,palette.surface)
        .onAppear{m.refreshPower()}
        .onChange(of:m.tab){tab in if tab==0{m.refreshPower()}else if tab==2{m.refreshLoginPermission();m.refreshUpdateBuilds()}}
        .onReceive(NotificationCenter.default.publisher(for:NSApplication.didBecomeActiveNotification)){_ in
            if m.tab==2{m.refreshLoginPermission();if m.automationPermission != .unchecked{m.checkPermissions()}}
        }
        .onReceive(Timer.publish(every:15,on:.main,in:.common).autoconnect()){_ in if m.tab==0{m.refreshPower()}}
        .alert(m.t("Chữ ký ứng dụng đã thay đổi","App signature changed","应用签名已更改"),isPresented:$m.showUpdateConsent){
            Button(m.t("Hủy","Cancel","取消"),role:.cancel){m.cancelUpdateMigration()}
            Button(m.t("Cập nhật và cấp lại quyền nếu cần","Update and regrant permissions if needed","更新并在需要时重新授权")){m.confirmUpdateMigration()}
        } message:{Text(m.t("Bản đang cài dùng chữ ký ad-hoc. Chỉ tiếp tục nếu đồng ý macOS có thể yêu cầu cấp lại quyền. Cấu hình và lịch tác vụ được giữ nguyên.","The installed app uses an ad-hoc signature. Continue only if you accept that macOS may request permissions again. Settings and schedules are retained.","当前应用使用临时签名。继续后 macOS 可能要求重新授权。设置和计划任务保持不变。"))}
        .sheet(isPresented:$showPicker){appPicker}
        .sheet(isPresented:$showPower){powerEditor}
        .confirmationDialog(m.t("Xóa các lịch đã chọn?","Delete selected schedules?","删除所选计划？"),isPresented:$showDelete){Button(m.t("Xóa","Delete","删除"),role:.destructive){m.removeTasks(marked);marked.removeAll()}}
        .confirmationDialog(m.t("Xóa nhật ký?","Clear history?","清空记录？"),isPresented:$showClear){Button(m.t("Xóa","Delete","删除"),role:.destructive){m.cfg.history=[];m.save()}}
        .confirmationDialog(m.t("Thay thế cấu hình hiện tại?","Replace current configuration?","替换当前配置？"),isPresented:$confirmImport){Button(m.t("Khôi phục","Restore","恢复"),role:.destructive){if let importedConfig{m.restore(importedConfig);marked.removeAll();editing=nil}}}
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
                }.padding(.horizontal,2).padding(.vertical,12).frame(maxWidth:.infinity,alignment:.topLeading)
            }.frame(maxWidth:.infinity,maxHeight:.infinity,alignment:.top).softScrollEdges()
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
            .background(field,in:RoundedRectangle(cornerRadius:18))
    }
    var header: some View {
        HStack(spacing:13) {
            Image(nsImage:NSImage(contentsOf:Bundle.main.bundleURL.appendingPathComponent("Contents/Resources/icon.icns")) ?? NSImage(systemSymbolName:"calendar.badge.checkmark",accessibilityDescription:nil) ?? NSImage(size:NSSize(width:51,height:51)))
                .resizable().interpolation(.high).scaledToFit().frame(width:40,height:40).accessibilityHidden(true)
            VStack(alignment:.leading,spacing:4) {
                Text("Keep Screen On").font(.system(size:21,weight:.bold))
                Text("APPS SCHEDULE").font(.system(size:10,weight:.semibold)).tracking(2.2).foregroundStyle(muted)
            }
            Spacer()
            Text((Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String ?? "2.0.22")+"  /  "+(Bundle.main.infoDictionary?["CFBundleVersion"] as? String ?? "44")).font(.system(size:10,weight:.semibold,design:.monospaced)).foregroundStyle(muted)
        }
    }
    var navigation: some View {
        HStack(spacing:5) {
            ForEach(0..<3) { i in
                Button { withAnimation(reduceMotion ? nil : .easeInOut(duration:0.36)){m.tab=i} } label: {
                    Label(tabs[i],systemImage:["display","calendar","gearshape"][i]).frame(maxWidth:.infinity)
                }.buttonStyle(CoffeeButton(selected:m.tab==i,prominent:m.tab==i,dark:dark))
            }
        }.padding(4).background(field,in:RoundedRectangle(cornerRadius:15))
    }
    func card<V:View>(@ViewBuilder _ content:()->V) -> some View {
        VStack(alignment:.leading,spacing:12,content:content)
            .padding(17).frame(maxWidth:.infinity,alignment:.leading)
            .background(field,in:RoundedRectangle(cornerRadius:22))
            
    }
    func section(_ title:String,_ icon:String,_ detail:String?=nil) -> some View {
        HStack(spacing:10) {
            Image(systemName:icon).font(.system(size:16,weight:.semibold)).foregroundStyle(accent).frame(width:34,height:34)
                .background(accent.opacity(0.18),in:RoundedRectangle(cornerRadius:9))
            VStack(alignment:.leading,spacing:3) {
                Text(title).font(.system(size:17,weight:.bold))
                if let detail {Text(detail).font(.system(size:12)).foregroundStyle(muted)}
            }
        }
    }
    func control<V:View>(@ViewBuilder _ content:()->V) -> some View {
        HStack(spacing:8,content:content).padding(.horizontal,11).frame(minHeight:40)
            .background((dark ? Color.white : Color.black).opacity(dark ? 0.075 : 0.065),in:RoundedRectangle(cornerRadius:11))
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
                        Capsule().fill(accent).frame(width:g.size.width * CGFloat(m.progress))
                    }
                }.frame(height:7).padding(.top,10)
            }.padding(24).frame(maxWidth:.infinity,minHeight:height)
                .background(accent.opacity(dark ? 0.13 : 0.09),in:RoundedRectangle(cornerRadius:26))
                
    }
    var quickPresets:some View{
        HStack(spacing:8) {
                ForEach([15,30,60,120],id:\.self){n in
                    Button {minuteFocus=false;m.startPreset(n)} label:{ Text("\(n) "+m.t("phút","min","分钟")).frame(maxWidth:.infinity) }
                        .buttonStyle(CoffeeButton(selected:!m.unlimited && Int(m.minutes)==n,dark:dark))
                }
                Button {minuteFocus=false;m.startPreset(0)} label:{Text("∞  "+m.t("Vô hạn","Unlimited","无限制")).lineLimit(1).minimumScaleFactor(0.75).frame(maxWidth:.infinity)}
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
                        Button{minuteFocus=false;m.startPreset(n)}label:{Text("\(n) "+m.t("phút","min","分钟")).frame(maxWidth:.infinity).padding(.vertical,4)}
                            .buttonStyle(CoffeeButton(selected:!m.unlimited && Int(m.minutes)==n,dark:dark))
                    }
                }
                Button{minuteFocus=false;m.startPreset(0)}label:{Text("∞  "+m.t("Vô hạn","Unlimited","无限制")).frame(maxWidth:.infinity).padding(.vertical,4)}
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
                        KSODateTimePicker(selection:$m.when,formatted:m.formatDate(m.when),locale:m.uiLocale,surface:field,canvas:background,accent:accent,ink:ink,dark:dark,lang:m.cfg.lang)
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
            }}.padding(.vertical,10) }.frame(minHeight:fill ? max(170,maxListHeight) : 170,maxHeight:max(170,maxListHeight)).softScrollEdges(10)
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
            }}.padding(.vertical,10) }.frame(minHeight:fill ? max(190,maxListHeight) : 190,maxHeight:max(190,maxListHeight)).softScrollEdges(10)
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
                Button {
                    withAnimation(reduceMotion ? nil : .easeInOut(duration:0.18)){appearanceExpanded.toggle()}
                } label: {
                    HStack{
                        section(m.t("Giao diện","Appearance","外观"),"moon",m.themeName)
                        Spacer()
                        Image(systemName:appearanceExpanded ? "chevron.up" : "chevron.down").font(.system(size:13,weight:.semibold)).foregroundStyle(muted)
                    }.contentShape(Rectangle())
                }.buttonStyle(.plain).accessibilityLabel(m.t("Giao diện","Appearance","外观"))
                .accessibilityValue(appearanceExpanded ? m.t("Đang mở","Expanded","已展开") : m.t("Đã thu gọn","Collapsed","已折叠"))
                if appearanceExpanded {
                    KSOThemeGrid(m:m,systemLight:systemScheme == .light)
                    Divider().overlay(edge.opacity(0.3))
                    HStack{
                        Text(m.t("Màu nhấn","Custom accent","自定义强调色"))
                        Spacer()
                        selector([m.t("Theo theme","Theme","主题"),m.t("Tím","Purple","紫色"),m.t("Xanh dương","Blue","蓝色"),m.t("Xanh lá","Green","绿色"),m.t("Hồng","Pink","粉色"),m.t("Cam","Orange","橙色"),m.t("Tự chọn","Custom","自定义")],Binding(get:{KSOTheme.accents.firstIndex(of:m.selectedAccent) ?? 0},set:{m.selectAccent(KSOTheme.accents[$0])})).frame(width:175)
                    }
                    KSOSmoothAccentPicker(m:m,current:accent,title:m.t("Vòng màu tự do","Custom color","自定义颜色"))
                }
            }}
    var backgroundCard:some View{card {
                section(m.t("Chạy nền","Background behavior","后台运行"),"bolt.horizontal.circle",m.t("Quản lý cách tiện ích hoạt động.","Manage background operation.","管理后台行为。"))
                HStack {
                    section(m.t("Khởi động khi đăng nhập","Launch at login","登录时启动"),"power",m.t("Tự mở ứng dụng khi đăng nhập macOS.","Open automatically when you log in.","登录 macOS 时自动启动。"))
                    Spacer()
                    Toggle("",isOn:Binding(get:{m.login},set:{m.setLogin($0)})).toggleStyle(.switch).labelsHidden().tint(accent).accessibilityLabel(m.t("Khởi động khi đăng nhập","Launch at login","登录时启动"))
                }
                HStack{
                    section(m.t("Ẩn cửa sổ khi đăng nhập","Hide window at login","登录时隐藏窗口"),"eye.slash",m.t("Chỉ chạy nền, không tự bật cửa sổ.","Run in the background without opening the window.","仅在后台运行，不自动显示窗口。"))
                    Spacer()
                    Toggle("",isOn:Binding(get:{m.hideAtLogin},set:{m.setHideAtLogin($0)})).toggleStyle(.switch).labelsHidden().tint(accent)
                        .accessibilityLabel(m.t("Ẩn cửa sổ khi đăng nhập","Hide window at login","登录时隐藏窗口")).disabled(!m.login)
                }
                HStack{
                    section(m.t("Ẩn cửa sổ sau khi bắt đầu","Hide window after starting","开始后隐藏窗口"),"eye.slash",m.t("Tự ẩn cửa sổ khi bắt đầu giữ sáng; ứng dụng vẫn chạy nền.","Hide the window when keeping the screen on starts; the app keeps running.","开始保持亮屏后自动隐藏窗口，应用继续在后台运行。"))
                    Spacer()
                    Toggle("",isOn:Binding(get:{m.hideAfterStart},set:{m.setHideAfterStart($0)})).toggleStyle(.switch).labelsHidden().tint(accent)
                        .accessibilityLabel(m.t("Ẩn cửa sổ sau khi bắt đầu","Hide window after starting","开始后隐藏窗口"))
                }
            }}
    var infoCard:some View{card {
                HStack(alignment:.top,spacing:10){Image(systemName:"info.circle").font(.title3);Text(m.t("Cấu hình chỉ lưu trên máy Mac. Lịch tác vụ yêu cầu ứng dụng tiếp tục chạy nền.","Settings stay on your Mac. Schedules require the app to keep running.","设置仅保存在本机，任务需要应用保持后台运行。")).font(.callout)}
                    .foregroundStyle(muted)
            }}
    var advancedCard:some View{card {
                section(m.t("Cài đặt nâng cao","Advanced settings","高级设置"),"gearshape.2")
                HStack{Button(m.t("Xuất cấu hình","Export JSON","导出配置")){m.exportConfig()}.buttonStyle(CoffeeButton(dark:dark));Button(m.t("Nhập cấu hình","Import JSON","导入配置")){if let x=m.readBackup(){importedConfig=x;confirmImport=true}}.buttonStyle(CoffeeButton(dark:dark))}
            }}
    var licenseLink:some View{Link("MIT License",destination:URL(string:"https://github.com/trisanghy/keep-screen-on-apps-schedule/blob/main/LICENSE")!).font(.caption).foregroundStyle(accent).frame(maxWidth:.infinity)}
    var updateCard:some View{card {
        section(m.t("Cập nhật","Updates","更新"),"arrow.triangle.2.circlepath")
        HStack(alignment:.center,spacing:12){
            VStack(alignment:.leading,spacing:5){
                Text(m.t("Đang dùng","Installed","当前版本")).font(.caption).foregroundStyle(muted)
                Text(m.installedVersion).font(.system(size:23,weight:.semibold,design:.monospaced))
                Text("Build \(m.installedBuild)").font(.system(size:11,design:.monospaced)).foregroundStyle(muted)
            }.frame(maxWidth:.infinity,alignment:.leading)
            Image(systemName:"arrow.right").font(.system(size:15,weight:.medium)).foregroundStyle(muted)
            VStack(alignment:.leading,spacing:5){
                Text(m.t("DMG mới nhất","Latest DMG","最新 DMG")).font(.caption).foregroundStyle(muted)
                Text(m.updateCatalogLoaded ? m.latestUpdate?.version ?? "—" : "—").font(.system(size:23,weight:.semibold,design:.monospaced))
                Text(m.updateCatalogLoaded ? m.latestUpdate.map{"Build \($0.build)"} ?? "—" : "—").font(.system(size:11,design:.monospaced)).foregroundStyle(muted)
            }.frame(maxWidth:.infinity,alignment:.leading)
        }.padding(12).background((dark ? Color.white : Color.black).opacity(0.055),in:RoundedRectangle(cornerRadius:12))
        HStack(alignment:.center,spacing:7){
            if m.updateBusy || m.updateListBusy{ProgressView().controlSize(.small)}
            else{Image(systemName:m.updateCatalogLoaded && m.latestUpdate != nil && m.selectableBuilds.isEmpty ? "checkmark.circle.fill" : "info.circle")}
            Text(m.updateStatusText).font(.callout.weight(.medium))
            Spacer(minLength:0)
            if m.canInstallUpdate{
                Button{m.refreshUpdateBuilds()}label:{Image(systemName:"arrow.clockwise").padding(2)}
                    .buttonStyle(CoffeeButton(dark:dark)).help(m.t("Kiểm tra lại","Check again","重新检查"))
            }
        }.foregroundStyle(m.updateCatalogLoaded && m.latestUpdate != nil && m.selectableBuilds.isEmpty ? Color.green : muted)
        if let pending=m.pendingCIText{Text(pending).font(.caption).foregroundStyle(muted).fixedSize(horizontal:false,vertical:true)}
        if m.updateCatalogLoaded {
            ForEach(Array(m.updateBuilds.sorted{$0.build>$1.build}.prefix(5))) { build in
                Button {
                    if build.build>m.installedBuild {m.selectedUpdateBuild=build.build}
                } label:{
                    HStack{
                        Image(systemName: m.selectedUpdate?.build==build.build ? "largecircle.fill.circle":"circle")
                        VStack(alignment:.leading,spacing:2){
                            Text("v"+build.version).font(.callout.weight(.semibold))
                            Text("Build "+String(build.build)).font(.caption).foregroundStyle(muted)
                        }
                        Spacer()
                        if build.build==m.installedBuild {Text(m.t("Đang dùng","Installed","已安装")).font(.caption).foregroundStyle(.green)}
                        else if build.build==m.latestUpdate?.build {Text(m.t("Mới nhất","Latest","最新")).font(.caption)}
                    }.padding(6)
                }.buttonStyle(CoffeeButton(dark:dark)).disabled(build.build<=m.installedBuild || m.updateBusy)
            }
        }
        Button{
            if !m.updateCatalogLoaded || m.canInstallUpdate{m.checkUpdate(manual:true)}else{m.refreshUpdateBuilds()}
        }label:{
            Label(m.updateBusy ? m.t("Đang cập nhật…","Updating…","正在更新…") : m.updateListBusy ? m.t("Đang kiểm tra…","Checking…","正在检查…") : m.canInstallUpdate ? m.t("Cài đặt bản mới","Install update","安装更新") : m.t("Kiểm tra cập nhật","Check for updates","检查更新"),systemImage:m.canInstallUpdate ? "arrow.down.circle" : "arrow.clockwise").frame(maxWidth:.infinity)
        }.buttonStyle(CoffeeButton(prominent:m.canInstallUpdate,dark:dark)).disabled(m.updateBusy || m.updateListBusy)
        if m.updateBusy{
            if let fraction=m.updateFraction{
                HStack{ProgressView(value:fraction);Text("\(Int(fraction*100))%").font(.caption.monospacedDigit())}
            }else{ProgressView().controlSize(.small)}
        }else if !m.updateMessage.isEmpty{
            Text(m.updateMessage).font(.callout).foregroundStyle(.primary).fixedSize(horizontal:false,vertical:true)
        }
        Divider().overlay(edge.opacity(0.3))
        Toggle(m.t("Tự động cập nhật khi rảnh","Automatically update when idle","空闲时自动更新"),isOn:Binding(get:{m.cfg.autoUpdate ?? true},set:{m.cfg.autoUpdate=$0;m.save();if $0 {m.checkUpdate(manual:false)}})).toggleStyle(.switch)
    }}
    var permissionsCard:some View{card {
        section(m.t("Quyền macOS","macOS permissions","macOS 权限"),"lock.shield",m.t("Kiểm tra và cấp quyền cần thiết cho tác vụ.","Check and grant permissions needed for scheduled actions.","检查和授予计划任务所需权限。"))
        HStack{
            VStack(alignment:.leading,spacing:4){
                Text(m.t("Tự động hóa – System Events","Automation – System Events","自动化 – System Events")).font(.system(size:14,weight:.semibold))
                Text(m.t("Tắt máy và khởi động lại theo lịch.","Scheduled shutdown and restart.","计划关机与重启。")).font(.caption).foregroundStyle(muted)
            }
            Spacer(minLength:8)
            Label(m.automationText,systemImage:m.automationPermission == .granted ? "checkmark.circle.fill" : "info.circle")
                .font(.caption.weight(.medium)).foregroundStyle(m.automationPermission == .granted ? Color.green : muted)
        }
        Divider().overlay(edge.opacity(0.3))
        HStack{
            VStack(alignment:.leading,spacing:4){
                Text(m.t("Khởi động khi đăng nhập","Launch at login","登录时启动")).font(.system(size:14,weight:.semibold))
                Text(m.loginPermissionText).font(.caption).foregroundStyle(m.loginPermission == .requiresApproval ? Color.orange : muted)
            }
            Spacer(minLength:8)
            Button(m.t("Mở cài đặt","Open settings","打开设置")){SMAppService.openSystemSettingsLoginItems()}.buttonStyle(CoffeeButton(dark:dark))
        }
        Text(m.t("Thay đổi cấu hình nguồn có thể yêu cầu mật khẩu quản trị riêng. Không cần quyền Trợ năng hoặc ghi màn hình.","Power settings may require separate administrator authorization. Accessibility and screen recording are not required.","修改电源设置可能需要单独的管理员授权；无需辅助功能或屏幕录制权限。")).font(.caption).foregroundStyle(muted)
        HStack(spacing:8){
            Button{m.checkPermissions()}label:{Label(m.permissionBusy ? m.t("Đang kiểm tra…","Checking…","正在检查…") : m.t("Kiểm tra quyền","Check permissions","检查权限"),systemImage:"arrow.clockwise").frame(maxWidth:.infinity)}
                .buttonStyle(CoffeeButton(dark:dark)).disabled(m.permissionBusy)
            Button{m.checkPermissions(request:true)}label:{Label(m.t("Cấp quyền","Grant permission","授予权限"),systemImage:"lock.open").frame(maxWidth:.infinity)}
                .buttonStyle(CoffeeButton(prominent:true,dark:dark)).disabled(m.permissionBusy)
        }
    }}
    var settings:some View{VStack(alignment:.leading,spacing:14){personalCard;backgroundCard;permissionsCard;updateCard;infoCard;advancedCard;licenseLink;TrisanghyEcosystemCredits(vietnamese:m.t("vi","en","zh") == "vi")}}
    func wideSettings(width:CGFloat)->some View{
        let cols=dashboardColumns(width)
        return HStack(alignment:.top,spacing:16){
            VStack(spacing:14){personalCard;infoCard;advancedCard;licenseLink;TrisanghyEcosystemCredits(vietnamese:m.t("vi","en","zh") == "vi")}.frame(width:cols.0,alignment:.top)
            VStack(spacing:14){backgroundCard;permissionsCard;updateCard}.frame(width:cols.1,alignment:.top)
        }
    }
}


struct KSOTheme {
    let canvas: Color
    let surface: Color
    let accent: Color
    static let names = ["System","Light","Dark","AMOLED","Graphite","Ocean","Forest","Lavender","Rose","Amber","UE Violet","Midnight","Tropical","Cyber","Cherry","Mocha","Sand","Ivory","Glacier","Sage"]
    static let lightNames = ["Light","Sand","Ivory","Glacier","Sage"]
    static func color(_ h: UInt32) -> Color {
        Color(red: Double((h >> 16) & 255)/255, green: Double((h >> 8) & 255)/255, blue: Double(h & 255)/255)
    }
    static func palette(_ name: String, light: Bool = false) -> KSOTheme {
        let key = name == "System" ? (light ? "Light" : "Dark") : name
        let v: (UInt32, UInt32, UInt32)
        switch key {
        case "Light": v = (0xF6F7F9, 0xFFFFFF, 0x2563EB)
        case "Dark": v = (0x111317, 0x181B21, 0x3B82F6)
        case "AMOLED": v = (0x000000, 0x101115, 0xB8AEFF)
        case "Graphite": v = (0x1C2024, 0x30363D, 0xBAC7D7)
        case "Ocean": v = (0x102735, 0x163B4C, 0x62DDEB)
        case "Forest": v = (0x142820, 0x213B2B, 0x8BD9A6)
        case "Lavender": v = (0x26213A, 0x3B3156, 0xD4BCFF)
        case "Rose": v = (0x311E2C, 0x4C2D40, 0xFF9FCD)
        case "Amber": v = (0x2D241B, 0x493829, 0xFFCA79)
        case "UE Violet": v = (0x211638, 0x39235C, 0xC39AFF)
        case "Midnight": v = (0x10192F, 0x1C2C49, 0x83B3FF)
        case "Tropical": v = (0x132F30, 0x22504B, 0x6EE7C1)
        case "Cyber": v = (0x19192A, 0x30234A, 0xFA91E8)
        case "Cherry": v = (0x351923, 0x502631, 0xFF9399)
        case "Mocha": v = (0x2F2521, 0x4A3930, 0xE9B99D)
        case "Sand": v = (0xF4EADF, 0xFFF9EF, 0x93603B)
        case "Ivory": v = (0xF6F3E9, 0xFFFCF5, 0x7D6943)
        case "Glacier": v = (0xE9F3F8, 0xFAFDFF, 0x216C91)
        case "Sage": v = (0xE6EFE6, 0xF6FCF4, 0x42764F)
        default: v = (0x111317, 0x181B21, 0x3B82F6)
        }
        return KSOTheme(canvas: color(v.0), surface: color(v.1), accent: color(v.2))
    }
    static func scheme(_ name: String) -> ColorScheme? {
        name == "System" ? nil : (lightNames.contains(name) ? .light : .dark)
    }
}

extension KSOTheme {
    // Keep existing numeric IDs stable for saved settings and JSON backups.
    static let legacyOrder = ["Graphite","Light","System","Ocean","Amber","Midnight","Forest","Sand","Dark","AMOLED","Lavender","Rose","UE Violet","Tropical","Cyber","Cherry","Mocha","Ivory","Glacier","Sage"]
    static let accents = ["Theme","Purple","Blue","Green","Pink","Orange","Custom"]
    static func name(_ index:Int)->String{legacyOrder.indices.contains(index) ? legacyOrder[index] : "Graphite"}
    static func validRGB(_ rgb:[Double])->Bool{rgb.count==3 && rgb.allSatisfy{$0.isFinite && (0...1).contains($0)}}
    static func accentColor(_ name:String,rgb:[Double]?,palette:KSOTheme)->Color{
        if name=="Custom",let rgb,validRGB(rgb){return Color(red:rgb[0],green:rgb[1],blue:rgb[2])}
        switch name{
        case "Purple":return Color(red:0.737,green:0.486,blue:1)
        case "Blue":return .blue
        case "Green":return .green
        case "Pink":return .pink
        case "Orange":return .orange
        default:return palette.accent
        }
    }
    static func contrastText(_ color:Color)->Color{
        guard let c=NSColor(color).usingColorSpace(.sRGB) else{return .white}
        func linear(_ v:CGFloat)->Double{let n=Double(v);return n<=0.04045 ? n/12.92 : pow((n+0.055)/1.055,2.4)}
        let l=0.2126*linear(c.redComponent)+0.7152*linear(c.greenComponent)+0.0722*linear(c.blueComponent)
        return l>0.179 ? .black : .white
    }
}
struct KSOThemeGrid:View{
    @ObservedObject var m:Model
    let systemLight:Bool
    var body:some View{
        LazyVGrid(columns:[GridItem(.adaptive(minimum:104),spacing:8)],spacing:8){
            ForEach(KSOTheme.names,id:\.self){name in
                let p=KSOTheme.palette(name,light:systemLight)
                Button{m.selectTheme(name)}label:{
                    VStack(alignment:.leading,spacing:6){
                        HStack(spacing:5){
                            Circle().fill(p.canvas).frame(width:18,height:18)
                            Circle().fill(p.surface).overlay(Circle().strokeBorder(p.accent.opacity(0.3))).frame(width:18,height:18)
                            Circle().fill(p.accent).frame(width:18,height:18)
                            Spacer(minLength:0)
                            if m.themeName==name{Image(systemName:"checkmark.circle.fill").foregroundStyle(p.accent)}
                        }
                        Text(name=="System" ? m.t("Hệ thống","System","系统") : name).font(.caption.weight(.medium))
                            .foregroundStyle(KSOTheme.lightNames.contains(name) || (name=="System" && systemLight) ? Color.black : Color.white)
                            .lineLimit(1)
                    }.padding(9).frame(maxWidth:.infinity,alignment:.leading)
                    .background(p.surface,in:RoundedRectangle(cornerRadius:10))
                }.buttonStyle(.plain).accessibilityLabel(name)
            }
        }
    }
}
struct KSOSmoothAccentPicker:View{
    let m:Model
    let current:Color
    let title:String
    @State private var draft:Color
    @State private var pending:[Double]?=nil
    @State private var commitTask:Task<Void,Never>?=nil
    init(m:Model,current:Color,title:String){self.m=m;self.current=current;self.title=title;_draft=State(initialValue:current)}
    private func commit(){
        commitTask?.cancel();commitTask=nil
        guard let rgb=pending else{return}
        pending=nil;m.applyCustomAccent(rgb)
    }
    var body:some View{
        ColorPicker(title,selection:Binding(get:{draft},set:{color in
            guard let c=NSColor(color).usingColorSpace(.sRGB) else{return}
            let rgb=[Double(c.redComponent),Double(c.greenComponent),Double(c.blueComponent)].map{min(1,max(0,$0))}
            guard rgb != pending else{return}
            draft=color;pending=rgb
            commitTask?.cancel()
            commitTask=Task{@MainActor in
                try? await Task.sleep(nanoseconds:150_000_000)
                guard !Task.isCancelled else{return}
                commit()
            }
        }),supportsOpacity:false)
        .onAppear{NSColorPanel.shared.mode = .wheel}
        .onChange(of:current){color in if pending==nil && draft != color{draft=color}}
        .onDisappear{commit()}
    }
}
private struct MacAccentKey:EnvironmentKey{static let defaultValue=KSOTheme.palette("Graphite").accent}
private struct MacSurfaceKey:EnvironmentKey{static let defaultValue=KSOTheme.palette("Graphite").surface}
extension EnvironmentValues{
    var macAccent:Color{get{self[MacAccentKey.self]}set{self[MacAccentKey.self]=newValue}}
    var macSurface:Color{get{self[MacSurfaceKey.self]}set{self[MacSurfaceKey.self]=newValue}}
}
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
        let lines=["Keep Screen On macOS debug","Version: "+(Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String ?? "2.0.22"),"OS: "+ProcessInfo.processInfo.operatingSystemVersionString,"Time: "+ISO8601DateFormatter().string(from:Date()),"Active: \(started != nil) | clock: \(clock) | tab: \(tab)","Power minutes (battery display, AC display, battery sleep, AC sleep): \(power.values)","Schedules: \(cfg.tasks.count)","Error: "+error]+cfg.history+trace
        return lines.joined(separator:"\n").replacingOccurrences(of:NSHomeDirectory(),with:"~")
    }
    func copyDebug(){NSPasteboard.general.clearContents();NSPasteboard.general.setString(debugReport(),forType:.string)}
    func runNow(_ a:TaskItem){guard !manualUpdatePriority else{error=t("Đang ưu tiên cập nhật.","Update has priority.","正在优先更新。");return};guard pending==nil,manualTask==nil else{error=t("Đang có tác vụ chờ","Another action is pending","已有等待任务");return};if a.action==0{run(a)}else{manualTask=a;manualDeadline=Date().addingTimeInterval(60);updateWarning(Date(),revealWindow:true)}}
    func removeTasks(_ ids:Set<UUID>){cfg.tasks.removeAll{ids.contains($0.id)};save();updateWarning(Date(),revealWindow:false)}
    func exportConfig(){let p=NSSavePanel();p.nameFieldStringValue="keep-screen-on-backup.json";guard p.runModal() == .OK,let u=p.url else{return};do{try JSONEncoder().encode(cfg).write(to:u,options:.atomic)}catch{self.error=error.localizedDescription}}
    static func validateBackup(_ x:Config)->Bool{(0...2).contains(x.lang) && KSOTheme.legacyOrder.indices.contains(x.theme) && (x.customRGB.map{KSOTheme.validRGB($0)} ?? true) && x.tasks.count<=200 && Set(x.tasks.map{$0.id}).count==x.tasks.count && x.tasks.allSatisfy{(0...4).contains($0.action) && (0...2).contains($0.repeatMode) && ($0.action>=2 || ($0.path.hasPrefix("/") && $0.path.hasSuffix(".app")))}}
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
        }.scrollIndicators(.hidden).background(KSOScrollChromeProbe().allowsHitTesting(false)).clipShape(RoundedRectangle(cornerRadius:12,style:.continuous))
        HStack{Button(m.t("Duyệt thủ công","Browse manually","手动浏览")){m.selectApp();showPicker=false};Spacer();Button(m.t("Hủy","Cancel","取消")){showPicker=false}}
    }.padding(22).frame(width:660,height:520)}
}

final class Delegate:NSObject,NSApplicationDelegate,NSWindowDelegate {
    let model=Model()
    var window:NSWindow!
    var status:NSStatusItem!
    var hosting:NSHostingView<Content>!
    var themeObservation: AnyCancellable?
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
        let event=NSAppleEventManager.shared().currentAppleEvent
        let loginEvent=event?.eventID == kAEOpenApplication && event?.paramDescriptor(forKeyword:keyAEPropData)?.enumCodeValue == keyAELaunchedAsLogInItem
        let hidden=Model.startsHidden(arguments:ProcessInfo.processInfo.arguments,loginEvent:loginEvent,hasLaunchEvent:event != nil,loginEnabled:model.login,hideAtLogin:model.hideAtLogin)
        hosting=NSHostingView(rootView:Content(m:model))
        window=NSWindow(contentRect:NSRect(x:0,y:0,width:790,height:755),styleMask:[.titled,.closable,.miniaturizable,.resizable],backing:.buffered,defer:false)
        window.title="Keep Screen On – Apps Schedule";window.titlebarAppearsTransparent=true;window.titleVisibility = .hidden;window.styleMask.insert(.fullSizeContentView);window.isMovableByWindowBackground=true;window.collectionBehavior.insert(.fullScreenPrimary);window.contentView=hosting;window.delegate=self;window.minSize=NSSize(width:680,height:680);window.center()
        themeObservation=model.$cfg.map{$0.theme}.removeDuplicates().sink { [weak self] theme in
            self?.window.appearance = KSOTheme.scheme(KSOTheme.name(theme)).flatMap{NSAppearance(named:$0 == .light ? .aqua : .darkAqua)}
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
        model.hideWindowAfterStart={[weak self] in
            guard let self else{return}
            // Hide only the main window; retain the assertion, scheduler and menu bar.
            self.window.orderOut(nil)
            self.refreshStatus()
        }
        if !hidden {show()}
        model.beginUpdates()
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


private struct TrisanghyEcosystemCredits: View {
    let vietnamese: Bool
    @State private var expanded = false
    @State private var selectedApp = -1
    @State private var copied = ""
    private let apps: [(name:String, repo:String, icon:String, vi:String, en:String, mac:String?, win:String?, macArch:String, winArch:String?)] = [
        (#"Open Media Player"#, #"open-media-player"#, #"music.note"#, #"Trình phát nhạc và quản lý thư viện"#, #"Media player and library"#, #"/bin/bash -c 'set -e; p=$(mktemp); trap "rm -f \"$p\"" EXIT; curl -fsSL https://raw.githubusercontent.com/trisanghy/open-media-player/main/open-media-player/install-mac-stable.sh -o "$p"; /bin/bash "$p"'"#, #"powershell.exe -NoProfile -Command "& ([scriptblock]::Create((Invoke-WebRequest -UseBasicParsing 'https://raw.githubusercontent.com/trisanghy/open-media-player/main/open-media-player/install-windows-stable.ps1').Content))""#, #"Apple Silicon"#, #"x64"#),
        (#"Open IPTV Pro"#, #"open-iptv-pro"#, #"tv"#, #"Xem truyền hình trực tuyến"#, #"Online television"#, #"/bin/bash -c 'set -e; p=$(mktemp); trap "rm -f \"$p\"" EXIT; curl -fsSL https://raw.githubusercontent.com/trisanghy/open-iptv-pro/main/scripts/install-mac-stable.sh -o "$p"; /bin/bash "$p" electron'"#, #"powershell.exe -NoProfile -Command "& ([scriptblock]::Create((Invoke-WebRequest -UseBasicParsing 'https://raw.githubusercontent.com/trisanghy/open-iptv-pro/main/scripts/install-windows-stable.ps1').Content)) -Edition electron""#, #"Apple Silicon / Intel"#, #"x64"#),
        (#"Keep Screen On"#, #"keep-screen-on-apps-schedule"#, #"display"#, #"Quản lý màn hình và lịch trình"#, #"Screen and schedule management"#, #"/bin/bash -c 'set -e; p=$(mktemp); trap "rm -f \"$p\"" EXIT; curl -fsSL https://raw.githubusercontent.com/trisanghy/keep-screen-on-apps-schedule/main/scripts/INSTALL_MAC_STABLE.sh -o "$p"; /bin/bash "$p"'"#, #"powershell.exe -NoProfile -Command "& ([scriptblock]::Create((Invoke-WebRequest -UseBasicParsing 'https://raw.githubusercontent.com/trisanghy/keep-screen-on-apps-schedule/main/scripts/INSTALL_WINDOWS_STABLE.ps1').Content))""#, #"Apple Silicon / Intel"#, #"x64 / ARM64"#),
        (#"UE BOOM Control"#, #"ue-boom-control"#, #"speaker.wave.2"#, #"Quản lý và điều khiển loa"#, #"Speaker control"#, #"/bin/bash -c 'set -e; p=$(mktemp); trap "rm -f \"$p\"" EXIT; curl -fsSL https://raw.githubusercontent.com/trisanghy/ue-boom-control/main/ue-boom-control/scripts/install-mac-stable.sh -o "$p"; /bin/bash "$p"'"#, nil, #"Apple Silicon"#, nil),
        (#"Open Clipboard Pro"#, #"open-clipboard-pro"#, #"clipboard"#, #"Lịch sử và đồng bộ clipboard"#, #"Clipboard history and sync"#, #"/bin/bash -c 'set -e; p=$(mktemp); trap "rm -f \"$p\"" EXIT; curl -fsSL https://raw.githubusercontent.com/trisanghy/open-clipboard-pro/main/install/macos.sh -o "$p"; /bin/bash "$p" --stable'"#, #"powershell.exe -NoProfile -Command "& ([scriptblock]::Create((Invoke-WebRequest -UseBasicParsing 'https://raw.githubusercontent.com/trisanghy/open-clipboard-pro/main/install/windows.ps1').Content))""#, #"Apple Silicon / Intel"#, #"x64 / x86"#)
    ]
    private func t(_ vi:String,_ en:String)->String { vietnamese ? vi : en }
    private func homepage(_ repo:String) -> URL {
        let paths = ["open-media-player":"/#du-an", "open-iptv-pro":"/projects/open-iptv-pro/", "keep-screen-on-apps-schedule":"/projects/open-awake/", "ue-boom-control":"/ue/", "open-clipboard-pro":"/projects/open-clipboard-pro/"]
        return URL(string:"https://trisanghy.github.io" + (paths[repo] ?? "/"))!
    }
    var body: some View {
        VStack(alignment:.leading,spacing:8) {
            Button {
                expanded.toggle()
                if !expanded { selectedApp = -1 }
            } label: {
                HStack(spacing:8) {
                    Image(systemName:"info.circle")
                    Text(t("Credits & Khám phá ứng dụng","Credits & Discover apps")).fontWeight(.medium)
                    Spacer(minLength:4)
                    Image(systemName:expanded ? "chevron.down" : "chevron.right").font(.caption)
                }.padding(.horizontal,12).padding(.vertical,11).frame(maxWidth:.infinity,alignment:.leading)
                    .background(Color.primary.opacity(0.065), in: RoundedRectangle(cornerRadius:10))
                    .overlay(RoundedRectangle(cornerRadius:10).strokeBorder(Color.primary.opacity(0.09),lineWidth:1))
                    .contentShape(Rectangle())
            }.buttonStyle(.plain).frame(maxWidth:.infinity)
            if expanded {
                Text("Developed by Trisanghy").font(.caption).foregroundStyle(.secondary)
                HStack {
                    Link("GitHub",destination:URL(string:"https://github.com/trisanghy")!) ; Link("Pull Requests",destination:URL(string:"https://github.com/" + "trisanghy/keep-screen-on-apps-schedule/pulls")!)
                    Link(t("Trang chủ","Homepage"),destination:URL(string:"https://trisanghy.github.io/")!)
                }.font(.caption)
                ForEach(apps.indices,id:\.self) { i in
                    let app=apps[i]

                    Button {
                        selectedApp = selectedApp == i ? -1 : i
                    } label: {
                        HStack(spacing:9) {
                            Image(systemName:app.icon).frame(width:24)
                            Text(app.name).fontWeight(.semibold)
                            Spacer(minLength:4)
                            Image(systemName:selectedApp == i ? "chevron.down" : "chevron.right").font(.caption)
                        }.padding(.horizontal,12).padding(.vertical,11).frame(maxWidth:.infinity,alignment:.leading)
                    .background(Color.primary.opacity(0.065), in: RoundedRectangle(cornerRadius:10))
                    .overlay(RoundedRectangle(cornerRadius:10).strokeBorder(Color.primary.opacity(0.09),lineWidth:1))
                    .contentShape(Rectangle())
                    }.buttonStyle(.plain).frame(maxWidth:.infinity)
                    if selectedApp == i {
                        VStack(alignment:.leading,spacing:8) {
                            Text(t(app.vi,app.en)).font(.caption).foregroundStyle(.secondary)
                            Link("github.com/trisanghy/"+app.repo,destination:URL(string:"https://github.com/trisanghy/"+app.repo)!).font(.caption)
                            Link(t("Trang chủ","Homepage"),destination:homepage(app.repo)).font(.caption)
                            Link("GitHub Releases",destination:URL(string:"https://github.com/trisanghy/"+app.repo+"/releases")!).font(.caption)
                            commandRow("macOS · Stable",app.macArch,app.mac)
                            commandRow("Windows · Stable",app.winArch,app.win)
                        }.padding(.leading, 8).padding(.bottom,6)
                    }
                }
            }
        }.frame(maxWidth:.infinity,alignment:.leading)
    }
    private func commandRow(_ platform:String,_ arch:String?,_ command:String?) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            HStack {
                Text(platform + (arch.map { " · " + $0 } ?? "")).font(.caption.weight(.medium))
                Spacer(minLength: 2)
                if let command = command {
                    Button(copied == command ? t("Đã sao chép","Copied") : t("Sao chép lệnh","Copy command")) {
                        let board = NSPasteboard.general
                        board.clearContents()
                        if board.setString(command, forType: .string) { copied = command }
                    }.controlSize(.small)
                }
            }
            if command != nil {
                Text(platform.hasPrefix("macOS")
                    ? t("1. Mở Terminal (⌘ + Space, tìm Terminal). 2. Sao chép lệnh ở trên, dán bằng ⌘ + V và nhấn Return. 3. Chờ cài đặt hoàn tất, làm theo thông báo nếu có.","1. Open Terminal (⌘ + Space, search Terminal). 2. Copy the command above, paste with ⌘ + V and press Return. 3. Wait for installation and follow any prompts.")
                    : t("1. Mở Start, tìm Windows PowerShell rồi mở. 2. Sao chép lệnh ở trên, dán bằng Ctrl + V và nhấn Enter. 3. Chờ cài đặt hoàn tất, làm theo thông báo nếu có.","1. Open Start, search for Windows PowerShell and open it. 2. Copy the command above, paste with Ctrl + V and press Enter. 3. Wait for installation and follow any prompts."))
                    .font(.caption).foregroundStyle(.secondary).fixedSize(horizontal:false,vertical:true)
            } else {
                Text(t("Chưa phát hành trên nền tảng này","Not released on this platform")).font(.caption).foregroundStyle(.secondary)
            }
        }
    }
}
private struct KSODateTimePicker: View {
    @Binding var selection: Date
    let formatted: String
    let locale: Locale
    let surface: Color
    let canvas: Color
    let accent: Color
    let ink: Color
    let dark: Bool
    let lang: Int
    @State private var open = false
    @State private var monthAnchor = Date()
    private var muted: Color { ink.opacity(0.6) }
    private var edge: Color { ink.opacity(0.12) }
    private var fill: Color { (dark ? Color.white : Color.black).opacity(dark ? 0.075 : 0.065) }
    private var cal: Calendar {
        var c = Calendar(identifier: .gregorian)
        c.locale = locale
        c.firstWeekday = 2
        return c
    }
    private var weekdays: [String] {
        if lang == 0 { return ["T2","T3","T4","T5","T6","T7","CN"] }
        if lang == 2 { return ["一","二","三","四","五","六","日"] }
        return ["Mo","Tu","We","Th","Fr","Sa","Su"]
    }
    private func t(_ vi: String, _ en: String, _ zh: String) -> String { [vi, en, zh][min(2, max(0, lang))] }
    private var monthTitle: String {
        let f = DateFormatter()
        f.locale = locale
        f.dateFormat = lang == 0 ? "'Tháng' M, yyyy" : (lang == 2 ? "yyyy年M月" : "MMMM yyyy")
        return f.string(from: monthAnchor)
    }
    private var monthDays: [Date] {
        guard let monthStart = cal.date(from: cal.dateComponents([.year, .month], from: monthAnchor)),
              let range = cal.range(of: .day, in: .month, for: monthStart) else { return [] }
        let weekday = cal.component(.weekday, from: monthStart)
        let leading = (weekday + 5) % 7
        guard let gridStart = cal.date(byAdding: .day, value: -leading, to: monthStart) else { return [] }
        let total = leading + range.count
        let cells = total <= 35 ? 35 : 42
        return (0..<cells).compactMap { cal.date(byAdding: .day, value: $0, to: gridStart) }
    }
    private func pickDay(_ day: Date) {
        var dc = cal.dateComponents([.year, .month, .day], from: day)
        let tc = cal.dateComponents([.hour, .minute], from: selection)
        dc.hour = tc.hour; dc.minute = tc.minute; dc.second = 0
        if let next = cal.date(from: dc) { selection = next; monthAnchor = next }
    }
    private func shiftHour(_ delta: Int) {
        var c = cal.dateComponents([.year, .month, .day, .hour, .minute], from: selection)
        c.hour = ((c.hour ?? 0) + delta + 24) % 24
        if let next = cal.date(from: c) { selection = next }
    }
    private func shiftMinute(_ delta: Int) {
        var c = cal.dateComponents([.year, .month, .day, .hour, .minute], from: selection)
        c.minute = ((c.minute ?? 0) + delta + 60) % 60
        if let next = cal.date(from: c) { selection = next }
    }
    private func setTime(hour: Int, minute: Int) {
        var c = cal.dateComponents([.year, .month, .day], from: selection)
        c.hour = hour; c.minute = minute; c.second = 0
        if let next = cal.date(from: c) { selection = next }
    }
    private var hourText: String { String(format: "%02d", cal.component(.hour, from: selection)) }
    private var minuteText: String { String(format: "%02d", cal.component(.minute, from: selection)) }
    var body: some View {
        Button {
            monthAnchor = selection
            open.toggle()
        } label: {
            HStack(spacing: 8) {
                Image(systemName: "calendar").font(.system(size: 13, weight: .semibold)).foregroundStyle(accent)
                Text(formatted).font(.system(size: 13, weight: .medium)).monospacedDigit().lineLimit(1)
                Spacer(minLength: 8)
                Image(systemName: "chevron.down").font(.system(size: 10, weight: .semibold)).foregroundStyle(muted)
            }
            .padding(.horizontal, 11).frame(minHeight: 40)
            .background(fill, in: RoundedRectangle(cornerRadius: 11))
            .overlay(RoundedRectangle(cornerRadius: 11).strokeBorder(open ? accent.opacity(0.75) : edge.opacity(0.6), lineWidth: 1))
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .popover(isPresented: $open, arrowEdge: .bottom) {
            VStack(alignment: .leading, spacing: 12) {
                HStack(spacing: 6) {
                    Text(monthTitle).font(.system(size: 14, weight: .bold))
                    Spacer()
                    Button { if let d = cal.date(byAdding: .month, value: -1, to: monthAnchor) { monthAnchor = d } } label: {
                        Image(systemName: "chevron.left").frame(width: 24, height: 24).background(fill, in: RoundedRectangle(cornerRadius: 7))
                    }.buttonStyle(.plain)
                    Button {
                        let now = Date()
                        monthAnchor = now
                        pickDay(now)
                    } label: {
                        Text(t("Hôm nay","Today","今天")).font(.caption.weight(.medium)).padding(.horizontal, 8).frame(height: 24).background(fill, in: RoundedRectangle(cornerRadius: 7))
                    }.buttonStyle(.plain)
                    Button { if let d = cal.date(byAdding: .month, value: 1, to: monthAnchor) { monthAnchor = d } } label: {
                        Image(systemName: "chevron.right").frame(width: 24, height: 24).background(fill, in: RoundedRectangle(cornerRadius: 7))
                    }.buttonStyle(.plain)
                }
                LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 2), count: 7), spacing: 4) {
                    ForEach(weekdays, id: \.self) { w in
                        Text(w).font(.system(size: 11, weight: .semibold)).foregroundStyle(muted).frame(maxWidth: .infinity)
                    }
                    ForEach(monthDays, id: \.self) { day in
                        let inMonth = cal.isDate(day, equalTo: monthAnchor, toGranularity: .month)
                        let selected = cal.isDate(day, inSameDayAs: selection)
                        let today = cal.isDateInToday(day)
                        Button { pickDay(day) } label: {
                            Text("\(cal.component(.day, from: day))")
                                .font(.system(size: 12, weight: selected || today ? .bold : .regular))
                                .monospacedDigit()
                                .foregroundStyle(selected ? KSOTheme.contrastText(accent) : (inMonth ? ink : muted.opacity(0.45)))
                                .frame(width: 30, height: 30)
                                .background(selected ? accent : Color.clear, in: Circle())
                                .overlay(Circle().strokeBorder(today && !selected ? accent.opacity(0.7) : Color.clear, lineWidth: 1))
                        }.buttonStyle(.plain)
                    }
                }
                Divider().overlay(edge)
                HStack(spacing: 6) {
                    quickChip(t("+30p","+30m","+30分")) { selection = Date().addingTimeInterval(1800); monthAnchor = selection }
                    quickChip(t("+1g","+1h","+1小时")) { selection = Date().addingTimeInterval(3600); monthAnchor = selection }
                    quickChip(t("Ngày mai","Tomorrow","明天")) {
                        if let d = cal.date(byAdding: .day, value: 1, to: Date()) { pickDay(d) }
                    }
                    quickChip("22:00") { setTime(hour: 22, minute: 0) }
                }
                HStack(spacing: 8) {
                    Image(systemName: "clock").foregroundStyle(muted)
                    Text(t("Giờ","Time","时间")).font(.system(size: 12, weight: .medium)).foregroundStyle(muted)
                    Spacer()
                    stepperBox(hourText, minus: { shiftHour(-1) }, plus: { shiftHour(1) })
                    Text(":").font(.system(size: 14, weight: .bold)).monospacedDigit().foregroundStyle(muted)
                    stepperBox(minuteText, minus: { shiftMinute(-1) }, plus: { shiftMinute(1) })
                }
                HStack {
                    Text(formatted).font(.caption).monospacedDigit().foregroundStyle(muted).lineLimit(1)
                    Spacer()
                    Button { open = false } label: {
                        Text(t("Xong","Done","完成")).font(.caption.weight(.semibold))
                            .foregroundStyle(KSOTheme.contrastText(accent))
                            .padding(.horizontal, 14).frame(height: 28)
                            .background(accent, in: RoundedRectangle(cornerRadius: 8))
                    }.buttonStyle(.plain)
                }
            }
            .padding(14)
            .frame(width: 288)
            .foregroundStyle(ink)
            .background(surface)
        }
    }
    private func quickChip(_ title: String, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Text(title).font(.system(size: 11, weight: .medium))
                .padding(.horizontal, 8).frame(height: 24)
                .background(fill, in: RoundedRectangle(cornerRadius: 7))
                .overlay(RoundedRectangle(cornerRadius: 7).strokeBorder(edge.opacity(0.6), lineWidth: 1))
        }.buttonStyle(.plain)
    }
    private func stepperBox(_ value: String, minus: @escaping () -> Void, plus: @escaping () -> Void) -> some View {
        HStack(spacing: 0) {
            Button(action: minus) { Text("−").frame(width: 24, height: 28) }.buttonStyle(.plain)
            Text(value).font(.system(size: 13, weight: .semibold)).monospacedDigit().frame(width: 28, height: 28)
            Button(action: plus) { Text("+").frame(width: 24, height: 28) }.buttonStyle(.plain)
        }
        .background(fill, in: RoundedRectangle(cornerRadius: 8))
        .overlay(RoundedRectangle(cornerRadius: 8).strokeBorder(edge, lineWidth: 1))
    }
}
