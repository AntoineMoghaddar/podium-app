const dgram = require('dgram');
const EventEmitter = require('events');

// ─── ACC Broadcasting Protocol Constants ────────────────────────
const OUTBOUND = {
  REGISTER_COMMAND_APPLICATION: 1,
  UNREGISTER_COMMAND_APPLICATION: 9,
  REQUEST_ENTRY_LIST: 10,
  REQUEST_TRACK_DATA: 11,
};

const INBOUND = {
  1: 'REGISTRATION_RESULT',
  2: 'REALTIME_UPDATE',
  3: 'REALTIME_CAR_UPDATE',
  4: 'ENTRY_LIST',
  5: 'TRACK_DATA',
  6: 'ENTRY_LIST_CAR',
  7: 'BROADCASTING_EVENT',
};

// ─── Binary reader helper ───────────────────────────────────────
class BinaryReader {
  constructor(buffer) {
    this.buf = buffer;
    this.pos = 0;
  }

  readUInt8() {
    const v = this.buf.readUInt8(this.pos);
    this.pos += 1;
    return v;
  }

  readInt16() {
    const v = this.buf.readInt16LE(this.pos);
    this.pos += 2;
    return v;
  }

  readUInt16() {
    const v = this.buf.readUInt16LE(this.pos);
    this.pos += 2;
    return v;
  }

  readInt32() {
    const v = this.buf.readInt32LE(this.pos);
    this.pos += 4;
    return v;
  }

  readUInt32() {
    const v = this.buf.readUInt32LE(this.pos);
    this.pos += 4;
    return v;
  }

  readFloat() {
    const v = this.buf.readFloatLE(this.pos);
    this.pos += 4;
    return v;
  }

  readString() {
    const len = this.readUInt16();
    if (len === 0) return '';
    const str = this.buf.toString('utf16le', this.pos, this.pos + len * 2);
    this.pos += len * 2;
    return str;
  }

  readLap() {
    const laptimeMs = this.readInt32();
    const carIndex = this.readUInt16();
    const driverIndex = this.readUInt16();
    const splitCount = this.readUInt8();
    const splits = [];
    for (let i = 0; i < splitCount; i++) {
      splits.push(this.readInt32());
    }
    const isInvalid = this.readUInt8();
    const isValidForBest = this.readUInt8();
    const isOutLap = this.readUInt8();
    const isInLap = this.readUInt8();

    return {
      laptimeMs: laptimeMs > 0 ? laptimeMs : null,
      carIndex,
      driverIndex,
      splits,
      isValidForBest: isValidForBest === 1,
      isOutLap: isOutLap === 1,
      isInLap: isInLap === 1,
    };
  }

  hasMore() {
    return this.pos < this.buf.length;
  }
}

// ─── Binary writer helper ───────────────────────────────────────
class BinaryWriter {
  constructor() {
    this.parts = [];
  }

  writeUInt8(v) {
    const b = Buffer.alloc(1);
    b.writeUInt8(v);
    this.parts.push(b);
  }

  writeInt32(v) {
    const b = Buffer.alloc(4);
    b.writeInt32LE(v);
    this.parts.push(b);
  }

  writeString(str) {
    const encoded = Buffer.from(str, 'utf16le');
    const lenBuf = Buffer.alloc(2);
    lenBuf.writeUInt16LE(str.length);
    this.parts.push(lenBuf);
    this.parts.push(encoded);
  }

  toBuffer() {
    return Buffer.concat(this.parts);
  }
}

// ─── ACC Client ─────────────────────────────────────────────────
class AccClient extends EventEmitter {
  constructor(config) {
    super();
    this.config = config;
    this.socket = null;
    this.connected = false;
    this.connectionId = null;
    this.entryList = new Map();
    this.reconnectTimer = null;
  }

  connect() {
    this.socket = dgram.createSocket('udp4');

    this.socket.on('message', (msg) => {
      try {
        this._handleMessage(msg);
      } catch (e) {
        // Skip malformed packets
      }
    });

    this.socket.on('error', (err) => {
      console.error('[ACC] UDP error:', err.message);
    });

    this.socket.on('listening', () => {
      this._register();
    });

    this.socket.bind();
  }

  disconnect() {
    if (this.reconnectTimer) {
      clearInterval(this.reconnectTimer);
      this.reconnectTimer = null;
    }
    if (this.socket) {
      try {
        this._sendUnregister();
        this.socket.close();
      } catch (_) {}
      this.socket = null;
    }
    this.connected = false;
  }

