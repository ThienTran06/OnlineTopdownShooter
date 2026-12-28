import express from 'express';
import {readFileSync,existsSync} from 'node:fs';
import {version} from '../protocol.mjs';

export function mountGame(app,dir){
  const info=dir+'release.json';
  const release=existsSync(info)?JSON.parse(readFileSync(info,'utf8')):null;
  const prefix=release?'/game/v/'+release.build:'/game';
  function available(){
    return (!release||release.version===version) &&
      ['index.html','index.js','index.pck','index.wasm','outpost-bridge.js'].every(f=>existsSync(dir+f));
  }
  const serve=(req,res,next)=>{
    const file=req.path.slice(1);
    if(!/^[a-zA-Z0-9._-]+\.(wasm|pck|js)$/.test(file)||!existsSync(dir+file+'.gz')) return next();
    res.vary('Accept-Encoding');
    if(req.headers.range || !req.acceptsEncodings('gzip')) return next();
    res.set('Content-Encoding','gzip').type(file.endsWith('.wasm')?'application/wasm':
      file.endsWith('.pck')?'application/octet-stream':'application/javascript');
    res.sendFile(file+'.gz',{root:dir,maxAge:req.baseUrl==='/game'?0:'1y',immutable:req.baseUrl!=='/game'});
  };
  if(release) app.use(prefix,serve,express.static(dir,{maxAge:'1y',immutable:true}));
  app.use('/game',serve,express.static(dir,{maxAge:0}));
  app.use('/game',(_req,res)=>res.sendStatus(404));
  return {prefix,available,release};
}
