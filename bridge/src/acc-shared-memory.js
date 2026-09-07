const EventEmitter = require('events');

// ─── ACC Shared Memory Reader ──────────────────────────────────
// ACC writes physics, graphics, and static data to three named
// shared-memory segments on Windows. We open them via Win32 API,
// read the binary structs at a fixed rate, and emit a unified
// `live_telemetry` event for the Flutter app's gauges.
//
// ACC SDK reference: https://www.assettocorsa.net/forum/index.php?threads/acc-shared-memory-documentation.59965/
//
// This module gracefully no-ops if koffi or the shared memory
// segments are unavailable (ACC not running, non-Windows, etc.).

let koffi = null;
try {
  koffi = require('koffi');
} catch (e) {
  // koffi not available — shared memory will be disabled
}

const PHYSICS_SIZE = 712;   // SPageFilePhysics struct size (we only read first ~32 bytes)
const GRAPHICS_SIZE = 1580; // SPageFileGraphic
const STATIC_SIZE = 820;    // SPageFileStatic

const FILE_MAP_READ = 0x0004;

class AccSharedMemory extends EventEmitter {
  constructor(options = {}) {
    super();
    this.intervalMs = options.intervalMs || 33; // ~30Hz
    this.timer = null;
    this.physicsView = null;
    this.physicsHandle = null;
    this.graphicsView = null;
    this.graphicsHandle = null;
    this.staticView = null;
    this.staticHandle = null;
    this.lastPacketId = -1;
    this.staticData = null;
    this._kernel32 = null;
    this._OpenFileMappingA = null;
    this._MapViewOfFile = null;
    this._UnmapViewOfFile = null;
    this._CloseHandle = null;
    this._available = false;
  }

  start() {
    if (!koffi) {
      console.log('[ACC-Shm] koffi not available — telemetry disabled');
      return false;
    }
    if (process.platform !== 'win32') {
      console.log('[ACC-Shm] Non-Windows platform — telemetry disabled');
      return false;
    }
    if (!this._loadKernel32()) return false;
    if (!this._openSegments()) return false;
    this._readStatic();
    this._available = true;
    console.log('[ACC-Shm] Connected to ACC shared memory');
    this.timer = setInterval(() => this._tick(), this.intervalMs);
    return true;
  }

  stop() {
    if (this.timer) {
      clearInterval(this.timer);
      this.timer = null;
    }
    this._closeSegments();
    this._available = false;
  }

  isAvailable() {
    return this._available;
  }

  _loadKernel32() {
    try {
      this._kernel32 = koffi.load('kernel32.dll');
      // OpenFileMappingA(DWORD desiredAccess, BOOL inheritHandle, LPCSTR name) → HANDLE
      this._OpenFileMappingA = this._kernel32.func(
        '__stdcall',
        'OpenFileMappingA',
        'void *',
        ['uint32', 'int32', 'str']
      );
      // MapViewOfFile(HANDLE, DWORD access, DWORD offHigh, DWORD offLow, SIZE_T bytes) → LPVOID
      this._MapViewOfFile = this._kernel32.func(
        '__stdcall',
        'MapViewOfFile',
        'void *',
        ['void *', 'uint32', 'uint32', 'uint32', 'size_t']
      );
      // UnmapViewOfFile(LPCVOID) → BOOL
      this._UnmapViewOfFile = this._kernel32.func(
        '__stdcall',
        'UnmapViewOfFile',
        'int32',
        ['void *']
      );
      // CloseHandle(HANDLE) → BOOL
      this._CloseHandle = this._kernel32.func(
        '__stdcall',
        'CloseHandle',
        'int32',
        ['void *']
      );
      return true;
    } catch (e) {
      console.log(`[ACC-Shm] Failed to load kernel32 functions: ${e.message}`);
      return false;
    }
  }

  _openMapping(name, size) {
    const handle = this._OpenFileMappingA(FILE_MAP_READ, 0, name);
    if (!handle || koffi.address(handle) === 0n) {
      return null;
    }
    const addr = this._MapViewOfFile(handle, FILE_MAP_READ, 0, 0, size);
    if (!addr || koffi.address(addr) === 0n) {
      this._CloseHandle(handle);
      return null;
    }
    return { handle, addr, size };
  }

  _openSegments() {
    const physics = this._openMapping('Local\\acpmf_physics', PHYSICS_SIZE);
    if (!physics) return false;
    this.physicsHandle = physics.handle;
    this.physicsView = physics.addr;

    // Graphics + static are optional — if they fail, we still get physics.
    const graphics = this._openMapping('Local\\acpmf_graphics', GRAPHICS_SIZE);
    if (graphics) {
      this.graphicsHandle = graphics.handle;
      this.graphicsView = graphics.addr;
    }
    const stat = this._openMapping('Local\\acpmf_static', STATIC_SIZE);
    if (stat) {
      this.staticHandle = stat.handle;
      this.staticView = stat.addr;
    }
    return true;
  }

