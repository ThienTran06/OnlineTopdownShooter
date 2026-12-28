// Local only. No overlays, injection or frame counters in the deployed game.
import express from 'express';
import { fileURLToPath } from 'node:url';
import { access } from 'node:fs/promises';

const game = new URL('../public/game/', import.meta.url);
await Promise.all(['index.html', 'index.pck', 'index.wasm'].map(file => access(new URL(file, game))));
const app = express();
app.use('/game', express.static(fileURLToPath(game)));
app.get('/', (_req, res) => res.type('html').send(`<!doctype html>
<html lang="vi"><meta charset="utf-8"><title>Outpost · Đo hiệu năng Web</title>
<style>
*{box-sizing:border-box}body{background:#09131e;color:#d6edfa;font:15px system-ui;margin:auto;width:min(1280px,100vw)}
header{display:flex;align-items:center;gap:18px;padding:14px 0;flex-wrap:wrap}
button{background:#65dfff;color:#06111b;border:0;border-radius:6px;padding:10px 16px;font:600 14px system-ui}
button:disabled{opacity:.6}output{font-variant-numeric:tabular-nums}iframe{display:block;width:100%;aspect-ratio:16/9;border:0}
small{color:#a9c6d6}
</style>
<header><b>OUTPOST</b><button disabled>Đo 60 giây</button><output>Đang tải…</output></header>
<iframe title="Outpost" src="/game/" allow="autoplay; fullscreen"></iframe>
<div><small id="gpu"></small></div>
<p><small>Vào Play, chờ hết đếm ngược rồi bấm Đo. Giữ tab này ở phía trước suốt lượt đo. Nhịp hiển thị của trình duyệt có thể khác FPS mô phỏng.</small></p>
<script>
const frame = document.querySelector('iframe'), button = document.querySelector('button'), output = document.querySelector('output');
let active = false;
let run = 0;
function finish(message) {
  active = false;
  button.disabled = false;
  output.textContent = message;
}
frame.addEventListener('load', () => {
  active = false;
  button.disabled = true;
  const ready = setInterval(() => {
    const status = frame.contentDocument.getElementById('status');
    const canvas = frame.contentDocument.querySelector('canvas');
    if (status || !canvas) return;
    clearInterval(ready);
    // Inspect the game's existing context once, outside the timed run.
    const gl = canvas.getContext('webgl2');
    const info = gl?.getExtension('WEBGL_debug_renderer_info');
    const device = info && gl.getParameter(info.UNMASKED_RENDERER_WEBGL);
    document.querySelector('#gpu').textContent = canvas.width + ' × ' + canvas.height +
      ' · ' + (device || 'Trình duyệt ẩn tên GPU');
    finish('Sẵn sàng');
  }, 250);
});
document.addEventListener('visibilitychange', () => {
  if (active && document.hidden) finish('Đã dừng do tab bị ẩn. Hãy đo lại.');
});
button.onclick = () => {
  const id = ++run;
  const win = frame.contentWindow;
  win.focus();
  button.disabled = active = true;
  const times = [];
  const seconds = new Uint32Array(60);
  let start, last, refresh = 0;
  function tick() {
    if (!active || id !== run) return;
    const now = win.performance.now();
    if (last !== undefined) times.push(now - last);
    last = now;
    start ??= now;
    const elapsed = now - start;
    if (elapsed >= 60000) {
      times.sort((a, b) => a - b);
      const tail = q => times[Math.ceil(q * times.length) - 1].toFixed(1);
      const fps = (times.length * 1000 / elapsed).toFixed(1);
      finish(fps + ' FPS   ·   ' + seconds.filter(n => n >= 60).length + '/60 giây đạt ≥60 FPS' +
        '   ·   P95 ' + tail(.95) + ' ms   ·   P99 ' + tail(.99) + ' ms   ·   ' +
        times.filter(t => t > 20).length + ' / ' + times.length + ' khung trên 20 ms   ·   ' +
        times.filter(t => t > 50).length + ' khung trên 50 ms');
      return;
    }
    seconds[Math.floor(elapsed / 1000)]++;
    if (elapsed >= refresh) {
      output.textContent = 'Đang đo · còn ' + Math.ceil((60000 - elapsed) / 1000) + ' giây';
      refresh = elapsed + 1000;
    }
    win.requestAnimationFrame(tick);
  }
  win.requestAnimationFrame(tick);
};
</script></html>`));
const server = app.listen(0, '127.0.0.1', () => {
  console.log(`Outpost http://127.0.0.1:${server.address().port}/   ·   Ctrl+C để dừng`);
});