  _register() {
    const w = new BinaryWriter();
    w.writeUInt8(OUTBOUND.REGISTER_COMMAND_APPLICATION);
    w.writeUInt8(4); // Broadcasting protocol version
    w.writeString(this.config.displayName || 'Pod1um');
    w.writeString(this.config.connectionPassword || '');
    w.writeInt32(this.config.updateIntervalMs || 100);
    w.writeString(this.config.commandPassword || '');

    const buf = w.toBuffer();
    this.socket.send(buf, 0, buf.length, this.config.port, this.config.host);
  }

  _sendUnregister() {
    const w = new BinaryWriter();
    w.writeUInt8(OUTBOUND.UNREGISTER_COMMAND_APPLICATION);
    if (this.connectionId !== null) {
      w.writeInt32(this.connectionId);
    }
    const buf = w.toBuffer();
    this.socket.send(buf, 0, buf.length, this.config.port, this.config.host);
  }

  _requestEntryList() {
    const w = new BinaryWriter();
    w.writeUInt8(OUTBOUND.REQUEST_ENTRY_LIST);
    w.writeInt32(this.connectionId);
    const buf = w.toBuffer();
    this.socket.send(buf, 0, buf.length, this.config.port, this.config.host);
  }

  _requestTrackData() {
    const w = new BinaryWriter();
    w.writeUInt8(OUTBOUND.REQUEST_TRACK_DATA);
    w.writeInt32(this.connectionId);
    const buf = w.toBuffer();
    this.socket.send(buf, 0, buf.length, this.config.port, this.config.host);
  }

  _handleMessage(msg) {
    const r = new BinaryReader(msg);
    const msgType = r.readUInt8();
    const typeName = INBOUND[msgType];

    switch (typeName) {
      case 'REGISTRATION_RESULT':
        this._onRegistration(r);
        break;
      case 'REALTIME_UPDATE':
        this._onRealtimeUpdate(r);
        break;
      case 'REALTIME_CAR_UPDATE':
        this._onRealtimeCarUpdate(r);
        break;
      case 'ENTRY_LIST':
        this._onEntryList(r);
        break;
      case 'TRACK_DATA':
        this._onTrackData(r);
        break;
      case 'ENTRY_LIST_CAR':
        this._onEntryListCar(r);
        break;
      case 'BROADCASTING_EVENT':
        this._onBroadcastingEvent(r);
        break;
    }
  }

  _onRegistration(r) {
    this.connectionId = r.readInt32();
    const success = r.readUInt8() > 0;
    const readOnly = r.readUInt8() > 0;
    const errMsg = r.readString();

    this.connected = success;

    this.emit('connection_status', {
      connected: success,
      connectionId: this.connectionId,
      readOnly,
      message: errMsg,
    });

    if (success) {
      this._requestEntryList();
      this._requestTrackData();
    }
  }

  _onRealtimeUpdate(r) {
    const eventIndex = r.readUInt16();
    const carIndex = r.readUInt16();
    const sessionType = r.readUInt8();
    const phase = r.readUInt8();
    const sessionTimeMs = r.readFloat();
    const sessionEndTimeMs = r.readFloat();
    const focusedCarIndex = r.readInt32();
    const activeCameraSet = r.readString();
    const activeCamera = r.readString();
    const currentHudPage = r.readString();
    const isReplayPlaying = r.readUInt8();
    let timeOfDay = null;
    let ambientTemp = null;
    let trackTemp = null;
    let bestSessionLap = null;

    if (r.hasMore()) {
      timeOfDay = r.readFloat();
    }
    if (r.hasMore()) {
      ambientTemp = r.readFloat();
    }
    if (r.hasMore()) {
      trackTemp = r.readFloat();
    }
    if (r.hasMore()) {
      // clouds, rainLevel, wetness (skip)
      r.readFloat(); r.readFloat(); r.readFloat();
    }
    if (r.hasMore()) {
      bestSessionLap = r.readLap();
    }

    this.emit('realtime_update', {
      sessionType: this._sessionTypeName(sessionType),
      phase: this._sessionPhaseName(phase),
      sessionTimeMs: Math.round(sessionTimeMs),
      sessionEndTimeMs: Math.round(sessionEndTimeMs),
      focusedCarIndex,
      activeCars: 0, // derived from entry list
      ambientTemp,
      trackTemp,
      bestSessionLap,
    });
  }

