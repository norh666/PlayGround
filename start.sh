#!/usr/bin/env bash
set -euo pipefail

PROJECT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
cd "$PROJECT_DIR"
PORT="${PORT:-3000}"
DIST_DIR="$PROJECT_DIR/dist"
GODOT="${GODOT_BIN:-/tmp/opencode/tools/godot}"

run() {
  /usr/bin/time -p "$@"
}

if [[ ! -x "$GODOT" ]]; then
  echo "Godot 4 executable not found: $GODOT" >&2
  exit 1
fi

run mkdir -p "$DIST_DIR"
run "$GODOT" --headless --path "$PROJECT_DIR" --editor --quit
run "$GODOT" --headless --path "$PROJECT_DIR" --export-release Web "$DIST_DIR/index.html"

# The controller reads this metadata to publish the static output directory.
run mkdir -p "${OPENCODE_WEB_DIR:-/home/runner/work/_temp/omgithub-web}"
run /usr/bin/printf '{"project":"%s","directory":"%s"}\n' "$PROJECT_DIR" "$DIST_DIR" > "${OPENCODE_WEB_DIR:-/home/runner/work/_temp/omgithub-web}/deployment-output.json"

export PROJECT_DIR DIST_DIR PORT
run node --input-type=module - <<'NODE'
import http from 'node:http'
import { createReadStream, existsSync, statSync } from 'node:fs'
import { extname, resolve, sep } from 'node:path'

const root = resolve(process.env.DIST_DIR)
const port = Number(process.env.PORT)
if (!Number.isInteger(port) || port < 1 || port > 65535) throw new Error(`Invalid PORT: ${process.env.PORT}`)
const mime = {
  '.html': 'text/html; charset=utf-8', '.js': 'text/javascript; charset=utf-8',
  '.mjs': 'text/javascript; charset=utf-8', '.wasm': 'application/wasm',
  '.pck': 'application/octet-stream', '.png': 'image/png', '.svg': 'image/svg+xml',
  '.json': 'application/json', '.css': 'text/css; charset=utf-8', '.ico': 'image/x-icon'
}
const server = http.createServer((req, res) => {
  let pathname
  try { pathname = decodeURIComponent(new URL(req.url, 'http://localhost').pathname) }
  catch { res.writeHead(400).end('Bad request'); return }
  const candidate = resolve(root, `.${pathname}`)
  if (candidate !== root && !candidate.startsWith(root + sep)) { res.writeHead(403).end('Forbidden'); return }
  let file = candidate
  if (!existsSync(file) || !statSync(file).isFile()) file = resolve(root, 'index.html')
  if (!existsSync(file)) { res.writeHead(404).end('Not found'); return }
  res.writeHead(200, { 'Content-Type': mime[extname(file)] || 'application/octet-stream', 'Cache-Control': 'no-store' })
  createReadStream(file).pipe(res)
})
server.listen(port, '0.0.0.0', () => console.log(`Serving ${root} on port ${port}`))
for (const signal of ['SIGINT', 'SIGTERM']) process.on(signal, () => server.close(() => process.exit(0)))
NODE
