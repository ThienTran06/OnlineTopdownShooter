import test from 'node:test';
import assert from 'node:assert/strict';
import { mkdtempSync, readFileSync } from 'node:fs';
import { tmpdir } from 'node:os';
import { join } from 'node:path';
import { DatabaseSync } from 'node:sqlite';
import { randomUUID } from 'node:crypto';

test('v1 saves stay solo, only room results count for PvP, seats have separate owners', async () => {
  const path = join(mkdtempSync(join(tmpdir(),'outpost-v1-')),'v1.sqlite');
  const old = new DatabaseSync(path);
  old.exec(readFileSync(new URL('../server/migrations/001-initial.sql',import.meta.url),'utf8'));
  old.exec(`PRAGMA user_version = 1;
    INSERT INTO users VALUES ('a','a@example.test','A','unused','2020'),('b','b@example.test','B','unused','2020');
    INSERT INTO matches VALUES ('old','a','old','outpost','game','finished','2020','2021',5,2,400);`);
  old.close();
  process.env.TOPDOWNFLAG_DB = path;
  const {db} = await import('../server/database.mjs');
  const {saveRoom} = await import('../server/matches.mjs');
  assert.equal(db.prepare("SELECT mode FROM matches WHERE id='old'").get().mode,'bots');
  const room = {id:randomUUID(),started:'2026',members:new Map([
    ['one',{user:'a',entered:true,team:1}],
    ['two',{user:'b',entered:true,team:0,departed:{name:'B',team:0,kills:7,deaths:0}}],
    ['guest',{entered:true,team:0}],
  ])};
  const result={scores:[0,5],elapsed:100,owners:{1:'one',0:'guest'},rows:[
    {name:'G',team:0,kills:0,deaths:0},{name:'A',team:1,kills:3,deaths:2}
  ]};
  saveRoom(room,result);
  saveRoom(room,result);
  const rows = db.prepare("SELECT * FROM matches WHERE mode='pvp' ORDER BY user_id").all();
  assert.equal(rows.length,2);
  assert.equal(rows[0].team,1);
  assert.equal(rows[0].red_score,5);
  assert.equal(JSON.parse(rows[1].roster).find(p=>p.self).kills,7);
  db.close();
});
