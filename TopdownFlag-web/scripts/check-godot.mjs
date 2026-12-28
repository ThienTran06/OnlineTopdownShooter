// Run on an imported project. Godot sometimes exits 0 even on a SCRIPT ERROR.
import {spawn} from 'node:child_process';
import {mkdtempSync,readdirSync} from 'node:fs';
import {tmpdir} from 'node:os';
import {join} from 'node:path';
import {fileURLToPath} from 'node:url';
import {setTimeout as delay} from 'node:timers/promises';
const cwd=fileURLToPath(new URL('../../',import.meta.url));
const dir=mkdtempSync(join(tmpdir(),'outpost-check-'));
const scripts=readdirSync(join(cwd,'tests')).filter(s=>s.endsWith('.gd') && !['probe_clients.gd','web_stress.gd','combat_profile.gd'].includes(s));
let failed=0;
function run(name,port=0,id=0){
  const profile=join(dir,name+id);
  const opts=port?['--','--port='+port,...(id===0?['--server']:[])]:['--fixed-fps','60'];
  const args=['--headless','--path',cwd,'--log-file',profile+'.log','--script','res://tests/'+name,...opts];
  const proc=spawn(process.env.GODOT_BIN||'godot',args,{cwd,windowsHide:true,stdio:['ignore','pipe','pipe'],
    env:{...process.env,APPDATA:profile,XDG_DATA_HOME:profile}});
  let log='';
  const timer=setTimeout(()=>proc.kill(),90000);
  proc.stdout.on('data',d=>log+=d);
  proc.stderr.on('data',d=>log+=d);
  return new Promise(resolve=>proc.on('close',code=>{
    clearTimeout(timer);
    const ok=code===0 && !/ERROR:|^FAIL\b|PASS=false/m.test(log) && (!port || /PASS=true/.test(log));
    if(!ok){failed++;console.error(log.slice(0,1200));}
    console.log(ok?'OK':'FAILED',name,id,code);
    resolve();
  }));
}
let port=19840;
for(const script of scripts) {
  if(process.argv[2] && !script.includes(process.argv[2]))continue;
  if(!script.startsWith('local_')) await run(script);
  else {
    const server=run(script,++port);
    await delay(2200);
    await Promise.all([server,run(script,port,1),run(script,port,2)]);
  }
}
console.log('Failed processes', failed);
process.exitCode=Number(failed>0);
