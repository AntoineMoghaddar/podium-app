// Supabase Edge Function: coach-tts
//
// Proxies a TTS request to OpenAI's speech endpoint and returns the
// raw audio bytes (audio/mpeg). Auth via Supabase JWT so only signed-in
// users can spend the OpenAI quota.
//
// Deploy:
//   supabase functions deploy coach-tts
//   supabase secrets set OPENAI_API_KEY=sk-proj-...
//
// Body:
//   { "text": "P3 on lap 7. Manage the tires.",
//     "voice": "onyx",     // optional — alloy|ash|ballad|coral|echo|
//                          //            fable|onyx|nova|sage|shimmer
//     "model": "tts-1" }   // optional — tts-1|tts-1-hd|gpt-4o-mini-tts

// deno-lint-ignore-file no-explicit-any
import "jsr:@supabase/functions-js/edge-runtime.d.ts";

const OPENAI_TTS_URL = "https://api.openai.com/v1/audio/speech";
const DEFAULT_MODEL = "gpt-4o-mini-tts";
const DEFAULT_VOICE = "coral"; // warm, expressive feminine — friendly engineer
const MAX_INPUT_CHARS = 800;

const CORS_HEADERS = {
  "Access-Control-Allow-Origin": "*",
  "Access-Control-Allow-Headers":
    "authorization, x-client-info, apikey, content-type",
  "Access-Control-Allow-Methods": "POST, OPTIONS",
};

Deno.serve(async (req: Request) => {
  if (req.method === "OPTIONS") {
    return new Response("ok", { headers: CORS_HEADERS });
  }
  if (req.method !== "POST") {
    return jsonError("method not allowed", 405);
  }

  const auth = req.headers.get("Authorization") ?? "";
  if (!auth.toLowerCase().startsWith("bearer ")) {
    return jsonError("missing authorization", 401);
  }

  const apiKey = Deno.env.get("OPENAI_API_KEY");
  if (!apiKey) return jsonError("OPENAI_API_KEY not configured", 500);

  let body: any;
  try {
    body = await req.json();
  } catch {
    return jsonError("invalid json body", 400);
  }

  const text = (body?.text ?? "").toString().trim();
  if (!text) return jsonError("text is required", 400);
  if (text.length > MAX_INPUT_CHARS) {
    return jsonError(`text too long (max ${MAX_INPUT_CHARS} chars)`, 400);
  }

  const voice = sanitizeVoice(body?.voice);
  const model = sanitizeModel(body?.model);

  const r = await fetch(OPENAI_TTS_URL, {
    method: "POST",
    headers: {
      Authorization: `Bearer ${apiKey}`,
      "Content-Type": "application/json",
    },
    body: JSON.stringify({
      model,
      input: text,
      voice,
      response_format: "mp3",
    }),
  });

  if (!r.ok) {
    const detail = await r.text();
    return jsonError(`openai error (${r.status})`, 502, detail);
  }

  // Stream the audio bytes back to the client unchanged.
  const audio = await r.arrayBuffer();
  return new Response(audio, {
    status: 200,
    headers: {
      ...CORS_HEADERS,
      "Content-Type": "audio/mpeg",
      "Cache-Control": "no-store",
    },
  });
});

function sanitizeVoice(v: unknown): string {
  const allowed = new Set([
    "alloy", "ash", "ballad", "coral", "echo",
    "fable", "onyx", "nova", "sage", "shimmer",
  ]);
  if (typeof v === "string" && allowed.has(v)) return v;
  return DEFAULT_VOICE;
}

function sanitizeModel(v: unknown): string {
  const allowed = new Set(["tts-1", "tts-1-hd", "gpt-4o-mini-tts"]);
  if (typeof v === "string" && allowed.has(v)) return v;
  return DEFAULT_MODEL;
}

function jsonError(message: string, status = 400, detail?: string) {
  const body: Record<string, unknown> = { error: message };
  if (detail) body.detail = detail;
  return new Response(JSON.stringify(body), {
    status,
    headers: { ...CORS_HEADERS, "content-type": "application/json" },
  });
}
