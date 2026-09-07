const EventEmitter = require('events');

// ─── LMU/rFactor 2 REST API Client ─────────────────────────────
// LMU exposes a REST API at http://localhost:6397/
// We poll it at a configurable interval and emit events
// matching the same format as AccClient.

class LmuClient extends EventEmitter {
  constructor(config) {
    super();
    this.config = config;
    const port = config.port || 6397;
    // LMU's web server may bind to IPv4 only, IPv6 only, or both depending on
    // version / OS. The browser auto-handles dual-stack; Node's fetch() does
    // not. So we probe several base URLs and pin to whichever one responds.
    const explicitHost = config.host;
    this.candidateBaseUrls = explicitHost
      ? [`http://${explicitHost}:${port}`]
      : [
          `http://127.0.0.1:${port}`,
          `http://localhost:${port}`,
          `http://[::1]:${port}`,
        ];
    this.baseUrl = this.candidateBaseUrls[0];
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
    const hostList = this.candidateBaseUrls.map(u => u.replace(/^http:\/\//, '')).join(', ');
    console.log(`[LMU] Trying to detect LMU at ${hostList} (will pin to first that responds)...`);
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

  // Candidate endpoint paths for LMU/rF2 session info — different LMU
  // versions and plugins expose different routes. We pick whichever one
  // returns 200 OK first.
  _sessionInfoCandidates() {
    return [
      '/rest/watch/sessionInfo',
      '/rest/sessions/GetSessionInfo',
      '/rest/sessions/getSessionInfo',
      '/rest/garage/UIScreen',
      '/rest/watch/getStandings',
    ];
  }

  _standingsCandidates() {
    return [
      '/rest/watch/standings',
      '/rest/sessions/GetAllVehicles',
      '/rest/sessions/getAllVehicles',
      '/rest/watch/getStandings',
    ];
  }

  _startDetection() {
    this._tryConnect();
    this.detectTimer = setInterval(() => {
      if (!this.connected) this._tryConnect();
    }, 5000);
  }

  async _tryConnect() {
    // Step 1: probe each candidate host until one responds (handles IPv4/IPv6/
    // localhost dual-stack quirks). Pin the working URL for all later requests.
    let rootRes = null;
    const failures = [];
    for (const candidate of this.candidateBaseUrls) {
      try {
        rootRes = await fetch(`${candidate}/`, {
          signal: AbortSignal.timeout(2000),
        });
        this.baseUrl = candidate;
        break;
      } catch (e) {
        failures.push(`${candidate} → ${this._describeFetchError(e)}`);
      }
    }

    if (!rootRes) {
      if (!this._loggedFirstProbe) {
        this._loggedFirstProbe = true;
        console.log(`[LMU] No HTTP server reachable on any candidate host:`);
        for (const f of failures) console.log(`[LMU]    ${f}`);
        console.log('[LMU]   -> LMU only serves on port 6397 while you are IN a session.');
        console.log('[LMU]      Load a Race Weekend (Practice/Quali/Race) or join a hosted multiplayer Watch.');
        console.log('[LMU]   -> Verify: open http://localhost:6397/overlays/controlpanel.html on this PC.');
      }
      this._handleDisconnect();
      return;
    }

    if (!this._loggedFirstProbe) {
      this._loggedFirstProbe = true;
      console.log(`[LMU] HTTP server reachable at ${this.baseUrl}/ (status ${rootRes.status})`);
    }

    // Step 2: try each known session-info endpoint and use whichever works.
    for (const path of this._sessionInfoCandidates()) {
      try {
        const res = await fetch(`${this.baseUrl}${path}`, {
          signal: AbortSignal.timeout(2000),
        });
        if (res.ok) {
          if (!this.connected) {
            this.sessionPath = path;
            this.standingsPath = await this._pickStandingsPath();
            this.connected = true;
            console.log(`[LMU] Connected — session endpoint: ${path}, standings: ${this.standingsPath || '(none found)'}`);
            this.emit('connection_status', {
              connected: true,
              connectionId: 0,
              readOnly: true,
            });
            this._poll();
            this.pollTimer = setInterval(() => this._poll(), this.pollInterval);
          }
          return;
        }
      } catch (_) {
        // try next candidate
      }
    }
    // None of the candidates worked — server is up but no recognized endpoint.
    if (!this._loggedNoEndpoint) {
      this._loggedNoEndpoint = true;
      console.log(`[LMU] HTTP server is up at ${this.baseUrl} but none of the known REST paths responded.`);
      console.log('[LMU]   -> LMU version may use different endpoints. Open ' + this.baseUrl + '/swagger/index.html');
      console.log('[LMU]      to see what paths your LMU exposes, then tell the maintainer.');
    }
  }

  // Undici wraps the real network error in e.cause. Without unwrapping you
  // just see "fetch failed", which is useless.
  _describeFetchError(e) {
    const cause = e && e.cause;
    if (cause && (cause.code || cause.message)) {
      const code = cause.code ? ` (${cause.code})` : '';
      return `${cause.message || e.message}${code}`;
    }
    return e && e.message ? e.message : String(e);
  }

  async _pickStandingsPath() {
    for (const path of this._standingsCandidates()) {
      try {
        const res = await fetch(`${this.baseUrl}${path}`, {
          signal: AbortSignal.timeout(1500),
        });
        if (res.ok) return path;
      } catch (_) {}
    }
    return null;
  }

  async _poll() {
    if (!this.sessionPath) {
      this._handleDisconnect();
      return;
    }
    try {
      const fetches = [
        fetch(`${this.baseUrl}${this.sessionPath}`, { signal: AbortSignal.timeout(1000) }),
      ];
      if (this.standingsPath) {
        fetches.push(fetch(`${this.baseUrl}${this.standingsPath}`, { signal: AbortSignal.timeout(1000) }));
      }
      const responses = await Promise.all(fetches);
      const sessionRes = responses[0];
      const vehiclesRes = responses[1];

      if (!sessionRes.ok) {
        this._handleDisconnect();
        return;
      }

      const session = await sessionRes.json();
      this._processSession(session);

      if (vehiclesRes && vehiclesRes.ok) {
        const standings = await vehiclesRes.json();
        this._processStandings(standings);
      }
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
