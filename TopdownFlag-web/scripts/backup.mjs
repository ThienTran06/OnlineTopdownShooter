import {DatabaseSync,backup} from 'node:sqlite';
import {chmodSync,existsSync,mkdirSync,renameSync,readdirSync} from 'node:fs';
import {dirname,resolve} from 'node:path';
import {randomUUID} from 'node:crypto';
const [mode,file] = process.argv.slice(2);
if (!file || !process.env.TOPDOWNFLAG_DB || !['backup','restore'].includes(mode))
  throw Error('Set TOPDOWNFLAG_DB then use backup.mjs backup|restore file.sqlite');
const database=resolve(process.env.TOPDOWNFLAG_DB);
const [source,target]=mode==='backup'?[database,resolve(file)]:[resolve(file),database];
if (['','-wal','-shm','.pending'].some(s=>existsSync(target+s))) throw Error('Destination must be new');
if (existsSync(source+'.pending') && readdirSync(source+'.pending').length)
  throw Error('Pending match records must be reconciled first');
mkdirSync(dirname(target),{recursive:true,mode:0o700});
const tmp=target+'.'+randomUUID()+'.tmp';
process.umask(0o077);
const db=new DatabaseSync(source,{readOnly:true});
try { await backup(db,tmp); } finally { db.close(); }
const check=new DatabaseSync(tmp);
try {
  if(check.prepare('PRAGMA integrity_check').get().integrity_check!=='ok' ||
     check.prepare('PRAGMA foreign_key_check').get()) throw Error('SQLite verification failed');
} finally { check.close(); }
chmodSync(tmp,0o600);
renameSync(tmp,target);
console.log('Verified SQLite',mode,target);
