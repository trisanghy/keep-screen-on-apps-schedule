import AppKit
final class Fixture: NSObject, NSApplicationDelegate {
 var window: NSWindow!
 func mark(_ name: String) {
  let u=Bundle.main.bundleURL.deletingLastPathComponent().appendingPathComponent(name)
  let formatter=ISO8601DateFormatter();formatter.formatOptions=[.withInternetDateTime,.withFractionalSeconds]
  do { try formatter.string(from:Date()).write(to:u,atomically:true,encoding:.utf8) } catch { exit(2) }
 }
 func applicationDidFinishLaunching(_ notification: Notification) {
  window=NSWindow(contentRect:NSRect(x:100,y:100,width:380,height:180),styleMask:[.titled,.closable],backing:.buffered,defer:false)
  window.title="Keep Screen On test fixture";window.makeKeyAndOrderFront(nil)
  mark("fixture-opened.txt")
 }
 func applicationWillTerminate(_ notification:Notification){mark("fixture-closed.txt")}
}
let app=NSApplication.shared;let d=Fixture();app.delegate=d;app.setActivationPolicy(.regular);app.run()
