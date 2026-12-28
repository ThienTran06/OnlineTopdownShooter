// Run after importing a clean checkout. Keep .godot/editor and local databases out.
import {cpSync, mkdirSync, existsSync, copyFileSync} from 'node:fs';
import {fileURLToPath} from 'node:url';
import {join} from 'node:path';

const project = fileURLToPath(new URL('../../',import.meta.url));
const runtime = fileURLToPath(new URL('../runtime/',import.meta.url));
if(!process.env.GODOT_BIN) throw Error('GODOT_BIN required');
if(existsSync(runtime)) throw Error('Use a clean CI working directory for staging');
mkdirSync(runtime);
copyFileSync(process.env.GODOT_BIN,join(runtime,'godot'));
for(const path of ['game','assets/Chosen assets from raw assets and gen assets',
  'icon.svg','icon.svg.import','project.godot','.godot/imported','.godot/global_script_class_cache.cfg','.godot/uid_cache.bin']){
  cpSync(join(project,path),join(runtime,'project',path),{recursive:true});
}
