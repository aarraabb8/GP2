// plan-trip: the AI planner. Signed-in users only.
//
// Secrets (Supabase dashboard, Edge Functions, Secrets), never in the app:
//   GEMINI_API_KEY   required, from Google AI Studio; without it every call
//                    answers 503 and the app uses its own planning rules
//   PLANNER_MODEL    optional, to change the model without a new version
//
// Google's free plan may use what is sent to improve its products, and people
// may read it. Before a public launch the key needs a project with billing.
import { createClient } from "npm:@supabase/supabase-js@2";
import catalog from "./catalog.json" with { type: "json" };
import { answerSchema, type Catalog, makePlan, readRequest, systemPrompt } from "./core.ts";
import { askGemini, GeminiError } from "./gemini.ts";

const cat = catalog as Catalog;
const SYSTEM = systemPrompt(cat);
const SCHEMA = answerSchema(cat);
const MODEL = Deno.env.get("PLANNER_MODEL") || "gemini-3.8-flash";

const cors = {
  "Access-Control-Allow-Origin": "*",
  "Access-Control-Allow-Headers": "authorization, x-client-info, apikey, content-type",
  "Access-Control-Allow-Methods": "POST, OPTIONS",
};
const send = (status: number, body: unknown) =>
  new Response(JSON.stringify(body), { status, headers: { ...cors, "Content-Type": "application/json" } });

Deno.serve(async (req) => {
  if (req.method === "OPTIONS") return new Response("ok", { headers: cors });
  if (req.method !== "POST") return send(405, { error: "bad_request" });

  const db = createClient(Deno.env.get("SUPABASE_URL")!, Deno.env.get("SUPABASE_SERVICE_ROLE_KEY")!, { auth: { persistSession: false } });
  const token = (req.headers.get("Authorization") ?? "").replace(/^Bearer /, "");
  const { data: auth } = await db.auth.getUser(token);
  if (!auth.user) return send(401, { error: "signed_out" });

  const raw = await req.text();
  let body: unknown = null;
  try {
    if (raw.length <= 8000) body = JSON.parse(raw);
  } catch { /* refused below */ }
  const request = readRequest(body, cat);
  if (!request) return send(400, { error: "bad_request" });

  const key = Deno.env.get("GEMINI_API_KEY");
  if (!key) return send(503, { error: "not_ready" });

  const claim = await db.rpc("claim_ai_plan", { p_user: auth.user.id, p_kind: request.kind });
  if (claim.error) {
    console.error("claim_ai_plan", claim.error.code);
    return send(503, { error: "not_ready" });
  }
  if (!claim.data.allowed) return send(429, { error: "limit", reason: claim.data.reason });

  let input = 0, output = 0, done = false;
  try {
    const out = await makePlan(request, cat, async (user) => {
      const reply = await askGemini({ key, model: MODEL, system: SYSTEM, schema: SCHEMA, user });
      input += reply.input;
      output += reply.output;
      return reply;
    });
    done = out.status === 200;
    if (!done) console.error("plan refused", "why" in out ? out.why : "");
    return send(out.status, out.body);
  } catch (e) {
    // Only the kind of error: never the request, the traveller's text or a key.
    const status = e instanceof GeminiError ? e.status : 0;
    console.error("gemini", status || "no answer");
    // Google's own limit for this key: same message as our daily total.
    if (status === 429) return send(429, { error: "limit", reason: "total" });
    return send(502, { error: "failed" });
  } finally {
    await db.rpc("finish_ai_plan", { p_id: claim.data.id, p_ok: done, p_model: MODEL, p_input: input, p_output: output });
  }
});
