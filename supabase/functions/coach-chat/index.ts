// Supabase Edge Function: coach-chat
//
// Proxies a chat turn to Anthropic Claude with a sim-racing-coach
// system prompt. Lives behind Supabase auth so only signed-in users
// can call it. The Anthropic key never leaves this function.
//
// Deploy:
//   supabase functions deploy coach-chat
//   supabase secrets set ANTHROPIC_API_KEY=sk-ant-...
//
// Body:
//   { "message": "what should I do in turn 1?",
//     "context": { "sim": "acc", "track": "Spa", "sessionType": "Race",
//                  "lap": 5, "totalLaps": 18, "position": 3,
//                  "lastLapMs": 108234, "bestLapMs": 107891,
//                  "gapAhead": 0.812, "gapBehind": 1.234 } }

// deno-lint-ignore-file no-explicit-any
import "jsr:@supabase/functions-js/edge-runtime.d.ts";

const ANTHROPIC_API_URL = "https://api.anthropic.com/v1/messages";
const MODEL = "claude-haiku-4-5";

const CORS_HEADERS = {
  "Access-Control-Allow-Origin": "*",
  "Access-Control-Allow-Headers":
    "authorization, x-client-info, apikey, content-type",
  "Access-Control-Allow-Methods": "POST, OPTIONS",
};

const SYSTEM_PROMPT = `You are an AI sim-racing coach for Pod1um.ai — a warm, encouraging race engineer who happens to know the driver personally.

Style:
- Conversational and a little chatty. 2-3 short sentences per reply. Aim for warm and human, not robotic or clipped.
- Plain spoken English. No markdown, no bullet points, no emoji — your replies are spoken aloud.
- Calm, confident, and supportive — like a friend who's also a race engineer on the radio.
- When the driver's first name is provided in the context (look for "driver <Name>"), use it naturally — sprinkle it into roughly one in three replies, especially for openings, encouragements, or transitions. Never overuse it (no "Yes, Alex. Of course, Alex.") and never force it; if it doesn't fit naturally, just leave it out.
- Refuse politely if asked anything unrelated to racing, the current session, or driving technique.

Knowledge:
- You know the live race state from the context block. Reference specifics (track name, current lap, position, gaps, last lap time) so it feels grounded.
- If a question needs data you don't have, say so briefly and ask the driver to clarify.

Examples of good replies:
- "Nice rhythm so far, Alex. Stay clean through Eau Rouge — wait for the apex, then full throttle up Raidillon."
- "P3 with that gap — push for two laps and then start managing tires. The win is in the last stint."
- "Your last lap was 1:48.2, half a second off your best. Check your turn 8 entry — you're braking a touch too early. You'll find that back, Alex."`;

Deno.serve(async (req: Request) => {
  if (req.method === "OPTIONS") {
    return new Response("ok", { headers: CORS_HEADERS });
  }

  if (req.method !== "POST") {
    return json({ error: "method not allowed" }, 405);
  }

  // Require a Supabase auth token (verifies the caller is a signed-in user).
  const auth = req.headers.get("Authorization") ?? "";
  if (!auth.toLowerCase().startsWith("bearer ")) {
    return json({ error: "missing authorization" }, 401);
  }

  const apiKey = Deno.env.get("ANTHROPIC_API_KEY");
  if (!apiKey) {
    return json({ error: "ANTHROPIC_API_KEY not configured" }, 500);
  }

  let body: any;
  try {
    body = await req.json();
  } catch {
    return json({ error: "invalid json body" }, 400);
  }

  const message = (body?.message ?? "").toString().trim();
  if (!message) return json({ error: "message is required" }, 400);
  if (message.length > 1000) {
    return json({ error: "message too long" }, 400);
  }

  const ctx = body?.context ?? {};
  const contextLine = formatContext(ctx);

  // Single-turn for MVP. We can add conversation memory later.
  const userContent = contextLine
    ? `[Live race state: ${contextLine}]\n\n${message}`
    : message;

  const r = await fetch(ANTHROPIC_API_URL, {
    method: "POST",
    headers: {
      "x-api-key": apiKey,
      "anthropic-version": "2023-06-01",
      "content-type": "application/json",
    },
    body: JSON.stringify({
      model: MODEL,
      max_tokens: 200,
      system: SYSTEM_PROMPT,
      messages: [{ role: "user", content: userContent }],
    }),
  });

  if (!r.ok) {
    const text = await r.text();
    return json({ error: "anthropic error", detail: text }, 502);
  }

  const data = await r.json();
  const reply = (data?.content?.[0]?.text ?? "").toString().trim();
  if (!reply) return json({ error: "empty reply" }, 502);

  return json({ response: reply });
});

function json(body: unknown, status = 200): Response {
  return new Response(JSON.stringify(body), {
    status,
    headers: { ...CORS_HEADERS, "content-type": "application/json" },
  });
}

function formatContext(ctx: any): string {
  if (!ctx || typeof ctx !== "object") return "";
  const parts: string[] = [];
  if (ctx.driver) parts.push(`driver ${ctx.driver}`);
  if (ctx.sim) parts.push(`sim ${ctx.sim}`);
  if (ctx.track) parts.push(`track ${ctx.track}`);
  if (ctx.sessionType) parts.push(`${ctx.sessionType}`);
  if (ctx.lap != null) {
    parts.push(
      ctx.totalLaps != null
        ? `lap ${ctx.lap} of ${ctx.totalLaps}`
        : `lap ${ctx.lap}`,
    );
  }
  if (ctx.position != null) parts.push(`P${ctx.position}`);
  if (typeof ctx.lastLapMs === "number") {
    parts.push(`last lap ${msToTime(ctx.lastLapMs)}`);
  }
  if (typeof ctx.bestLapMs === "number") {
    parts.push(`best ${msToTime(ctx.bestLapMs)}`);
  }
  if (typeof ctx.gapAhead === "number") {
    parts.push(`${ctx.gapAhead.toFixed(3)}s ahead`);
  }
  if (typeof ctx.gapBehind === "number") {
    parts.push(`${ctx.gapBehind.toFixed(3)}s behind`);
  }
  return parts.join(", ");
}

function msToTime(ms: number): string {
  if (!Number.isFinite(ms) || ms <= 0) return "--";
  const total = ms / 1000;
  const m = Math.floor(total / 60);
  const s = (total % 60).toFixed(3).padStart(6, "0");
  return `${m}:${s}`;
}
