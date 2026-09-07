const http = require('http');
const https = require('https');
const fs = require('fs');
const path = require('path');

const MIME_TYPES = {
  '.html': 'text/html',
  '.js': 'application/javascript',
  '.css': 'text/css',
  '.json': 'application/json',
  '.png': 'image/png',
  '.jpg': 'image/jpeg',
  '.svg': 'image/svg+xml',
  '.ico': 'image/x-icon',
  '.wasm': 'application/wasm',
  '.ttf': 'font/ttf',
  '.otf': 'font/otf',
  '.woff': 'application/font-woff',
  '.woff2': 'application/font-woff2',
  '.map': 'application/json',
};

class WebServer {
  constructor(port, webRoot, options = {}) {
    this.port = port;
    this.httpsPort = options.httpsPort || null;
    this.tls = options.tls || null; // { cert, key } | null
    this.webRoot = webRoot;
    this.server = null;
    this.tlsServer = null;
  }

  _handler(req, res) {
    let urlPath = req.url.split('?')[0];

    if (urlPath.startsWith('/podium-app/')) {
      urlPath = urlPath.slice('/podium-app'.length);
    }
    if (urlPath === '/' || urlPath === '') urlPath = '/index.html';

    const filePath = path.join(this.webRoot, urlPath);

    if (!filePath.startsWith(this.webRoot)) {
      res.writeHead(403);
      res.end('Forbidden');
      return;
    }

    fs.readFile(filePath, (err, data) => {
      if (err) {
        // SPA fallback
        fs.readFile(path.join(this.webRoot, 'index.html'), (err2, indexData) => {
          if (err2) {
            res.writeHead(404);
            res.end('Not found');
            return;
          }
          res.writeHead(200, { 'Content-Type': 'text/html' });
          res.end(indexData);
        });
        return;
      }

      const ext = path.extname(filePath).toLowerCase();
      const contentType = MIME_TYPES[ext] || 'application/octet-stream';
      res.writeHead(200, { 'Content-Type': contentType });
      res.end(data);
    });
  }

  start() {
    if (!fs.existsSync(this.webRoot)) {
      console.log(`[Web] No web folder found at ${this.webRoot} — web server disabled`);
      return false;
    }

    const handler = (req, res) => this._handler(req, res);

    this.server = http.createServer(handler);
    this.server.listen(this.port, '0.0.0.0', () => {
      console.log(`[Web] HTTP listening on :${this.port}`);
    });
    this.server.on('error', (e) => {
      console.log(`[Web] HTTP server error: ${e.message}`);
    });

    if (this.tls && this.httpsPort) {
      try {
        this.tlsServer = https.createServer({ cert: this.tls.cert, key: this.tls.key }, handler);
        this.tlsServer.listen(this.httpsPort, '0.0.0.0', () => {
          console.log(`[Web] HTTPS listening on :${this.httpsPort}`);
        });
        this.tlsServer.on('error', (e) => {
          console.log(`[Web] HTTPS server error: ${e.message}`);
        });
      } catch (e) {
        console.log(`[Web] Failed to start HTTPS: ${e.message}`);
        this.tlsServer = null;
      }
    }

    return true;
  }

  stop() {
    if (this.server) this.server.close();
    if (this.tlsServer) this.tlsServer.close();
  }
}

module.exports = WebServer;
