const {app,BrowserWindow,Tray,Menu,nativeImage,ipcMain,powerSaveBlocker,dialog,Notification,nativeTheme}=require('electron');
const fs=require('node:fs'), path=require('node:path'),{spawn,execFile}=require('node:child_process'),{randomUUID}=require('node:crypto');
const {validate,nextAt,due}=require('./schedule.cjs');
const capture=process.argv.includes('--capture');
let win,tray,block=null,deadline=null,started=null,pending=null,quitting=false,selected=new Set(),cfg={lang:'vi',theme:'dark',login:false,tasks:[],history:[]};
const strings={vi:['Mở ứng dụng','Giữ sáng không giới hạn','Dừng giữ sáng','Hủy tác vụ đang chờ','Thoát','Sắp thực hiện tác vụ','Mở ứng dụng để hủy trong 60 giây.'],en:['Open window','Keep on indefinitely','Stop keeping on','Cancel pending action','Quit','Scheduled action pending','Open the app to cancel within 60 seconds.'],zh:['打开窗口','无限保持亮屏','停止保持亮屏','取消待执行任务','退出','计划任务即将执行','请在60秒内打开应用取消。']};
const tr=i=>(strings[cfg.lang]||strings.en)[i];
const file=()=>path.join(app.getPath('userData'),'settings.json');
function save(){if(capture)return;try{fs.mkdirSync(path.dirname(file()),{recursive:true});const tmp=file()+'.tmp';fs.writeFileSync(tmp,JSON.stringify(cfg,null,2));fs.renameSync(tmp,file())}catch(e){console.error(e)}}
function load(){try{const d=JSON.parse(fs.readFileSync(file(),'utf8'));if(d&&Array.isArray(d.tasks)&&Array.isArray(d.history))cfg={...cfg,...d}}catch{} if(!strings[cfg.lang])cfg.lang='en';if(!['light','dark','system'].includes(cfg.theme))cfg.theme='dark';nativeTheme.themeSource=cfg.theme}
function state(){return {...cfg,active:block!==null,deadline,started,pending:pending?{task:pending.task,until:pending.until}:null,systemDark:nativeTheme.shouldUseDarkColors,platform:process.platform,capture}}
function push(){if(win&&!win.isDestroyed())win.webContents.send('state-changed',state());}
function show(){if(win&&!win.isDestroyed()){win.show();win.focus()}}
function stop(){if(block!==null){if(powerSaveBlocker.isStarted(block))powerSaveBlocker.stop(block);block=null}deadline=null;started=null;menu();push()}
function start(n){if(n!==0&&(!Number.isInteger(n)||n<1||n>10080))throw Error('1–10080 minutes');stop();block=powerSaveBlocker.start('prevent-display-sleep');started=Date.now();deadline=n?started+n*60000:null;menu();push()}
function menu(){if(!tray)return;tray.setToolTip('Keep Screen On – Apps Schedule'+(block!==null?' • ON':''));tray.setContextMenu(Menu.buildFromTemplate([{label:tr(0),click:show},{label:tr(1),click:()=>start(0)},{label:tr(2),enabled:block!==null,click:stop},{type:'separator'},{label:tr(3),enabled:!!pending,click:cancel},{type:'separator'},{label:tr(4),click:()=>{quitting=true;app.quit()}}]))}
function log(t,status,detail=''){cfg.history.unshift({action:t.action,path:t.path,at:Date.now(),status,detail});cfg.history=cfg.history.slice(0,100);save();push()}
function run(cmd,args,env){return new Promise((ok,no)=>execFile(cmd,args,{windowsHide:true,env:env||process.env,timeout:30000},e=>e?no(e):ok()))}
async function execute(t){
 const p=t.path;
 if(capture)return;
 try{
 if(t.action==='open'){
  if(process.platform==='darwin')await run('/usr/bin/open',['-a',p]);
  else if(process.platform==='win32'){await new Promise((ok,no)=>{const child=spawn(p,[],{detached:true,stdio:'ignore',windowsHide:false,cwd:path.dirname(p)});child.once('error',no);child.once('spawn',()=>{child.unref();ok()})})}
  else throw Error('Unsupported platform');
 }else if(t.action==='close'){
  if(process.platform==='win32')await run('powershell.exe',['-NoProfile','-NonInteractive','-Command','$p=$env:KSO_TARGET; $matches=Get-Process | Where-Object { try { $_.Path -eq $p } catch { $false } }; foreach($a in $matches){if($a.MainWindowHandle -ne 0){if(-not $a.CloseMainWindow()){throw "Close request failed"}}}'],{...process.env,KSO_TARGET:p});
  else if(process.platform==='darwin')await run('/usr/bin/osascript',['-e','on run argv','set targetApp to item 1 of argv','tell application targetApp to quit','end run',p]);
  else throw Error('Unsupported platform');
 }else{
  stop();
  if(process.platform==='win32'){
   if(t.action==='sleep')await run('powershell.exe',['-NoProfile','-NonInteractive','-Command','Add-Type -AssemblyName System.Windows.Forms; if(-not [System.Windows.Forms.Application]::SetSuspendState([System.Windows.Forms.PowerState]::Suspend,$false,$false)){throw "Sleep failed"}']);
   else await run('shutdown.exe',[t.action==='restart'?'/r':'/s','/t','0']);
  }else if(process.platform==='darwin'){
   if(t.action==='sleep')await run('/usr/bin/pmset',['sleepnow']);
   else await run('/usr/bin/osascript',['-e','tell application "System Events" to '+(t.action==='restart'?'restart':'shut down')]);
  }else throw Error('Unsupported platform');
 }
 log(t,'requested');
 }catch(e){log(t,'error',String(e.message).slice(0,300)); if(Notification.isSupported())new Notification({title:'Keep Screen On',body:String(e.message).slice(0,160)}).show()}
}
function cancel(){if(pending){const t=pending.task;pending=null;log(t,'cancelled');menu();push()}}
function tick(){const now=Date.now();if(deadline&&now>=deadline)stop();if(capture)return;
 if(pending&&now>=pending.until){const t=pending.task;pending=null;menu();push();void execute(t)}
 if(pending)return;
 const i=cfg.tasks.findIndex(t=>due(t,now)!=='future');if(i<0)return;
 const t=cfg.tasks[i], status=due(t,now), next=nextAt(t,now);
 if(next===null)cfg.tasks.splice(i,1);else cfg.tasks[i]={...t,at:next};save();
 if(status==='missed'){log(t,'missed');return}
 if(t.action==='open'){void execute(t);return}
 pending={task:t,until:now+60000};if(Notification.isSupported())new Notification({title:tr(5),body:tr(6)}).show();show();menu();push();
}
function icon(){const size=32,b=Buffer.alloc(size*size*4);for(let y=0;y<size;y++)for(let x=0;x<size;x++){let i=(y*size+x)*4;const edge=((x>=5&&x<=26&&(y===7||y===21))||(y>=7&&y<=21&&(x===5||x===26))||(x>=12&&x<=19&&y===25)||(x===16&&y>=21&&y<=25));if(edge){b[i]=230;b[i+1]=115;b[i+2]=150;b[i+3]=255;}}const img=nativeImage.createFromBitmap(b,{width:size,height:size}).resize({width:16,height:16});if(process.platform==='darwin')img.setTemplateImage(true);return img}
function register(){
 const handlers={state:()=>state(),start:n=>start(n),stop:()=>stop(),select:async()=>{const d=await dialog.showOpenDialog(win,{properties:['openFile'],filters:process.platform==='win32'?[{name:'Applications',extensions:['exe']}]:[{name:'Applications',extensions:['app']}]});if(d.canceled)return null;const p=d.filePaths[0];selected.add(p);return p},
 add:t=>{const v=validate(t);if(['open','close'].includes(v.action)&&(!selected.has(v.path)||!path.isAbsolute(v.path)||!fs.existsSync(v.path)))throw Error('Select an existing app');if(cfg.tasks.length>=200)throw Error('Maximum 200 tasks');cfg.tasks.push({...v,id:randomUUID()});save();push()},
 remove:id=>{cfg.tasks=cfg.tasks.filter(t=>t.id!==id);save();push()},cancel:()=>cancel(),
 settings:v=>{if(strings[v.lang])cfg.lang=v.lang;if(['dark','light','system'].includes(v.theme))cfg.theme=v.theme;nativeTheme.themeSource=cfg.theme;if(typeof v.login==='boolean'&&!capture){app.setLoginItemSettings({openAtLogin:v.login});cfg.login=app.getLoginItemSettings().openAtLogin}save();menu();push()}
 };for(const [k,fn] of Object.entries(handlers))ipcMain.handle(k,(e,...args)=>{if(e.sender!==win.webContents||e.senderFrame!==win.webContents.mainFrame)throw Error('Unauthorized');return fn(...args)})
}
if(!capture&&!app.requestSingleInstanceLock())app.quit();else{
 app.on('second-instance',show);app.on('activate',show);app.on('before-quit',()=>{quitting=true;stop();pending=null});app.on('window-all-closed',()=>{});
 app.whenReady().then(async()=>{if(!capture)load();else nativeTheme.themeSource='dark';
 win=new BrowserWindow({width:780,height:800,minWidth:600,minHeight:580,title:'Keep Screen On – Apps Schedule',backgroundColor:'#151020',autoHideMenuBar:true,webPreferences:{preload:path.join(__dirname,'preload.cjs'),contextIsolation:true,nodeIntegration:false,sandbox:true}});
 win.webContents.setWindowOpenHandler(()=>({action:'deny'}));win.webContents.on('will-navigate',e=>e.preventDefault());
 win.on('close',e=>{if(!quitting){e.preventDefault();win.hide()}});register();
 tray=new Tray(icon());tray.on('click',show);menu();nativeTheme.on('updated',push);
 await win.loadFile(path.join(__dirname,'index.html'));
 if(capture){await new Promise(r=>setTimeout(r,1000));const dir=process.env.KSO_CAPTURE_DIR||path.resolve('screenshots');fs.mkdirSync(dir,{recursive:true});for(const tab of ['screen','schedule','settings']){await win.webContents.executeJavaScript('window.showTab('+JSON.stringify(tab)+')');await new Promise(r=>setTimeout(r,250));fs.writeFileSync(path.join(dir,process.platform+'-'+tab+'.png'),(await win.webContents.capturePage()).toPNG())}quitting=true;app.quit();return}
 setInterval(tick,1000);
 }).catch(e=>{console.error(e);app.exit(1)});
}