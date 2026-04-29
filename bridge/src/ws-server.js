const { WebSocketServer } = require('ws');

class WsBroadcaster {
  constructor(port, onClientChange) {
    this.port = port;
    this.wss = null;
    this.clients = new Set();
    this.onClientChange = onClientChange || (() => {});
  }

  start() {
    this.wss = new WebSocketServer({ port: this.port });

    this.wss.on('connection', (ws) => {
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

    this.wss.on('error', (err) => {
      console.error('Server error:', err.message);
    });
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
    if (this.wss) {
      for (const client of this.clients) {
        client.close();
      }
      this.wss.close();
    }
  }
}

module.exports = WsBroadcaster;
