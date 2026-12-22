// Local preview only. The export is a sibling of the repository.
import { createServer } from "node:http";
import { createReadStream, statSync } from "node:fs";
import { extname } from "node:path";

const builds = new Map([
  ["preview", "../../TopdownFlag-Web-Preview/"],
  ["debug", "../../TopdownFlag-Phase1/Web-Debug/"],
  ["release", "../../TopdownFlag-Phase1/Web-Release/"],
]);
const variant = process.argv[3] ?? "preview";
if (!builds.has(variant)) {
  console.error("Chọn preview, debug hoặc release.");
  process.exit(1);
}
const root = new URL(builds.get(variant), import.meta.url);
const port = Number(process.argv[2] ?? 8096);
const types = {
  ".html": "text/html; charset=utf-8",
  ".wasm": "application/wasm",
  ".pck": "application/octet-stream",
  ".js": "text/javascript; charset=utf-8",
  ".png": "image/png",
};

if (!statSync(new URL("index.html", root), { throwIfNoEntry: false })?.isFile()) {
  console.error(`Chưa tìm thấy bản Web tại ${new URL("index.html", root).href}`);
  process.exit(1);
}

const preview = createServer((req, res) => {
  if (req.method !== "GET" && req.method !== "HEAD") {
    res.writeHead(405, { Allow: "GET, HEAD" }).end();
    return;
  }
  const path = req.url.split("?")[0];
  const name = path === "/" ? "index.html" : path.slice(1);
  const type = types[extname(name)];
  if (!type || !/^index\.[a-zA-Z0-9._-]+$/.test(name)) {
    res.writeHead(404).end();
    return;
  }
  const file = new URL(name, root);
  const stat = statSync(file, { throwIfNoEntry: false });
  if (!stat?.isFile()) {
    res.writeHead(404).end();
    return;
  }
  res.writeHead(200, {
    "Content-Type": type,
    "Content-Length": stat.size,
    "Cache-Control": "no-store",
  });
  if (req.method === "HEAD") res.end();
  else createReadStream(file).on("error", () => res.destroy()).pipe(res);
});

preview.on("error", err => {
  console.error(err.code === "EADDRINUSE"
    ? "Cổng đang được dùng. Thử node tools/serve_web.mjs 8097"
    : err.message);
  process.exitCode = 1;
});
preview.listen(port, "127.0.0.1", () => {
  console.log(`TopdownFlag (${variant})  http://127.0.0.1:${port}/  (Ctrl+C để dừng)`);
});
