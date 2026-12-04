// 本地预览 PWA（node dev/serve_pwa.js）→ http://localhost:8080
const http = require("http");
const fs = require("fs");
const path = require("path");

const ROOT = path.join(__dirname, "..", "build", "pwa");
const PORT = 8080;
const MIME = {
  ".html": "text/html; charset=utf-8", ".js": "text/javascript; charset=utf-8",
  ".mjs": "text/javascript; charset=utf-8", ".wasm": "application/wasm",
  ".pck": "application/octet-stream", ".json": "application/json",
  ".webmanifest": "application/manifest+json", ".png": "image/png",
  ".svg": "image/svg+xml", ".css": "text/css; charset=utf-8",
};

if (!fs.existsSync(ROOT)) { console.error("找不到 " + ROOT + "，先跑 dev\\build_pwa.py"); process.exit(1); }

http.createServer((req, res) => {
  const urlPath = decodeURIComponent(req.url.split("?")[0]);
  let filePath = path.join(ROOT, urlPath === "/" ? "index.html" : urlPath);
  if (!path.resolve(filePath).startsWith(path.resolve(ROOT))) { res.writeHead(403).end("Forbidden"); return; }
  if (!fs.existsSync(filePath) || fs.statSync(filePath).isDirectory()) filePath = path.join(ROOT, "index.html");
  const ext = path.extname(filePath).toLowerCase();
  res.writeHead(200, {
    "Content-Type": MIME[ext] || "application/octet-stream",
    "Cache-Control": "no-cache",
    // Service Worker 需要正确的 scope（同源根目录）
    "Service-Worker-Allowed": "/",
  });
  fs.createReadStream(filePath).pipe(res);
}).listen(PORT, () => console.log("PWA 预览: http://localhost:" + PORT + "\n目录: " + ROOT));
