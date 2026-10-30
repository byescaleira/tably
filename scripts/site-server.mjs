import { createServer } from 'node:http';
import { readFile } from 'node:fs/promises';
import { extname, join, normalize } from 'node:path';

const root = new URL('../site/', import.meta.url).pathname;
const port = Number(process.env.PORT ?? 4173);
const types = { '.html': 'text/html; charset=utf-8', '.js': 'text/javascript', '.css': 'text/css', '.json': 'application/json', '.png': 'image/png', '.svg': 'image/svg+xml', '.woff2': 'font/woff2', '.txt': 'text/plain; charset=utf-8' };
const hidden = new Set(['.DS_Store', 'README.md']);

// The same headers the Caddy block in docs/site.md sends for the static site.
const headers = {
  'Cache-Control': 'no-store',
  'Content-Security-Policy': "default-src 'none'; script-src 'self'; style-src 'self' 'unsafe-inline'; img-src 'self'; font-src 'self'; connect-src 'self'; worker-src blob:; base-uri 'none'; form-action 'none'; frame-ancestors 'none'; object-src 'none'",
  'Referrer-Policy': 'strict-origin-when-cross-origin',
  'Permissions-Policy': 'camera=(), microphone=(), geolocation=(), payment=(), usb=()',
  'Cross-Origin-Opener-Policy': 'same-origin',
  'X-Frame-Options': 'DENY',
  'X-Content-Type-Options': 'nosniff',
};

createServer(async (request, response) => {
  try {
    const path = decodeURIComponent(new URL(request.url, 'http://site').pathname);
    const name = path.split('/').pop();
    if (!hidden.has(name) && !name.endsWith('.test.mjs')) {
      const candidates = path.endsWith('/') ? [`${path}index.html`] : [path, `${path}.html`, `${path}/index.html`];
      for (const candidate of candidates) {
        const file = join(root, normalize(candidate));
        if (!file.startsWith(root)) break;
        try {
          const body = await readFile(file);
          response.writeHead(200, { ...headers, 'Content-Type': types[extname(file)] ?? 'application/octet-stream' });
          return response.end(body);
        } catch {}
      }
    }
  } catch {
    response.writeHead(400, headers);
    return response.end('bad request');
  }
  response.writeHead(404, headers);
  response.end('not found');
}).listen(port, '127.0.0.1', () => console.log(`site on http://127.0.0.1:${port}`));