  _closeSegments() {
    const close = (view, handle) => {
      try { if (view) this._UnmapViewOfFile(view); } catch (_) {}
      try { if (handle) this._CloseHandle(handle); } catch (_) {}
    };
    close(this.physicsView, this.physicsHandle);
    close(this.graphicsView, this.graphicsHandle);
    close(this.staticView, this.staticHandle);
    this.physicsView = this.physicsHandle = null;
    this.graphicsView = this.graphicsHandle = null;
    this.staticView = this.staticHandle = null;
  }

  _readBuffer(view, size) {
    // koffi.decode with a fixed-size byte array gives us a Buffer copy.
    return koffi.decode(view, koffi.array('uint8', size, 'Array'));
  }

  _readStatic() {
    if (!this.staticView) return;
    try {
      const buf = Buffer.from(this._readBuffer(this.staticView, STATIC_SIZE));
      // Static layout (key fields):
      //   wchar_t smVersion[15]   (offset 0,  30 bytes)
      //   wchar_t acVersion[15]   (offset 30, 30 bytes)
      //   int    numberOfSessions (offset 60)
      //   int    numCars          (offset 64)
      //   wchar_t carModel[33]    (offset 68, 66 bytes)
      //   wchar_t track[33]       (offset 134, 66 bytes)
      //   wchar_t playerName[33]  (offset 200, 66 bytes)
      //   wchar_t playerSurname[33] (offset 266, 66 bytes)
      //   wchar_t playerNick[33]  (offset 332, 66 bytes)
      //   int    sectorCount      (offset 398)
      //   float  maxTorque        (offset 402)
      //   float  maxPower         (offset 406)
      //   int    maxRpm           (offset 410)
      //   float  maxFuel          (offset 414)
      this.staticData = {
        carModel: readWString(buf, 68, 33),
        track: readWString(buf, 134, 33),
        playerName: readWString(buf, 200, 33),
        maxRpm: buf.readInt32LE(410),
        maxFuel: buf.readFloatLE(414),
      };
    } catch (e) {
      this.staticData = null;
    }
  }

  _tick() {
    if (!this.physicsView) return;
    try {
      const buf = Buffer.from(this._readBuffer(this.physicsView, 64));
      // Physics layout (first 32 bytes are stable across all ACC versions):
      //   int   packetId   @ 0
      //   float gas        @ 4   (0..1)
      //   float brake      @ 8   (0..1)
      //   float fuel       @ 12
      //   int   gear       @ 16  (0=R, 1=N, 2..=1st...)
      //   int   rpms       @ 20
      //   float steerAngle @ 24  (radians, ~ -1..1 normalized)
      //   float speedKmh   @ 28
      const packetId = buf.readInt32LE(0);
      // Skip duplicate packets — ACC writes ~333Hz, we read 30Hz so dupes are rare
      // but cheap to filter. Also avoids emitting on stale data.
      if (packetId === this.lastPacketId) return;
      this.lastPacketId = packetId;

      const gas = buf.readFloatLE(4);
      const brake = buf.readFloatLE(8);
      const fuel = buf.readFloatLE(12);
      const gear = buf.readInt32LE(16);
      const rpms = buf.readInt32LE(20);
      const steerAngle = buf.readFloatLE(24);
      const speedKmh = buf.readFloatLE(28);

      // Sanity: ACC writes packetId=0 when paused/menus; gas/brake stay at 0.
      // We still emit so the UI can render flat bars.
      this.emit('live_telemetry', {
        packetId,
        throttle: clamp01(gas),
        brake: clamp01(brake),
        gear,
        rpms,
        maxRpms: this.staticData?.maxRpm ?? null,
        steerAngle, // radians — Flutter side normalizes if needed
        speedKmh,
        fuel,
        maxFuel: this.staticData?.maxFuel ?? null,
      });
    } catch (e) {
      // Read failed — likely ACC closed. Emit nothing; the bridge will
      // detect ACC disconnect via the broadcasting client and call stop().
    }
  }
}

// ─── Helpers ────────────────────────────────────────────────────

function clamp01(v) {
  if (typeof v !== 'number' || Number.isNaN(v)) return 0;
  if (v < 0) return 0;
  if (v > 1) return 1;
  return v;
}

// Read a UTF-16LE string of `maxChars` characters, stopping at null terminator.
function readWString(buf, offset, maxChars) {
  let end = offset;
  for (let i = 0; i < maxChars; i++) {
    const code = buf.readUInt16LE(offset + i * 2);
    if (code === 0) break;
    end = offset + (i + 1) * 2;
  }
  return buf.toString('utf16le', offset, end);
}

module.exports = AccSharedMemory;
