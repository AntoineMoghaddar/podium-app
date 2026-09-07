const https = require('https');
const { WebSocketServer } = require('ws');

class WsBroadcaster {
  constructor(port, onClientChange, options = {}) {
    this.port = port;
    this.wssPort = options.wssPort || null;
    this.tls = options.tls || null; // { cert, key } | null
    this.wss = null;
    this.tlsServer = null; // underlying HTTPS server
    this.tlsWss = null;
    this.clients = new Set();
    this.onClientChange = onClientChange || (() => {});
  }

  _wireServer(wss, label) {
    wss.on('listening', () => {
      console.log(`[WS] ${label} listening on :${wss.address().port}`);
    });

    wss.on('connection', (ws) => {
      this.clients.add(ws);
      this.onClientChange(this.clients.size);

      ws.on('close', () => {
        this.clients.delete(ws);
        this.onClientChange(this.clients.size);
      });

      ws.on('error', () => {
        this.clients.delete(ws);
        this.onClientChange(this.clients.size);
      });
    });

    wss.on('error', (err) => {
      console.error(`[WS] ${label} server error: ${err.message}`);
      if (err.code === 'EADDRINUSE') {
        console.error(`[WS] Port already in use — is another bridge running?`);
      }
    });
  }

  start() {
    // Plain WS
    this.wss = new WebSocketServer({ port: this.port });
    this._wireServer(this.wss, 'ws');

    // Secure WSS (optional)
    if (this.tls && this.wssPort) {
      try {
        this.tlsServer = https.createServer({ cert: this.tls.cert, key: this.tls.key });
        this.tlsWss = new WebSocketServer({ server: this.tlsServer });
        this._wireServer(this.tlsWss, 'wss');
        this.tlsServer.listen(this.wssPort, '0.0.0.0');
        this.tlsServer.on('error', (e) => {
          console.error(`[WS] HTTPS bind error: ${e.message}`);
        });
      } catch (e) {
        console.error(`[WS] Failed to start WSS: ${e.message}`);
        this.tlsServer = null;
        this.tlsWss = null;
      }
    }
  }

  broadcast(type, data, source) {
    if (this.clients.size === 0) return;

    const message = JSON.stringify({
      type,
      timestamp: Date.now(),
      source: source || 'unknown',
      data,
    });

    for (const client of this.clients) {
      if (client.readyState === 1) {
        client.send(message);
      }
    }
  }

  stop() {
    for (const client of this.clients) {
      try { client.close(); } catch (_) {}
    }
    if (this.wss) this.wss.close();
    if (this.tlsWss) this.tlsWss.close();
    if (this.tlsServer) this.tlsServer.close();
  }
}

module.exports = WsBroadcaster;
