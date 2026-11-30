const {contextBridge,ipcRenderer}=require('electron');
contextBridge.exposeInMainWorld('awake',{
 state:()=>ipcRenderer.invoke('state'),
 start:n=>ipcRenderer.invoke('start',n),stop:()=>ipcRenderer.invoke('stop'),
 select:()=>ipcRenderer.invoke('select'),add:t=>ipcRenderer.invoke('add',t),
 remove:id=>ipcRenderer.invoke('remove',id),cancel:()=>ipcRenderer.invoke('cancel'),
 settings:v=>ipcRenderer.invoke('settings',v),
 onState:fn=>{ipcRenderer.on('state-changed',(_,s)=>fn(s))}
});