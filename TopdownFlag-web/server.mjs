import express from 'express';
import { randomUUID } from 'node:crypto';
import { mountGame } from './server/game-assets.mjs';
import { monitorEventLoopDelay } from 'node:perf_hooks';
import { fileURLToPath } from 'node:url';
import { auth } from './server/auth.mjs';
import { matchApi } from './server/matches.mjs';
import { fail, sameOriginWrites } from './server/http.mjs';

import { registerQueue, attachSockets, roomStatus } from './server/rooms.mjs';

const app = express();
if (process.env.TRUSTED_PROXY) app.set('trust proxy', process.env.TRUSTED_PROXY);
const lag = monitorEventLoopDelay({resolution:20});
lag.enable();
setInterval(()=>{
  console.log('STATUS',JSON.stringify({...roomStatus(),rss:process.memoryUsage().rss,loopP99ms:Math.round(lag.percentile(99)/1e6)}));
  lag.reset();
},30000).unref();
const game = fileURLToPath(new URL('./public/game/', import.meta.url));
const site = fileURLToPath(new URL('./dist/', import.meta.url));

const assets=mountGame(app,game);
app.get('/api/ready',(_req,res)=>{
  const info=roomStatus();
  const ready=info.online&&assets.available()&&Boolean(assets.release);
  res.set('Cache-Control','no-store').status(ready?200:503).json({ready,build:info.build,release:assets.release?.build});
});
app.get('/api/health', (_request, response) => response.json({ status: 'ok' }));
app.get('/api/game', (_request, response) => {
  response.set('Cache-Control', 'no-store').json({
    available: assets.available(), prefix: assets.prefix,
    runId: randomUUID(),
  });
});
app.use('/api', (_request, response, next) => {
  response.set('Cache-Control', 'no-store');
  next();
}, sameOriginWrites, express.json({ limit: '8kb' }));
app.use('/api/auth', auth);
registerQueue(app);
app.use('/api', matchApi);
app.use('/api', (_request, response) => fail(response, 404, 'NOT_FOUND', 'Không tìm thấy API này.'));
app.use('/api', (error, _request, response, next) => {
  if (response.headersSent) return next(error);
  if (error.type === 'entity.parse.failed') {
    return fail(response, 400, 'INVALID_JSON', 'Dữ liệu gửi lên chưa đúng định dạng.');
  }
  if (error.status === 413) {
    return fail(response, 413, 'BODY_TOO_LARGE', 'Dữ liệu gửi lên quá lớn.');
  }
  console.error('TopdownFlag API error:', error.code ?? error.name);
  return fail(response, 500, 'SERVER_ERROR', 'Máy chủ chưa xử lý được yêu cầu. Hãy thử lại.');
});
app.use(express.static(site));
app.get(['/play', '/login', '/register', '/profile', '/matches/:id'], (_request, response) => {
  response.sendFile('index.html',{root:site});
});

app.get('/{*path}', (_req,res)=>res.status(404).sendFile('index.html',{root:site}));

const server = app.listen(process.env.PORT || 3001, process.env.HOST || '0.0.0.0', () => {
  console.log(`TopdownFlag API listening on port ${server.address().port}`);
});

attachSockets(server);
