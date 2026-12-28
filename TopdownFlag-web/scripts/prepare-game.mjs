import { copyFile, readFile, writeFile } from 'node:fs/promises';
import { optimizePresent } from './webgl-present.mjs';

const destination = new URL('../public/game/', import.meta.url);
const htmlPath = new URL('index.html', destination);
const html = (await readFile(htmlPath, 'utf8'))
  .replace("setStatusNotice(err.message);", "setStatusNotice(window.OutpostPage?.language === 'vi' ? 'Không tải được trò chơi. Hãy kiểm tra WebGL và tải lại trang.' : err.message);")
  .replace("setStatusNotice(err);", "setStatusNotice(window.OutpostPage?.language === 'vi' ? 'Không tải được trò chơi. Hãy kiểm tra WebGL và tải lại trang.' : err);")
  .replace("setStatusNotice('An unknown error occurred.');", "setStatusNotice(window.OutpostPage?.language === 'vi' ? 'Không thể tải trò chơi.' : 'An unknown error occurred.');")
  .replace("window.parent.postMessage({ type: 'topdownflag:ready' }, window.location.origin);", '')
  .replace("window.parent.postMessage({ type: 'topdownflag:error' }, window.location.origin);", '');
const tag = '<script src="outpost-bridge.js"></script>';
const marker = 'function displayFailureNotice(err) {';
if (!html.includes('</head>') || !html.includes(marker)) {
  throw new Error('Cần xuất lại Web Demo bằng đúng mẫu HTML Godot.');
}
const engine = new URL('index.js', destination);
const js = await readFile(engine, 'utf8');
const result = optimizePresent(js);
if (result.source !== js) await writeFile(engine, result.source, 'utf8');
if (result.status === 'unrecognized template') {
  console.warn('Mẫu WebGL đã thay đổi. Giữ nguyên mã trình bày khung hình của Godot.');
} else {
  console.log('WebGL SCISSOR_TEST · ' + result.status);
}
await copyFile(new URL('../src/outpost-bridge.js', import.meta.url), new URL('outpost-bridge.js', destination));
if (!html.includes(tag)) {
  await writeFile(htmlPath, html.replace('</head>', tag + '\n</head>')
    .replace(marker, marker + '\n\t\twindow.OutpostPage?.error();'), 'utf8');
}
console.log('Godot Web Demo đã sẵn sàng cho trang /play.');
