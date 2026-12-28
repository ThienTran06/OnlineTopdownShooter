// Reuse the coordinator across complete rounds. Keep clients and SQLite isolated.
import {spawn} from 'node:child_process';
import {createInterface} from 'node:readline';
import {once} from 'node:events';
import {mkdtempSync} from 'node:fs';
import {join} from 'node:path';
import {tmpdir} from 'node:os';
import {fileURLToPath} from 'node:url';
import {setTimeout as delay} from 'node:timers/promises';
const [rounds=3,capacity=10,seconds=720]=process.argv.slice(2).map(Number);
if(!Number.isInteger(rounds)||rounds<1||![4,10].includes(capacity)||!Number.isFinite(seconds)||seconds<25) throw Error('Expected rounds, 4 or 10 seats, timeout >= 25 s');
const cwd=fileURLToPath(new URL('../',import.meta.url));
const dir=mkdtempSync(join(tmpdir(),'outpost-series-'));
const env={...process.env,TOPDOWNFLAG_DB:join(dir,'series.sqlite'),HOST:'127.0.0.1',PORT:'17517',OUTPOST_PORT:'19580',
  MAX_ROOMS:'2',OUTPOST_TEST_CAPACITY:String(capacity)};
const server=spawn(process.execPath,['server.mjs'],{cwd,env,windowsHide:true,stdio:['ignore','pipe','pipe']});
let results=0,failed=false;
server.stderr.on('data',data=>{
  if(/ERROR:|room stalled|room creation|result pending/.test(data)) failed=true;
  process.stderr.write(data);
});
const counts = [];
createInterface({input:server.stdout}).on('line',line=>{
  console.log(line);
  if(line.trimEnd().endsWith(' RESULT'))results++;
  if(line.includes(' METRICS ')) counts.push(JSON.parse(line.split(' METRICS ')[1])[6]);
});
try{
  for(let round=1;round<=rounds;round++){
    const client=spawn(process.execPath,['scripts/probe-room.mjs',String(2*capacity),String(seconds),String(capacity)],
      {cwd,windowsHide:true,stdio:'inherit',env:{...env,OUTPOST_TEST_URL:'http://127.0.0.1:17517',REQUIRE_END:'1'}});
    const [status]=await once(client,'close');
    await delay(5700);
    console.log('Round',round,'results',results,'windows',counts.length,'ticks in budget',counts.reduce((a,b)=>a+b,0),'/',counts.length*600);
    if(server.exitCode!==null || status!==0 || failed || results!==round*2) throw Error('Series failed');
  }
} finally {server.kill();}
