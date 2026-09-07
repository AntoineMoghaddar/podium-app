# Pod1um.ai Bridge — Setup gids (NL)

Pod1um.ai Bridge is een Node.js applicatie die live telemetrie uit ACC of Le Mans Ultimate doorstuurt naar de Pod1um web app via WebSocket. Eén `.exe`, geen handmatige config files.

## Build

Vanuit de project root:

```powershell
powershell -File .\rebuild.ps1
```

Output staat in `bridge/dist/`:
- `Pod1umBridge.exe`
- `web/` (Flutter web build)

Deze twee samen zip je voor testers.

## Run

Dubbelklik `Pod1umBridge.exe`. Houd het console-venster open tijdens het racen.

- Eerste keer vraagt Windows Firewall toestemming → **Allow access** (Private én Public).
- De console toont een URL zoals `http://192.168.x.x:3000` — open die URL op telefoon/laptop op **hetzelfde Wi-Fi**.

---

## ACC

De bridge configureert `broadcasting.json` automatisch. Geen handmatige stappen.

Locatie van de file (alleen voor referentie): `Documents\Assetto Corsa Competizione\Config\broadcasting.json`

**Belangrijk**: ACC moet in een sessie zijn (Practice / Qualifying / Race). Vanuit het hoofdmenu stuurt ACC niets.

### Verwachte console-output bij succes

```
[ACC-Config] Using existing ACC config: ...\broadcasting.json
[ACC] UDP socket bound on 0.0.0.0:xxxxx
[ACC] Sending registration to 127.0.0.1:9000...
[ACC] Registered with ACC (id=...)
```

Status panel slaat om naar `● Assetto Corsa Competizione`.

### Veelvoorkomende problemen

| Symptoom | Oorzaak | Oplossing |
|----------|---------|-----------|
| Console zegt "Restart ACC" | Bridge heeft `broadcasting.json` gefixt (port stond op 0) | Sluit ACC, start opnieuw |
| `Registration REJECTED: Wrong connection password` | Oud cached wachtwoord | Sluit ACC, verwijder `broadcasting.json`, herstart bridge |
| Status blijft `○ Scanning for ACC...` | ACC nog niet in een sessie | Laad een track |
| Chinese tekens in error | Oude .exe versie | Draai `rebuild.ps1` opnieuw |

---

## Le Mans Ultimate

LMU's lokale webserver op poort **6397** start **alleen wanneer je in een actieve sessie zit** — vanuit het hoofdmenu is de poort dicht. Geen launch-options of in-game settings nodig. Er bestaat geen `+webUI` flag in LMU (dat was een rFactor 2 dedicated-server vlag — niet van toepassing hier).

### Stap 1 — Laad een sessie en verifieer

1. Start LMU.
2. Begin een **Race Weekend** (Practice / Qualifying / Race) en laad daadwerkelijk in de auto, **of** join een hosted multiplayer sessie en klik op de **Watch** bar (zorg dat "live" geselecteerd is, niet replay).
3. Open in een browser op dezelfde PC:

   ```
   http://localhost:6397/overlays/controlpanel.html
   ```

Drie scenario's:

**A) Pagina laadt** → server draait, door naar Stap 2.

**B) "Site can't be reached" / connection refused** → je zit nog in het hoofdmenu, of LMU is helemaal niet gestart. Laad een sessie en probeer opnieuw. Als je echt in een sessie bent en de pagina nog steeds onbereikbaar is: check firewall / antivirus, of een andere applicatie bezet poort 6397 al.

**C) Pagina laadt maar leeg / 404** → server is up maar gebruikt andere paden. Open `http://localhost:6397/swagger/index.html` voor de lijst en deel die — de bridge probeert nu vijf bekende paden, mogelijk staat de jouwe er niet bij.

### Stap 2 — Run bridge

Met LMU in een sessie en de bridge gestart, verwachte output:

