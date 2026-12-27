// travel-chat: explains the assistant's own records in natural language.
// NOT DEPLOYED YET. It needs ai/server/travel_chat_usage.sql, which the team
// has to agree on first (see ai/reports/JORDANSIDE_AI_INTEGRATION_REPORT.md).
//
// The app finds the records on the device and sends their ids; the text of the
// records is read here from knowledge.json, so nobody can feed the model other
// "facts". Signed-in users only, with their own daily limit. plan-trip and its
// limits are not touched. Uses the same GEMINI_API_KEY secret.
import { createClient } from "npm:@supabase/supabase-js@2";
import knowledge from "./knowledge.json" with { type: "json" };
import { askGemini, GeminiError } from "./gemini.ts";
import { answerSchema, checkAnswer, type Fact, readChat, systemPrompt, userText } from "./core.ts";

const facts = new Map((knowledge as unknown as Fact[]).map((f) => [f.id, f]));
// Another model than plan-trip's first one: Google counts free requests per model.
const MODELS = [...new Set([Deno.env.get("CHAT_MODEL") || "gemini-3.8-flash", "gemini-3.5-flash-lite"])];
const cors = {
  "Access-Control-Allow-Origin": "*",
  "Access-Control-Allow-Headers": "authorization, x-client-info, apikey, content-type",
  "Access-Control-Allow-Methods": "POST, OPTIONS",
};
const send = (status: number, body: unknown) => new Response(JSON.stringify(body), { status, headers: { ...cors, "Content-Type": "application/json" } });

Deno.serve(async (req) => {
  if (req.method === "OPTIONS") return new Response("ok", { headers: cors });
  if (req.method !== "POST") return send(405, { error: "bad_request" });
  const db = createClient(Deno.env.get("SUPABASE_URL")!, Deno.env.get("SUPABASE_SERVICE_ROLE_KEY")!, { auth: { persistSession: false } });
  const { data: auth } = await db.auth.getUser((req.headers.get("Authorization") ?? "").replace(/^Bearer /, ""));
  if (!auth.user) return send(401, { error: "signed_out" });

  const raw = await req.text();
  let body: unknown = null;
  try { if (raw.length <= 6000) body = JSON.parse(raw); } catch { /* refused below */ }
  const chat = readChat(body, facts);
  if (!chat) return send(400, { error: "bad_request" });
  const key = Deno.env.get("GEMINI_API_KEY");
  if (!key) return send(503, { error: "not_ready" });
  const claim = await db.rpc("claim_ai_chat", { p_user: auth.user.id });
  if (claim.error) return send(503, { error: "not_ready" });
  if (!claim.data.allowed) return send(429, { error: "limit", reason: claim.data.reason });

  let ok = false, model = MODELS[0], input = 0, output = 0;
  try {
    const reply = await askGemini({
      key, models: MODELS, system: systemPrompt(chat.lang), schema: answerSchema(chat.ids), user: userText(chat, facts),
      deadline: Date.now() + 25_000, perTry: 14_000, pause: 200, failed: (m, s) => console.error("gemini", m, s || "no answer"),
    });
    ({ model, input, output } = reply);
    const out = reply.stop === "end_turn" ? checkAnswer(reply.text, chat, facts) : { ok: false as const, why: String(reply.stop) };
    if (!out.ok) {
      console.error("chat refused", out.why);
      return send(502, { error: "failed" });
    }
    ok = true;
    return send(200, out.body);
  } catch (e) {
    const status = e instanceof GeminiError ? e.status : 0;
    return status === 429 ? send(429, { error: "limit", reason: "total" }) : send(502, { error: "failed" });
  } finally {
    await db.rpc("finish_ai_chat", { p_id: claim.data.id, p_ok: ok, p_model: model, p_input: input, p_output: output });
  }
});
