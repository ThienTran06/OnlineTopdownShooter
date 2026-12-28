// Self-contained benchmark. Never change the main scene or export under public/game.
import {spawnSync} from 'node:child_process';
import {cpSync,readFileSync,writeFileSync,mkdirSync,mkdtempSync} from 'node:fs';
import {tmpdir} from 'node:os';
import {join} from 'node:path';
import {fileURLToPath} from 'node:url';
import express from 'express';
import {optimizePresent} from './webgl-present.mjs';

const repo=fileURLToPath(new URL('../../',import.meta.url));
const scratch=mkdtempSync(join(tmpdir(),'outpost-web-profile-'));
const output=join(scratch,'export');
const project=join(scratch,'project');
mkdirSync(output);
console.log('Scratch',scratch);
for(const f of ['game','assets/Chosen assets from raw assets and gen assets','icon.svg','icon.svg.import','export_presets.cfg'])
  cpSync(join(repo,f),join(project,f),{recursive:true});
cpSync(join(repo,'tests/web_stress.gd'),join(project,'game/web_stress.gd'));
writeFileSync(join(project,'game/web_stress.tscn'),`[gd_scene format=3]
[ext_resource type="Script" path="res://game/web_stress.gd" id="1"]
[node name="Stress" type="Node"]
script = ExtResource("1")
`);
writeFileSync(join(project,'project.godot'),readFileSync(join(repo,'project.godot'),'utf8')
  .replace(/run\/main_scene=.*/,'run/main_scene="res://game/web_stress.tscn"'));
for(const args of [['--import'],['--export-release','Web Demo',join(output,'index.html')]]){
  const run=spawnSync(process.env.GODOT_BIN||'godot',['--headless','--path',project,...args],{windowsHide:true,stdio:'inherit'});
  if(run.status!==0) throw run.error||Error(args.join(' '));
}
const js=join(output,'index.js');
writeFileSync(js,optimizePresent(readFileSync(js,'utf8')).source);
const html=join(output,'index.html');
writeFileSync(html,readFileSync(html,'utf8').replace('</head>',`<script>
let last=0, active=false, samples=[];
function record(t){ if(active && last) samples.push(t-last); last=t; requestAnimationFrame(record); }
requestAnimationFrame(record);
const log=console.log.bind(console);
console.log=(...args)=>{
  log(...args);
  const message=args.join(' ');
  if(message.startsWith("ENGINE ")) document.getElementById("outpost-profile").textContent+=message+"\\n";
  if(message.startsWith('BEGIN ')){samples=[];last=0;active=true;}
  if(message.startsWith('END ') && samples.length){
    active=false;
    samples.sort((a,b)=>a-b);
    const fps=1000*samples.length/samples.reduce((a,b)=>a+b,0);
    const result=message.slice(4)+'  |  '+fps.toFixed(1)+' FPS  |  P95 '+samples[Math.floor(samples.length*.95)].toFixed(1)+' ms  |  >50 ms: '+samples.filter(x=>x>50).length;
    log(result);
    document.getElementById('outpost-profile').textContent+=result+'\\n';
  }
};
</script></head>`).replace('</body>','<pre id="outpost-profile" style="position:fixed;left:1em;top:10em;color:white;background:#111d;pointer-events:none"></pre></body>'));
const app=express();
app.use(express.static(output));
const server=app.listen(0,'127.0.0.1',()=>console.log('http://127.0.0.1:'+server.address().port+'   0, 64, 160, -1 (local 120/s), 0'));
