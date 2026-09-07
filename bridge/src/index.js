const fs = require('fs');
const path = require('path');
const os = require('os');
const AccClient = require('./acc-client');
const LmuClient = require('./lmu-client');
const AccSharedMemory = require('./acc-shared-memory');
const WsBroadcaster = require('./ws-server');
const WebServer = require('./web-server');
const { autoConfigureAcc } = require('./acc-config');
const { getOrCreateCert } = require('./cert-manager');

// ─── Config ─────────────────────────────────────────────────────
const configPaths = [
  path.join(path.dirname(process.execPath), 'config.json'),
  path.join(__dirname, '..', 'config.json'),
];
let config;
for (const p of configPaths) {
  try {
    config = JSON.parse(fs.readFileSync(p, 'utf-8'));
    break;
  } catch (_) {}
}
if (!config) {
  config = {
    acc: {
      host: '127.0.0.1', port: 9000, displayName: 'Pod1um',
      connectionPassword: '', commandPassword: '', updateIntervalMs: 100,
    },
    lmu: {
      host: '127.0.0.1', port: 6397, pollIntervalMs: 100,
    },
    ws: { port: 8765, securePort: 8766 },
    web: { port: 3000, securePort: 3001 },
  };
}
// Defaults for new TLS ports if config came from an older file.
if (config.ws && !config.ws.securePort) config.ws.securePort = 8766;
if (config.web && !config.web.securePort) config.web.securePort = 3001;

// ─── Detect local IP(s) ─────────────────────────────────────────
function getLocalIPs() {
  const interfaces = os.networkInterfaces();
  const ips = [];
  for (const name of Object.keys(interfaces)) {
    for (const iface of interfaces[name]) {
      if (iface.family === 'IPv4' && !iface.internal) ips.push(iface.address);
    }
  }
  return ips;
}
const localIPs = getLocalIPs();
const localIP = localIPs[0] || '127.0.0.1';

// ─── Self-signed cert (for HTTPS + WSS) ─────────────────────────
const tlsCert = getOrCreateCert(localIPs);
if (tlsCert) {
  console.log(
    tlsCert.generated
      ? `[TLS] Generated self-signed cert at ${tlsCert.dir}`
      : `[TLS] Loaded existing cert from ${tlsCert.dir}`
  );
} else {
  console.log('[TLS] HTTPS disabled — selfsigned package or filesystem unavailable');
}

// ─── Web server for the Flutter web app ─────────────────────────
const webPort = (config.web && config.web.port) || 3000;
const webRootPaths = [
  path.join(path.dirname(process.execPath), 'web'),
  path.join(__dirname, '..', 'web'),
  path.join(__dirname, '..', '..', 'build', 'web'),
];
let webRoot = null;
for (const p of webRootPaths) {
  if (fs.existsSync(path.join(p, 'index.html'))) {
    webRoot = p;
    break;
  }
}
const webSecurePort = (config.web && config.web.securePort) || 3001;
const webServer = new WebServer(webPort, webRoot || '', {
  httpsPort: tlsCert ? webSecurePort : null,
  tls: tlsCert ? { cert: tlsCert.cert, key: tlsCert.key } : null,
});
let webServerRunning = false;

// ─── Auto-configure ACC's broadcasting.json ─────────────────────
// Stakeholders should not have to edit JSON files. The bridge reads
// (or creates) ACC's broadcasting.json and adopts whatever values are
// there, so the two configs are guaranteed to match.
const accAutoCfg = autoConfigureAcc({
  defaultPort: config.acc.port || 9000,
  defaultConnectionPassword: config.acc.connectionPassword || '',
  defaultCommandPassword: config.acc.commandPassword || '',
});
config.acc.port = accAutoCfg.port;
config.acc.connectionPassword = accAutoCfg.connectionPassword;
config.acc.commandPassword = accAutoCfg.commandPassword;

// ─── State ──────────────────────────────────────────────────────
let activeSim = null; // 'acc' | 'lmu' | null
let connectedClients = 0;
let lastRealtimeBroadcast = 0;
let lastConnectionError = null; // last rejection message (e.g., wrong password)
let accRestartNeeded = accAutoCfg.requiresAccRestart;
const throttleMs = config.acc.updateIntervalMs || 100;
const carLapCounts = new Map();

