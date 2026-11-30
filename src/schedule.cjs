const ACTIONS=['open','close','shutdown','sleep','restart'];
const REPEATS=['once','daily','weekly'];
function validate(t,now=Date.now()){
 if(!t||!ACTIONS.includes(t.action)||!REPEATS.includes(t.repeat)||!Number.isFinite(t.at)||t.at<=now) throw Error('Invalid schedule / Lịch không hợp lệ');
 if(['open','close'].includes(t.action)&&typeof t.path!=='string') throw Error('Select an app');
 return {action:t.action,repeat:t.repeat,at:t.at,path:['open','close'].includes(t.action)?t.path:''};
}
function nextAt(t,now){
 if(t.repeat==='once')return null;
 const d=new Date(t.at), step=t.repeat==='weekly'?7:1;
 do{d.setDate(d.getDate()+step)}while(+d<=now);
 return +d;
}
function due(t,now){return t.at<=now ? now-t.at<=60000?'run':'missed':'future'}
module.exports={validate,nextAt,due,ACTIONS};