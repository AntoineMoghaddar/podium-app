const EventEmitter = require('events');

// ─── LMU/rFactor 2 REST API Client ─────────────────────────────
// LMU exposes a REST API at http://localhost:6397/
// We poll it at a configurable interval and emit events
// matching the same format as AccClient.

class LmuClient extends EventEmitter {
  constructor(config) {
    super();
    this.config = config;
    this.baseUrl = `http://${config.host || '127.0.0.1'}:${config.port || 6397}`;
    this.pollInterval = config.pollIntervalMs || 100;
    this.connected = false;
    this.pollTimer = null;
    this.detectTimer = null;

    // State tracking
    this.carLapCounts = new Map();
    this.lastTrackName = null;
    this.lastSessionType = null;
  }

  connect() {
    console.log(`[LMU] Trying to detect LMU at ${this.baseUrl}...`);
    this._startDetection();
  }

  disconnect() {
    if (this.pollTimer) {
      clearInterval(this.pollTimer);
      this.pollTimer = null;
    }
    if (this.detectTimer) {
      clearInterval(this.detectTimer);
      this.detectTimer = null;
    }
    if (this.connected) {
      this.connected = false;
      this.emit('connection_status', { connected: false });
    }
  }

  _startDetection() {
    this._tryConnect();
    this.detectTimer = setInterval(() => {
      if (!this.connected) this._tryConnect();
    }, 5000);
  }

  async _tryConnect() {
    try {
      const res = await fetch(`${this.baseUrl}/rest/watch/sessionInfo`, {
        signal: AbortSignal.timeout(2000),
      });
      if (res.ok) {
        if (!this.connected) {
          this.connected = true;
          console.log('[LMU] Connected to Le Mans Ultimate');
          this.emit('connection_status', {
            connected: true,
            connectionId: 0,
            readOnly: true,
          });

          // Start polling
          this._poll(); // Initial poll
          this.pollTimer = setInterval(() => this._poll(), this.pollInterval);
        }
      }
    } catch (_) {
      // LMU not running
      if (this.connected) {
        this.connected = false;
        this.emit('connection_status', { connected: false });
        if (this.pollTimer) {
          clearInterval(this.pollTimer);
          this.pollTimer = null;
        }
      }
    }
  }

  async _poll() {
    try {
      // Fetch session info and vehicles in parallel
      const [sessionRes, vehiclesRes] = await Promise.all([
        fetch(`${this.baseUrl}/rest/watch/sessionInfo`, { signal: AbortSignal.timeout(1000) }),
        fetch(`${this.baseUrl}/rest/watch/standings`, { signal: AbortSignal.timeout(1000) }),
      ]);

      if (!sessionRes.ok || !vehiclesRes.ok) {
        this._handleDisconnect();
        return;
      }

      const session = await sessionRes.json();
      const standings = await vehiclesRes.json();

      this._processSession(session);
      this._processStandings(standings);
    } catch (e) {
      this._handleDisconnect();
    }
  }

  _handleDisconnect() {
    if (this.connected) {
      this.connected = false;
      this.emit('connection_status', { connected: false });
      if (this.pollTimer) {
        clearInterval(this.pollTimer);
        this.pollTimer = null;
      }
    }
  }

  _processSession(session) {
    // Track data (emit once when track changes)
    const trackName = session.trackName || session.TrackName || '';
    if (trackName && trackName !== this.lastTrackName) {
      this.lastTrackName = trackName;
      this.emit('track_data', {
        trackName,
        trackId: 0,
        trackMeters: Math.round((session.lapDist || session.LapDist || 0) * 1000),
        sectorCount: 3,
      });
    }

    // Session info
    const sessionType = this._mapSessionType(session.session || session.Session || 0);
    const phase = this._mapSessionPhase(session.gamePhase || session.GamePhase || 0);

    this.emit('realtime_update', {
      sessionType,
      phase,
      sessionTimeMs: Math.round((session.currentET || session.CurrentET || 0) * 1000),
      sessionEndTimeMs: Math.round((session.endET || session.EndET || 0) * 1000),
      focusedCarIndex: 0,
      activeCars: session.numVehicles || session.NumVehicles || 0,
      ambientTemp: session.ambientTemp || session.AmbientTemp || null,
      trackTemp: session.trackTemp || session.TrackTemp || null,
      bestSessionLap: null,
    });
  }