```
[LMU] HTTP server reachable at http://127.0.0.1:6397/ (status 200)
[LMU] Connected — session endpoint: /rest/watch/sessionInfo, standings: ...
```

Status panel slaat om naar `● Le Mans Ultimate`.

> Tip: de bridge probeert om de 5 seconden opnieuw te connecten — je hoeft de bridge niet te herstarten nadat je in LMU een sessie hebt geladen.

### Veelvoorkomende problemen

| Symptoom | Oorzaak | Oplossing |
|----------|---------|-----------|
| `[LMU] No HTTP server at ...` | Niet in een sessie (alleen hoofdmenu), of LMU staat uit | Laad een Race Weekend sessie of join een hosted multiplayer Watch-feed |
| `[LMU] none of the known REST paths responded` | LMU versie met andere paden | Stuur swagger-output (`http://localhost:6397/swagger/index.html`) naar maintainer |

---

## Web app

De bridge serveert de webapp op **twee** URLs — kies HTTPS als je microfoon of TTS-audio wilt gebruiken:

```
http://<PC-IP>:3000     ← geen mic, geen audio (Chrome blokkeert)
https://<PC-IP>:3001    ← mic + TTS-audio werken (aanbevolen)
```

### HTTPS — eerste keer per device

De bridge maakt automatisch een self-signed certificaat aan (cached in `pod1um-cert.pem` naast de .exe). Chrome ziet dit niet als vertrouwd, dus de eerste keer krijg je:

> Deze site is niet veilig

1. Klik **Advanced** (Geavanceerd).
2. Klik **Proceed to <IP> (unsafe)** — dit is veilig op je eigen LAN.
3. Klaar — je hoeft dit per device maar één keer te doen.

### Wanneer welke URL gebruiken

| Use case | URL |
|----------|-----|
| Snelle check, alleen kijken | `http://<PC-IP>:3000` |
| AI Coach moet praten (TTS) | `https://<PC-IP>:3001` |
| Voice chat met coach (later) | `https://<PC-IP>:3001` (verplicht) |

### HTTP-only fallback

Als je echt geen HTTPS kunt gebruiken (bv. cert-warning is geblokkeerd door beleid):

- Open een **incognito** venster en type expliciet `http://` voor het IP, OF
- Chrome → Settings → Privacy & Security → Security → "Always use secure connections" uit, OF
- Gebruik Edge of Firefox.

Op `http://` werkt de coach-stem **alleen** na een tap op de pagina (Chrome autoplay policy).

### Navigatie naar live telemetrie

Home → **Race** knop → kies track → **Start Race** → live race scherm.

Wanneer een sim actief is verschijnt automatisch een tap-bare banner bovenaan elk scherm — direct doorklikken naar live race.

### AI Coach (Phase 1 + 2)

- Microfoon-orb linksboven op home screen.
- Tap = mute / unmute (persistent opgeslagen via shared_preferences).
- Coach spreekt automatisch tijdens sessies: lap-deltas, persoonlijke records, pit in/out, broadcasting events.
- Op web: vereist één klik op de pagina voordat audio toegestaan wordt (Chrome autoplay policy).

### Voice chat met AI Coach (Phase 3)

Naast de orb staat een **robot-knop**. Tik 1× om te activeren — de knop kleurt cyan en luistert naar het wake word "**hey podium**". Daarna stelt de driver een vraag, en de coach antwoordt via TTS.

| Knopstaat | Betekenis |
|----------|-----------|
| Grijs (`smart_toy`) | Voice chat uit. Tik om te activeren. |
| Cyan (`hearing`) | Luistert naar wake word "podium". |
| Groen (`mic`) | Vraag wordt opgenomen. |
| Geel (`...`) | Verzoek loopt naar Claude. |
| Cyan (`graphic_eq`) | Coach spreekt. |

Long-press = direct praten (skipt het wake word).

**Vereisten**:
- HTTPS (`https://<PC-IP>:3001`) — microfoon werkt niet op `http://` over LAN.
- Supabase Edge Function `coach-chat` gedeployd (zie hieronder).
- `ANTHROPIC_API_KEY` ingesteld als Supabase secret.

