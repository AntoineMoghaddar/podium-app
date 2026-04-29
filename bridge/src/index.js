const fs = require('fs');
const path = require('path');
const os = require('os');
const AccClient = require('./acc-client');
const LmuClient = require('./lmu-client');
const WsBroadcaster = require('./ws-server');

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
    ws: { port: 8765 },
  };
}

// ─── Detect local IP ────────────────────────────────────────────
function getLocalIP() {
  const interfaces = os.networkInterfaces();
  for (const name of Object.keys(interfaces)) {
    for (const iface of interfaces[name]) {
      if (iface.family === 'IPv4' && !iface.internal) return iface.address;
    }
  }
  return '127.0.0.1';
}
const localIP = getLocalIP();

// ─── State ──────────────────────────────────────────────────────
let activeSim = null; // 'acc' | 'lmu' | null
let connectedClients = 0;
let lastRealtimeBroadcast = 0;
const throttleMs = config.acc.updateIntervalMs || 100;
const carLapCounts = new Map();

// ─── Initialize ─────────────────────────────────────────────────
const acc = new AccClient(config.acc);
const lmu = new LmuClient(config.lmu || {});
const ws = new WsBroadcaster(config.ws.port, (count) => {
  connectedClients = count;
  printStatus();
});

// ─── Wire sim events → WebSocket ────────────────────────────────

function wireClient(client, source) {
  client.on('connection_status', (data) => {
    if (data.connected) {
      activeSim = source;
      carLapCounts.clear();
    } else if (activeSim === source) {
      activeSim = null;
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

function printStatus() {
  console.clear();
  console.log('');
  console.log('  ╔══════════════════════════════════════════════╗');
  console.log('  ║           Pod1um Bridge v2.0                 ║');
  console.log('  ║       ACC + Le Mans Ultimate                 ║');
  console.log('  ╚══════════════════════════════════════════════╝');
  console.log('');
  console.log(`  Sim:           ${simLabel()}`);
  console.log(`  Phone app:     ${connectedClients > 0 ? `● ${connectedClients} device(s) connected` : '○ No devices connected'}`);
  console.log('');
  console.log('  ┌──────────────────────────────────────────────┐');
  console.log('  │  In the Pod1um app, go to:                   │');
  console.log('  │  Settings > System > ACC Connection           │');
  console.log('  │                                               │');
  console.log(`  │  Host:  ${localIP.padEnd(39)}│`);
  console.log(`  │  Port:  ${String(config.ws.port).padEnd(39)}│`);
  console.log('  │                                               │');
  console.log('  │  Then tap "Connect"                           │');
  console.log('  └──────────────────────────────────────────────┘');
  console.log('');
  console.log('  Start ACC or LMU, then this bridge will');
  console.log('  auto-detect and connect.');
  console.log('');
  console.log('  Keep this window open while racing.');
  console.log('  Close it when you\'re done.');
  console.log('');
}

// ─── Start ──────────────────────────────────────────────────────
ws.start();
acc.connect();
lmu.connect();
printStatus();

// Keep window open on error
process.on('uncaughtException', (err) => {
  console.error('\n  Something went wrong:', err.message);
  console.error('  Please restart the bridge.');
});

process.on('SIGINT', () => {
  acc.disconnect();
  lmu.disconnect();
  ws.stop();
  process.exit(0);
});

process.on('SIGTERM', () => {
  acc.disconnect();
  lmu.disconnect();
  ws.stop();
  process.exit(0);
});
