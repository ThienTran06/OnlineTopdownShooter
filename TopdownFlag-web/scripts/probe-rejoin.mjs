import { version } from '../protocol.mjs';
// Run after importing the project, with GODOT_BIN set to a console build.
import assert from 'node:assert/strict';
import {spawn} from 'node:child_process';
import {setTimeout as sleep} from 'node:timers/promises';
import {mkdtempSync} from 'node:fs';
import {tmpdir} from 'node:os';
import {join} from 'node:path';
import {fileURLToPath} from 'node:url';
const dir=mkdtempSync(join(tmpdir(),'outpost-rejoin-'));
const project=fileURLToPath(new URL('../../',import.meta.url));
const host='127.0.0.1:17517';
const options={windowsHide:true,stdio:['ignore','pipe','pipe']};
const server=spawn(process.execPath,['server.mjs'],{...options,cwd:join(project,'TopdownFlag-web'),
  env:{...process.env,HOST:'127.0.0.1',PORT:'17517',OUTPOST_PORT:'19750',TOPDOWNFLAG_DB:join(dir,'test.db')}});
server.stderr.pipe(process.stderr);
server.stdout.pipe(process.stdout);
const tokens=[],clients=[];
async function api(op='join',token){
  const res=await fetch('http://'+host+'/api/queue',{method:'POST',headers:{'content-type':'application/json'},
    body:JSON.stringify({op,token,build:version})});
  if(res.status===204)return;
  const data=await res.json();
  if(op==='join')tokens.push(data.token);
  return data;
}
async function until(token,state){
  for(let n=0;n<180;n++){
    const data=await api('poll',token);
    if(data.state===state)return data;
    await sleep(250);
  }
  throw Error('Timed out waiting for '+state);
}
async function attach(token){
  const data=await until(token,'ready');
  const client=spawn(process.env.GODOT_BIN,['--headless','--path',project,'--log-file',join(dir,data.ticket+'.log'),'res://game/network/local_session.tscn'],{
    ...options,env:{...process.env,OUTPOST_PROBE:'1',OUTPOST_TICKET:data.ticket,OUTPOST_ENDPOINT:'ws://'+host+'/arena/'+data.ticket}});
  client.stderr.pipe(process.stderr);
  clients.push(client);
  await until(token,'active');
  return {client,...data};
}
try{
  await sleep(1000);
  const solo=await api();
  const begin=Date.now();
  await until(solo.token,'alone');
  assert.ok(Date.now()-begin>=24900);
  console.log('PASS solo timeout');
  await api('leave',solo.token);
  const early=await Promise.all([api(),api(),api(),api()]);
  const assigned=await Promise.all(early.map(p=>until(p.token,'ready')));
  const remaining=assigned.filter(p=>p.team===0);
  assert.equal(remaining.length,2);
  for(const p of assigned.filter(p=>p.team===1))await api('leave',p.token);
  await Promise.all(remaining.map(p=>until(p.token,'alone')));
  for(const p of remaining)await api('leave',p.token);
  console.log('PASS entire opposing team leaves countdown');
  const first=await api(),second=await api();
  const timer=setInterval(()=>api('poll',second.token),1000);
  let a;
  try { a=await attach(first.token); } finally { clearInterval(timer); }
  const b=await attach(second.token);
  assert.notEqual(a.team,b.team);
  assert.equal(a.room,b.room);
  console.log('PASS balanced pair');
  await sleep(12000);
  a.client.kill();
  const reconnect=await until(a.token,'ready');
  const late=await attach((await api()).token);
  assert.notEqual(a.seat,late.seat);
  assert.equal(late.room,a.room);
  assert.notEqual(a.ticket,reconnect.ticket);
  const back=await attach(a.token);
  assert.equal(back.seat,a.seat);
  assert.equal(back.room,a.room);
  console.log('PASS resume and late join');
  await api('leave',late.token);
  assert.equal((await api('poll',late.token)).error.code,'EXPIRED');
  back.client.kill();
  await until(back.token,'ready');
  await sleep(61000);
  assert.equal((await api('poll',back.token)).error.code,'EXPIRED');
  const replacement=await attach((await api()).token);
  assert.equal(replacement.room,b.room);
  assert.equal(replacement.team,a.team);
  console.log('PASS voluntary exit and 60s expiry');
}finally{
  for(const token of tokens)await api('leave',token).catch(()=>{});
  for(const proc of clients)proc.kill();
  await sleep(500);
  server.kill();
}