#### Edge Functions deployen (eenmalig)

Twee functies nodig:

| Function | Doel | Secret |
|----------|------|--------|
| `coach-chat` | Claude proxy voor voice-chat antwoorden | `ANTHROPIC_API_KEY` |
| `coach-tts` | OpenAI TTS proxy — vervangt de robot-stem in Chrome door een natuurlijke stem (`onyx`) | `OPENAI_API_KEY` |

Met de Supabase CLI:

```powershell
supabase login
supabase link --project-ref <jouw-project-ref>
supabase functions deploy coach-chat
supabase functions deploy coach-tts
supabase secrets set ANTHROPIC_API_KEY=sk-ant-xxxxxxxxxxxx
supabase secrets set OPENAI_API_KEY=sk-proj-xxxxxxxxxxxx
```

Via het dashboard (zonder CLI):
1. Project → **Edge Functions** → **Deploy a new function** → naam `coach-chat`. Plak `supabase/functions/coach-chat/index.ts`. Deploy.
2. Idem voor `coach-tts` met `supabase/functions/coach-tts/index.ts`.
3. **Settings → Edge Functions → Secrets** → voeg toe:
   - `ANTHROPIC_API_KEY` = je Claude key (claude.ai/console)
   - `OPENAI_API_KEY` = je OpenAI key (platform.openai.com/api-keys)

#### TTS-stem aanpassen

In `coach-tts/index.ts` wordt standaard `onyx` gebruikt (rustige mannelijke race-engineer-toon). Andere opties: `alloy`, `ash`, `ballad`, `coral`, `echo`, `fable`, `nova`, `sage`, `shimmer`.

Als de Edge Function faalt of `OPENAI_API_KEY` niet gezet is, valt de app automatisch terug op de browser-TTS — dus de coach blijft praten, alleen wat robotachtiger.

---

## Architectuur

```
ACC (UDP 9000)  ──┐
                   ├──► bridge (Pod1umBridge.exe) ──► WebSocket :8765 ──► Flutter web app
LMU (HTTP 6397) ──┘                                └─► HTTP :3000     ──► Flutter web app (statisch geserveerd)
```

- Bridge serveert óók de web app statisch op poort 3000 — geen externe hosting nodig.
- WebSocket op poort 8765 voor live telemetrie.
- Beide computers (PC + telefoon/laptop) moeten op hetzelfde netwerk.

## Firewall

Bij eerste run klikt Windows automatisch de prompt — gewoon **Allow access** kiezen.

Handmatig (bv. server zonder GUI):

```powershell
netsh advfirewall firewall add rule name="Pod1um Bridge" dir=in action=allow protocol=TCP localport=3000,3001,8765,8766
```

## Bestanden & locaties

| Path | Wat |
|------|-----|
| `bridge/src/` | Node.js source |
| `bridge/dist/Pod1umBridge.exe` | Standalone executable |
| `bridge/dist/web/` | Flutter web build |
| `bridge/dist/pod1um-cert.pem` + `pod1um-key.pem` | Auto-gegenereerde HTTPS-cert (mag mee in zip) |
| `lib/` | Flutter source |
| `rebuild.ps1` | Full rebuild script |
| `%USERPROFILE%\Documents\Assetto Corsa Competizione\Config\broadcasting.json` | ACC config (auto-managed) |

## Smoke test voor je distribueert

1. Run `rebuild.ps1` — geen errors.
2. Start `bridge/dist/Pod1umBridge.exe` — boot logs zien er goed uit.
3. Start ACC, laad een sessie — status `● Assetto Corsa Competizione`.
4. Browser naar `http://<jouw-IP>:3000` — login werkt.
5. Race → Live → telemetrie ververst, coach spreekt.
6. Werkt allemaal? Zip `bridge/dist/Pod1umBridge.exe` + `bridge/dist/web/` en stuur door.