  _processStandings(standings) {
    // standings can be an array of vehicles
    const vehicles = Array.isArray(standings) ? standings : (standings.vehicles || standings.Vehicles || []);

    for (const v of vehicles) {
      const carIndex = v.id || v.ID || v.slotId || v.SlotID || 0;
      const position = v.position || v.Place || v.place || 0;
      const laps = v.lapsCompleted || v.LapsCompleted || v.totalLaps || 0;
      const speed = v.speed || v.Speed || 0;
      const gear = v.gear || v.Gear || 0;

      const lastLapTimeMs = this._toMs(v.lastLapTime || v.LastLapTime || -1);
      const bestLapTimeMs = this._toMs(v.bestLapTime || v.BestLapTime || -1);

      const sector1 = this._toMs(v.lastSector1 || v.LastSector1 || v.curSector1 || -1);
      const sector2 = this._toMs(v.lastSector2 || v.LastSector2 || v.curSector2 || -1);
      const sector3 = lastLapTimeMs && sector1 && sector2
        ? lastLapTimeMs - sector1 - sector2
        : null;

      const driverName = v.driverName || v.DriverName || v.fullName || v.FullName || `Car #${carIndex}`;
      const teamName = v.vehicleTeam || v.VehicleTeam || '';
      const splinePosition = v.pathLateral != null
        ? v.pathLateral
        : (v.lapDist != null && v.lapDist >= 0 ? v.lapDist : 0);

      // Emit car update
      this.emit('realtime_car_update', {
        carIndex,
        driverName,
        teamName,
        raceNumber: v.raceNumber || v.RaceNumber || 0,
        position,
        cupPosition: position,
        trackPosition: 0,
        splinePosition: typeof splinePosition === 'number' ? splinePosition : 0,
        laps,
        delta: 0,
        gapAhead: null,
        gapBehind: null,
        currentLap: { laptimeMs: null, splits: [], isValidForBest: true },
        lastLap: {
          laptimeMs: lastLapTimeMs,
          splits: [sector1, sector2, sector3].filter(s => s != null),
          isValidForBest: true,
        },
        bestSessionLap: { laptimeMs: bestLapTimeMs, splits: [], isValidForBest: true },
        speedKmh: speed * 3.6, // m/s to km/h if needed — check unit from API
        gear,
        worldPosX: v.posX || v.PosX || 0,
        worldPosY: v.posZ || v.PosZ || 0,
        carLocation: v.inPits || v.InPits ? 'Pitlane' : 'Track',
      });

      // Detect lap completion
      const prevLaps = this.carLapCounts.get(carIndex) || 0;
      if (laps > prevLaps && prevLaps > 0) {
        this.emit('lap_completed', {
          carIndex,
          driverName,
          lapNumber: laps,
          laptimeMs: lastLapTimeMs,
          splits: [sector1, sector2, sector3].filter(s => s != null),
          isPersonalBest: lastLapTimeMs === bestLapTimeMs,
          position,
          gapAhead: null,
          gapBehind: null,
        });
      }
      this.carLapCounts.set(carIndex, laps);
    }
  }

  _toMs(timeInSeconds) {
    if (timeInSeconds == null || timeInSeconds < 0) return null;
    return Math.round(timeInSeconds * 1000);
  }

  _mapSessionType(type) {
    // rF2 session types
    const map = {
      0: 'Test Day',
      1: 'Practice',
      2: 'Practice',
      3: 'Practice',
      4: 'Practice',
      5: 'Qualifying',
      6: 'Qualifying',
      7: 'Qualifying',
      8: 'Qualifying',
      9: 'Warm Up',
      10: 'Race',
      11: 'Race',
      12: 'Race',
      13: 'Race',
    };
    return map[type] || 'Practice';
  }

  _mapSessionPhase(phase) {
    // rF2 game phases
    const map = {
      0: 'None',
      1: 'None',
      2: 'None',
      3: 'None',
      4: 'None',
      5: 'Session',
      6: 'Session',
      7: 'SessionOver',
      8: 'SessionOver',
      9: 'None',
    };
    return map[phase] || 'None';
  }
}

module.exports = LmuClient;