// ─── Initialize ─────────────────────────────────────────────────
const acc = new AccClient(config.acc);
const lmu = new LmuClient(config.lmu || {});
const accShm = new AccSharedMemory({ intervalMs: 33 });
const wsSecurePort = (config.ws && config.ws.securePort) || 8766;
const ws = new WsBroadcaster(config.ws.port, (count) => {
  connectedClients = count;
  printStatus();
}, {
  wssPort: tlsCert ? wsSecurePort : null,
  tls: tlsCert ? { cert: tlsCert.cert, key: tlsCert.key } : null,
});

// Forward physics telemetry to all connected clients.
accShm.on('live_telemetry', (data) => {
  ws.broadcast('live_telemetry', data, 'acc');
});

// ─── Wire sim events → WebSocket ────────────────────────────────

function wireClient(client, source) {
  client.on('connection_status', (data) => {
    if (data.connected) {
      activeSim = source;
      lastConnectionError = null;
      if (source === 'acc') {
        accRestartNeeded = false; // ACC came online, they restarted it
        // Spin up shared memory reader for live telemetry (gauges).
        if (!accShm.isAvailable()) accShm.start();
      }
      carLapCounts.clear();
    } else {
      if (activeSim === source) activeSim = null;
      if (source === 'acc') accShm.stop();
      if (data.message) {
        lastConnectionError = `[${source.toUpperCase()}] ${data.message}`;
      }
    }
    printStatus();
    ws.broadcast('connection_status', data, source);
  });

  client.on('track_data', (data) => {
    ws.broadcast('track_data', data, source);
  });

  client.on('realtime_update', (data) => {
    ws.broadcast('session_info', data, source);
  });

  client.on('realtime_car_update', (data) => {
    const now = Date.now();

    // ACC bridge handles lap detection here; LMU client handles it internally
    if (source === 'acc') {
      const prevLaps = carLapCounts.get(data.carIndex) || 0;
      if (data.laps > prevLaps && prevLaps > 0 && data.lastLap) {
        ws.broadcast('lap_completed', {
          carIndex: data.carIndex,
          driverName: data.driverName,
          lapNumber: data.laps,
          laptimeMs: data.lastLap.laptimeMs,
          splits: data.lastLap.splits,
          isPersonalBest: false,
          position: data.position,
          gapAhead: data.gapAhead,
          gapBehind: data.gapBehind,
        }, source);
      }
      carLapCounts.set(data.carIndex, data.laps);
    }

    // Throttle continuous updates
    if (now - lastRealtimeBroadcast >= throttleMs) {
      lastRealtimeBroadcast = now;
      ws.broadcast('realtime_car_update', data, source);
    }
  });

  client.on('lap_completed', (data) => {
    // LMU client emits this directly
    if (source === 'lmu') {
      ws.broadcast('lap_completed', data, source);
    }
  });

  client.on('entry_list_car', (data) => {
    ws.broadcast('entry_list_car', data, source);
  });

  client.on('broadcasting_event', (data) => {
    ws.broadcast('broadcasting_event', data, source);
  });
}

wireClient(acc, 'acc');
wireClient(lmu, 'lmu');

// ─── Pretty console output ──────────────────────────────────────
function simLabel() {
  if (activeSim === 'acc') return '● Assetto Corsa Competizione';
  if (activeSim === 'lmu') return '● Le Mans Ultimate';
  return '○ Scanning for ACC or LMU...';
}

