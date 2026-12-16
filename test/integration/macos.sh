#!/bin/bash
set -euo pipefail
mkdir -p integration-work integration-results
work="$PWD/integration-work"
report="$PWD/integration-results"
fixture="$work/ScheduleFixture.app"
mkdir -p "$fixture/Contents/MacOS"
cat > "$fixture/Contents/Info.plist" <<'PLIST'
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0"><dict><key>CFBundleExecutable</key><string>ScheduleFixture</string><key>CFBundleIdentifier</key><string>io.github.trisanghy.kso.fixture</string><key>CFBundleName</key><string>ScheduleFixture</string><key>CFBundlePackageType</key><string>APPL</string><key>CFBundleVersion</key><string>1</string></dict></plist>
PLIST
swiftc test/integration/mac-fixture.swift -o "$fixture/Contents/MacOS/ScheduleFixture"
codesign --force --sign - "$fixture"
ditto -x -k download/Keep-Screen-On-2.0.13-mac-universal.zip "$work"
app="$work/Keep Screen On - Apps Schedule.app"
codesign --verify --deep --strict "$app"
python3 - "$work" "$report" <<'PY'
import datetime,json,os,pathlib,subprocess,sys,time,uuid
work,report=map(pathlib.Path,sys.argv[1:])
cfg=pathlib.Path.home()/'Library/Application Support/KeepScreenOnNative/settings.json'
if cfg.exists(): raise SystemExit('Refusing to overwrite existing config; use a fresh runner')
cfg.parent.mkdir(parents=True,exist_ok=True)
fixture=work/'ScheduleFixture.app'
app=work/'Keep Screen On - Apps Schedule.app/Contents/MacOS/KeepScreenOn'
opened=work/'fixture-opened.txt';closed=work/'fixture-closed.txt'
epoch=978307200
open_at=time.time()+12
close_at=open_at+18
tasks=[dict(id=str(uuid.uuid4()),action=a,path=str(fixture),at=when-epoch,repeatMode=0) for a,when in [(0,open_at),(1,close_at)]]
cfg.write_text(json.dumps(dict(lang=1,vietnameseDefaultV1=True,theme=0,tasks=tasks,history=[])))
def wait_marker(p,deadline):
    while not p.exists():
        if time.time()>deadline: raise RuntimeError(f'Missing marker: {p}')
        time.sleep(.25)
    return datetime.datetime.fromisoformat(p.read_text().replace('Z','+00:00')).timestamp()
def iso(t): return datetime.datetime.fromtimestamp(t,datetime.timezone.utc).isoformat()
p=None
try:
    p=subprocess.Popen([str(app)],stdout=subprocess.DEVNULL,stderr=subprocess.PIPE)
    o=wait_marker(opened,open_at+15)
    assert open_at-2<=o<=open_at+15,(o,open_at)
    print('PASS open',iso(o),flush=True)
    while time.time()<close_at-2: time.sleep(.25)
    assert not closed.exists(),'Closed before cancellation window'
    assert subprocess.run(['/usr/bin/pgrep','-x','ScheduleFixture'],capture_output=True).returncode==0,'Fixture exited during countdown'
    print('PASS remains running during cancellation window',flush=True)
    z=wait_marker(closed,close_at+10)
    assert close_at-.1<=z<=close_at+10,(z,close_at)
    time.sleep(2)
    assert subprocess.run(['/usr/bin/pgrep','-x','ScheduleFixture'],capture_output=True).returncode!=0,'Fixture still running after graceful close'
    state=json.loads(cfg.read_text())
    assert state['lang']==1 and state['vietnameseDefaultV1'] is True,'Explicit fixture language was not preserved'
    assert not state['tasks'],'One-time tasks remain'
    assert any('Open app' in x and 'Requested' in x for x in state['history']),state
    assert any('Close app' in x and 'Requested' in x for x in state['history']),state
    (report/'macos.json').write_text(json.dumps(dict(platform='macOS',version='v2.0.13',result='PASS',openScheduled=iso(open_at),openActual=iso(o),closeScheduled=iso(close_at),closeActual=iso(z),openDelaySeconds=o-open_at,closeDelaySeconds=z-close_at,gracefulExit=True,history=state['history'],oneTimeTasksRemaining=len(state['tasks'])),indent=2))
    print('PASS graceful close',iso(z),flush=True)
finally:
    if cfg.exists():
        (report/'macos-state.json').write_bytes(cfg.read_bytes())
        cfg.unlink()
    if p:
        p.terminate()
        try: p.wait(timeout=5)
        except subprocess.TimeoutExpired: p.kill()
    subprocess.run(['/usr/bin/pkill','-x','ScheduleFixture'],capture_output=True)
PY