  _onRealtimeCarUpdate(r) {
    const carIndex = r.readUInt16();
    const driverIndex = r.readUInt16();
    const driverCount = r.readUInt8();
    const gear = r.readUInt8();
    const worldPosX = r.readFloat();
    const worldPosY = r.readFloat();
    const yaw = r.readFloat();
    const carLocation = r.readUInt8();
    const speedKmh = r.readUInt16();
    const position = r.readUInt16();
    const cupPosition = r.readUInt16();
    const trackPosition = r.readUInt16();
    const splinePosition = r.readFloat();
    const laps = r.readUInt16();
    const delta = r.readInt32();
    const bestSessionLap = r.readLap();
    const lastLap = r.readLap();
    const currentLap = r.readLap();

    const entry = this.entryList.get(carIndex) || {};
    const driverName = entry.drivers?.[0]
      ? `${entry.drivers[0].firstName} ${entry.drivers[0].lastName}`
      : `Car #${carIndex}`;

    this.emit('realtime_car_update', {
      carIndex,
      driverName,
      teamName: entry.teamName || '',
      raceNumber: entry.raceNumber || 0,
      position,
      cupPosition,
      trackPosition,
      splinePosition,
      laps,
      delta,
      gapAhead: null, // ACC broadcast doesn't provide gap directly; computed in Flutter
      gapBehind: null,
      currentLap,
      lastLap,
      bestSessionLap,
      speedKmh,
      gear: gear - 1, // ACC sends 0=R, 1=N, 2=1st, etc.
      worldPosX,
      worldPosY,
      carLocation: this._carLocationName(carLocation),
    });
  }

  _onEntryList(r) {
    this.connectionId = r.readInt32();
    const carCount = r.readUInt16();
    // Individual cars come via ENTRY_LIST_CAR messages
    this.emit('entry_list', { carCount });
  }

  _onEntryListCar(r) {
    const carIndex = r.readUInt16();
    const carModelType = r.readUInt8();
    const teamName = r.readString();
    const raceNumber = r.readInt32();
    const cupCategory = r.readUInt8();
    const currentDriverIndex = r.readUInt8();
    const nationality = r.readUInt16();

    const driverCount = r.readUInt8();
    const drivers = [];
    for (let i = 0; i < driverCount; i++) {
      const firstName = r.readString();
      const lastName = r.readString();
      const shortName = r.readString();
      const category = r.readUInt8();
      const driverNationality = r.readUInt16();
      drivers.push({ firstName, lastName, shortName, category, nationality: driverNationality });
    }

    const car = {
      carIndex,
      carModelType,
      teamName,
      raceNumber,
      cupCategory,
      drivers,
      nationality,
    };
    this.entryList.set(carIndex, car);
    this.emit('entry_list_car', car);
  }

  _onTrackData(r) {
    this.connectionId = r.readInt32();
    const trackName = r.readString();
    const trackId = r.readInt32();
    const trackMeters = r.readInt32();

    // Camera sets (skip)
    const camSetCount = r.readUInt8();
    for (let i = 0; i < camSetCount; i++) {
      r.readString(); // set name
      const camCount = r.readUInt8();
      for (let j = 0; j < camCount; j++) {
        r.readString(); // camera name
      }
    }

    // HUD pages (skip)
    if (r.hasMore()) {
      const hudCount = r.readUInt8();
      for (let i = 0; i < hudCount; i++) {
        r.readString();
      }
    }

    this.emit('track_data', {
      trackName,
      trackId,
      trackMeters,
      sectorCount: 3, // ACC always has 3 sectors
    });
  }

  _onBroadcastingEvent(r) {
    const type = r.readUInt8();
    const message = r.readString();
    const timeMs = r.readInt32();
    const carIndex = r.readInt32();

    this.emit('broadcasting_event', {
      type: this._broadcastEventType(type),
      message,
      carIndex,
      timeMs,
    });
  }

  _sessionTypeName(type) {
    return ['Practice', 'Qualifying', 'Superpole', 'Race'][type] || `Unknown(${type})`;
  }

  _sessionPhaseName(phase) {
    return [
      'None', 'Starting', 'PreFormation', 'FormationLap',
      'PreSession', 'Session', 'SessionOver', 'PostSession', 'ResultUI',
    ][phase] || `Unknown(${phase})`;
  }

  _carLocationName(loc) {
    return ['None', 'Track', 'Pitlane', 'PitEntry', 'PitExit'][loc] || `Unknown(${loc})`;
  }

  _broadcastEventType(type) {
    return [
      'None', 'GreenFlag', 'SessionOver', 'PenaltyCommMsg',
      'Accident', 'LapCompleted', 'BestSessionLap', 'BestPersonalLap',
    ][type] || `Unknown(${type})`;
  }
}

module.exports = AccClient;
