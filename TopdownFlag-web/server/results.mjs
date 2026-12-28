// Durable inbox on the database volume. Only match data belongs here, never session tickets.
import {mkdirSync, readFileSync, readdirSync, renameSync, unlinkSync, writeFileSync} from 'node:fs';
import {join} from 'node:path';
import {saveRoom} from './matches.mjs';
import {databasePath} from './database.mjs';

export function resultInbox(directory = databasePath+'.pending', persist = saveRoom) {
  mkdirSync(directory, {recursive:true, mode:0o700});
  const waiting = new Map();
  function attempt(id) {
    const path = join(directory,id+'.json');
    const data = waiting.get(id);
    try {
      if (data) {
        writeFileSync(path+'.part',JSON.stringify(data),{mode:0o600,flush:true});
        renameSync(path+'.part',path);
        waiting.delete(id);
      }
    } catch (error) {
      // If the volume is full, still try the transaction. Retain the in-memory copy on failure.
      console.error('result spool',id,error.code);
    }
    try {
      const record = data || JSON.parse(readFileSync(path,'utf8'));
      persist({...record,members:new Map(record.members)},record.result);
      waiting.delete(id);
      try { unlinkSync(path); } catch (error) { if (error.code!=='ENOENT') throw error; }
    } catch(error) {
      console.error('result pending retry', id, error.code || error.name);
    }
  }
  function pending() {
    const ids = new Set(waiting.keys());
    try {
      for(const f of readdirSync(directory)) if(f.endsWith('.json')) ids.add(f.slice(0,-5));
    } catch(error) { console.error('result directory',error.code); }
    return ids;
  }
  function record(room,result) {
    const members = [];
    for (const [id,m] of room.members) {
      if (m.user && m.entered) members.push([id,{user:m.user,team:m.team,entered:true,departed:m.departed}]);
    }
    if (!members.length) return;
    waiting.set(room.id,{id:room.id,started:room.started,members,result});
    attempt(room.id);
  }
  return {record,pending, retry(){ for(const id of pending()) attempt(id); }};
}
