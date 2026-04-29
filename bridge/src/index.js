const fs = require('fs');
const path = require('path');
const os = require('os');
const AccClient = require('./acc-client');
const WsBroadcaster = require('./ws-server');

// ─── Config ─────────────────────────────────────────────────────
// Look for config next to the exe (pkg) or in the project root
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
  // Use defaults — zero config needed
  config = {
    acc: {
      host: '127.0.0.1',
      port: 9000,
      displayName: 'Pod1um',
      connectionPassword: '',
      commandPassword: '',
      updateIntervalMs: 100,
    },
    ws: { port: 8765 },
  };
}

// ─── Detect local IP ────────────────────────────────────────────
function getLocalIP() {
  const interfaces = os.networkInterfaces();
  for (const name of Object.keys(interfaces)) {
    for (const iface of interfaces[name]) {
      if (iface.family === 'IPv4' && !iface.internal) {
        return iface.address;
      }
    }
  }
  return '127.0.0.1';
}

const localIP = getLocalIP();

// ─── State ──────────────────────────────────────────────────────
const carLapCounts = new Map();
let lastRealtimeBroadcast = 0;
const throttleMs = config.acc.updateIntervalMs || 100;
let connectedToACC = false;
let connectedClients = 0;

// ─── Initialize ─────────────────────────────────────────────────
const acc = new AccClient(config.acc);
const ws = new WsBroadcaster(config.ws.port, (count) => {
  connectedClients = count;
  printStatus();
});

// ─── Wire ACC → WebSocket ───────────────────────────────────────
acc.on('connection_status', (data) => {
  connectedToACC = data.connected;
  printStatus();
  ws.broadcast('connection_status', data);
});

acc.on('track_data', (data) => {
  ws.broadcast('track_data', data);
});

acc.on('realtime_update', (data) => {
  ws.broadcast('session_info', data);
});

acc.on('realtime_car_update', (data) => {
  const now = Date.now();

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
    });
  }
  carLapCounts.set(data.carIndex, data.laps);

  if (now - lastRealtimeBroadcast >= throttleMs) {
    lastRealtimeBroadcast = now;
    ws.broadcast('realtime_car_update', data);
  }
});

acc.on('entry_list_car', (data) => {
  ws.broadcast('entry_list_car', data);
});

acc.on('broadcasting_event', (data) => {
  ws.broadcast('broadcasting_event', data);
  if (data.type === 'BestPersonalLap') {
    ws.broadcast('best_personal_lap', { carIndex: data.carIndex });
  }
});

// ─── Pretty console output ──────────────────────────────────────
function printStatus() {
  console.clear();
  console.log('');
  console.log('  ╔══════════════════════════════════════════════╗');
  console.log('  ║           Pod1um ACC Bridge v1.0             ║');
  console.log('  ╚══════════════════════════════════════════════╝');
  console.log('');
  console.log(`  ACC Status:    ${connectedToACC ? '● Connected' : '○ Waiting for ACC...'}`);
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
  console.log('  Keep this window open while racing.');
  console.log('  Close it when you\'re done.');
  console.log('');
}

// ─── Start ──────────────────────────────────────────────────────
ws.start();
acc.connect();
printStatus();

// Keep the window open on error (so non-technical users can read it)
process.on('uncaughtException', (err) => {
  console.error('\n  Something went wrong:', err.message);
  console.error('  Please restart the bridge.');
  // Don't exit — keep window open
});

process.on('SIGINT', () => {
  acc.disconnect();
  ws.stop();
  process.exit(0);
});

process.on('SIGTERM', () => {
  acc.disconnect();
  ws.stop();
  process.exit(0);
});
