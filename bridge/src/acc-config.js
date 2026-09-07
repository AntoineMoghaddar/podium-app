const fs = require('fs');
const path = require('path');
const os = require('os');

// ACC writes broadcasting config to:
//   %USERPROFILE%\Documents\Assetto Corsa Competizione\Config\broadcasting.json
// On systems with OneDrive Documents redirect, the path lives under OneDrive.
const ACC_SUBPATH = path.join('Assetto Corsa Competizione', 'Config', 'broadcasting.json');

function findAccConfigPath() {
  const home = os.homedir();
  const candidates = [
    path.join(home, 'Documents', ACC_SUBPATH),
    path.join(home, 'OneDrive', 'Documents', ACC_SUBPATH),
    // Some users redirect Documents to a custom location via USERPROFILE\Documents shell folder.
    // Best-effort: if neither exists, we'll create at the standard Documents location below.
  ];
  for (const p of candidates) {
    if (fs.existsSync(p)) return { path: p, exists: true };
  }
  return { path: candidates[0], exists: false };
}

// Reads ACC's broadcasting.json and returns the values the bridge should use
// for its UDP target. If the file is missing, creates it with sane defaults
// (port 9000, empty password). If it has updListenerPort=0 (broadcasting
// disabled), fixes it. Returns { port, connectionPassword, commandPassword,
// requiresAccRestart, configPath, action }.
function autoConfigureAcc({ defaultPort = 9000, defaultConnectionPassword = '', defaultCommandPassword = '' } = {}) {
  const { path: cfgPath, exists } = findAccConfigPath();

  if (!exists) {
    // ACC hasn't created its config yet. Try to create one.
    try {
      fs.mkdirSync(path.dirname(cfgPath), { recursive: true });
      const fresh = {
        updListenerPort: defaultPort,
        connectionPassword: defaultConnectionPassword,
        commandPassword: defaultCommandPassword,
      };
      fs.writeFileSync(cfgPath, JSON.stringify(fresh, null, 2));
      return {
        port: defaultPort,
        connectionPassword: defaultConnectionPassword,
        commandPassword: defaultCommandPassword,
        requiresAccRestart: false,
        configPath: cfgPath,
        action: 'created',
      };
    } catch (e) {
      // Couldn't create — likely ACC isn't installed. Fall back to defaults.
      return {
        port: defaultPort,
        connectionPassword: defaultConnectionPassword,
        commandPassword: defaultCommandPassword,
        requiresAccRestart: false,
        configPath: null,
        action: 'skipped',
        skipReason: e.message,
      };
    }
  }

  let raw;
  try {
    raw = fs.readFileSync(cfgPath, 'utf-8');
  } catch (e) {
    return {
      port: defaultPort,
      connectionPassword: defaultConnectionPassword,
      commandPassword: defaultCommandPassword,
      requiresAccRestart: false,
      configPath: cfgPath,
      action: 'read-failed',
      skipReason: e.message,
    };
  }

  let accCfg;
  try {
    accCfg = JSON.parse(raw);
  } catch (e) {
    // Corrupt JSON — overwrite with defaults.
    accCfg = {
      updListenerPort: defaultPort,
      connectionPassword: defaultConnectionPassword,
      commandPassword: defaultCommandPassword,
    };
    fs.writeFileSync(cfgPath, JSON.stringify(accCfg, null, 2));
    return {
      port: defaultPort,
      connectionPassword: defaultConnectionPassword,
      commandPassword: defaultCommandPassword,
      requiresAccRestart: true,
      configPath: cfgPath,
      action: 'rewrote-corrupt',
    };
  }

  let modified = false;
  let requiresAccRestart = false;

  // Broadcasting disabled (port 0 or missing) — fix it.
  if (!accCfg.updListenerPort || accCfg.updListenerPort === 0) {
    accCfg.updListenerPort = defaultPort;
    modified = true;
    requiresAccRestart = true;
  }
  if (accCfg.connectionPassword === undefined || accCfg.connectionPassword === null) {
    accCfg.connectionPassword = defaultConnectionPassword;
    modified = true;
  }
  if (accCfg.commandPassword === undefined || accCfg.commandPassword === null) {
    accCfg.commandPassword = defaultCommandPassword;
    modified = true;
  }

  if (modified) {
    fs.writeFileSync(cfgPath, JSON.stringify(accCfg, null, 2));
  }

  return {
    port: accCfg.updListenerPort,
    connectionPassword: accCfg.connectionPassword || '',
    commandPassword: accCfg.commandPassword || '',
    requiresAccRestart,
    configPath: cfgPath,
    action: modified ? 'updated' : 'unchanged',
  };
}

module.exports = { autoConfigureAcc, findAccConfigPath };