let firstStatusPrinted = false;
let everConnected = false;
function printStatus() {
  if (activeSim) everConnected = true;
  // Only clear the screen once we've actually connected to a sim. While
  // the user is still troubleshooting (no sim yet), keep all boot logs and
  // [ACC]/[LMU] probe results visible — clearing them is what made the
  // earlier "I don't see any [LMU] lines" complaint.
  if (firstStatusPrinted && everConnected) {
    console.clear();
  }
  firstStatusPrinted = true;
  console.log('');
  console.log('  ╔══════════════════════════════════════════════╗');
  console.log('  ║           Pod1um Bridge v2.0                 ║');
  console.log('  ║       ACC + Le Mans Ultimate                 ║');
  console.log('  ╚══════════════════════════════════════════════╝');
  console.log('');
  console.log(`  Sim:           ${simLabel()}`);
  console.log(`  Phone app:     ${connectedClients > 0 ? `● ${connectedClients} device(s) connected` : '○ No devices connected'}`);
  if (accRestartNeeded && !activeSim) {
    console.log('');
    console.log('  ⚠ ACC broadcasting was off. Restart ACC for changes to apply.');
  }
  if (lastConnectionError) {
    console.log('');
    console.log(`  ⚠ Last error: ${lastConnectionError}`);
  }
  console.log('');
  if (webServerRunning) {
    console.log('  ┌───────────────────────────────────────────────┐');
    console.log('  │  Open the app on your phone:                  │');
    console.log('  │                                               │');
    console.log(`  │  http://${localIP}:${webPort}`.padEnd(50) + '│');
    if (tlsCert) {
      console.log(`  │  https://${localIP}:${webSecurePort}  (mic + TTS)`.padEnd(50) + '│');
    }
    console.log('  │                                               │');
    console.log('  │  The bridge connection is automatic.          │');
    console.log('  └───────────────────────────────────────────────┘');
  } else {
    console.log('  ┌───────────────────────────────────────────────┐');
    console.log('  │  No web/ folder found next to the bridge.     │');
    console.log('  │  Use the GitHub Pages URL instead, or         │');
    console.log('  │  place the Flutter web build in a web/ folder.│');
    console.log('  │                                               │');
    console.log('  │  WebSocket for external apps:                 │');
    console.log(`  │  ws://${localIP}:${config.ws.port}`.padEnd(50) + '│');
    console.log('  └───────────────────────────────────────────────┘');
  }
  console.log('');
  console.log('  Start ACC or LMU, then this bridge will');
  console.log('  auto-detect and connect.');
  console.log('');
  console.log('  Keep this window open while racing.');
  console.log('  Close it when you\'re done.');
  console.log('');
}

// ─── Start ──────────────────────────────────────────────────────
console.log('[Bridge] Starting Pod1um Bridge v2.0');
console.log(`[Bridge] Local IP: ${localIP}`);
switch (accAutoCfg.action) {
  case 'created':
    console.log(`[ACC-Config] Created ACC broadcasting.json at ${accAutoCfg.configPath}`);
    break;
  case 'updated':
    console.log(`[ACC-Config] Updated ACC broadcasting.json at ${accAutoCfg.configPath}`);
    break;
  case 'rewrote-corrupt':
    console.log(`[ACC-Config] Rewrote corrupt broadcasting.json at ${accAutoCfg.configPath}`);
    break;
  case 'unchanged':
    console.log(`[ACC-Config] Using existing ACC config: ${accAutoCfg.configPath}`);
    break;
  case 'skipped':
    console.log(`[ACC-Config] No ACC install detected — using bridge defaults`);
    break;
  case 'read-failed':
    console.log(`[ACC-Config] Could not read broadcasting.json (${accAutoCfg.skipReason}) — using bridge defaults`);
    break;
}
if (accAutoCfg.requiresAccRestart) {
  console.log('[ACC-Config] ⚠ ACC broadcasting was disabled. Fixed.');
  console.log('[ACC-Config] ⚠ If ACC is currently running, please RESTART it for changes to take effect.');
}
console.log(`[Bridge] ACC target: ${config.acc.host}:${config.acc.port} (password: ${config.acc.connectionPassword ? '***set***' : '(empty)'})`);
console.log(`[Bridge] LMU target: ${(config.lmu && config.lmu.host) || '127.0.0.1'}:${(config.lmu && config.lmu.port) || 6397}`);
console.log(`[Bridge] WebSocket port: ${config.ws.port}${tlsCert ? ` (wss: ${wsSecurePort})` : ''}`);
console.log(`[Bridge] Web server port: ${webPort}${tlsCert ? ` (https: ${webSecurePort})` : ''} (root: ${webRoot || '(none)'})`);
ws.start();
webServerRunning = webServer.start();
acc.connect();
lmu.connect();
// Give the user 2s to read boot logs before status takes over the screen.
setTimeout(printStatus, 2000);

// Keep window open on error
process.on('uncaughtException', (err) => {
  console.error('\n  Something went wrong:', err.message);
  console.error('  Please restart the bridge.');
});

process.on('SIGINT', () => {
  acc.disconnect();
  lmu.disconnect();
  accShm.stop();
  ws.stop();
  process.exit(0);
});

process.on('SIGTERM', () => {
  acc.disconnect();
  lmu.disconnect();
  accShm.stop();
  ws.stop();
  process.exit(0);
});
