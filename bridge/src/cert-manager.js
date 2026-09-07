const fs = require('fs');
const path = require('path');
const os = require('os');

// ─── Self-signed certificate manager ────────────────────────────
// Generates a self-signed cert on first run and caches it next to
// the .exe (or in %APPDATA%\Pod1um as a fallback). Reused across
// runs so users only have to accept the browser warning once per
// device.

let selfsigned = null;
try {
  selfsigned = require('selfsigned');
} catch (_) {
  // selfsigned not available — HTTPS will be disabled
}

const CERT_FILE = 'pod1um-cert.pem';
const KEY_FILE = 'pod1um-key.pem';
const VALIDITY_DAYS = 825; // browser-friendly max for non-CA certs

/**
 * Returns { cert, key } or null if generation/loading failed.
 * Caches to disk so repeat launches reuse the same cert.
 */
function getOrCreateCert(localIPs) {
  if (!selfsigned) return null;

  for (const dir of candidateDirs()) {
    try {
      if (!fs.existsSync(dir)) fs.mkdirSync(dir, { recursive: true });
      const certPath = path.join(dir, CERT_FILE);
      const keyPath = path.join(dir, KEY_FILE);

      // Reuse existing cert if both files are readable.
      if (fs.existsSync(certPath) && fs.existsSync(keyPath)) {
        const cert = fs.readFileSync(certPath, 'utf-8');
        const key = fs.readFileSync(keyPath, 'utf-8');
        if (cert.includes('BEGIN CERTIFICATE') && key.includes('BEGIN')) {
          return { cert, key, dir, generated: false };
        }
      }

      // Otherwise generate a new one.
      const altNames = buildSubjectAltNames(localIPs);
      const attrs = [
        { name: 'commonName', value: 'Pod1um Bridge' },
        { name: 'organizationName', value: 'Pod1um.ai' },
      ];
      const opts = {
        days: VALIDITY_DAYS,
        keySize: 2048,
        algorithm: 'sha256',
        extensions: [
          { name: 'basicConstraints', cA: false },
          {
            name: 'keyUsage',
            keyCertSign: false,
            digitalSignature: true,
            keyEncipherment: true,
          },
          {
            name: 'extKeyUsage',
            serverAuth: true,
          },
          {
            name: 'subjectAltName',
            altNames,
          },
        ],
      };
      const pems = selfsigned.generate(attrs, opts);
      fs.writeFileSync(certPath, pems.cert, 'utf-8');
      fs.writeFileSync(keyPath, pems.private, 'utf-8');
      return { cert: pems.cert, key: pems.private, dir, generated: true };
    } catch (_) {
      // try next directory
    }
  }
  return null;
}

function candidateDirs() {
  const next = [];
  // Prefer the folder containing the .exe (so the cert ships with the bridge)
  try {
    next.push(path.dirname(process.execPath));
  } catch (_) {}
  // Fallback: %APPDATA%\Pod1um
  const appData = process.env.APPDATA || path.join(os.homedir(), 'AppData', 'Roaming');
  next.push(path.join(appData, 'Pod1um'));
  return next;
}

function buildSubjectAltNames(localIPs) {
  // type 2 = DNS, type 7 = IP
  const altNames = [
    { type: 2, value: 'localhost' },
    { type: 2, value: '*.local' },
    { type: 7, ip: '127.0.0.1' },
    { type: 7, ip: '::1' },
  ];
  for (const ip of localIPs || []) {
    if (ip && ip !== '127.0.0.1') altNames.push({ type: 7, ip });
  }
  return altNames;
}

module.exports = { getOrCreateCert };
