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
import { answerSchema, type Catalog, forRequest, makePlan, readPlaces, readRequest, systemPrompt } from "./core.ts";
import { askGemini, GeminiError } from "./gemini.ts";

const bundled = catalog as Catalog;
const MODEL = Deno.env.get("PLANNER_MODEL") || "gemini-3.5-flash-lite";
// Asked in this order when the one before is busy, over its limit or too slow.
// On 26 Dec 2026 the free plan answered in seconds on flash-lite, and not
// within 35 seconds on the other two.
const MODELS = [...new Set([MODEL, "gemini-3.8-flash", "gemini-3.6-flash"])];

const cors = {
  "Access-Control-Allow-Origin": "*",
  "Access-Control-Allow-Headers": "authorization, x-client-info, apikey, content-type",
  "Access-Control-Allow-Methods": "POST, OPTIONS",
};
const send = (status: number, body: unknown) =>
  new Response(JSON.stringify(body), { status, headers: { ...cors, "Content-Type": "application/json" } });

// The admin's list of places, or the copy above when it cannot be read.
// deno-lint-ignore no-explicit-any
async function places(db: any): Promise<Catalog> {
  const { data, error } = await db.from("planner_places")
    .select("id, name:name_en, name_ar, town, interests, visit_minutes, highlight, less_visited, walk, guide_needed, closed_months, min_age")
    .eq("is_active", true).order("position");
  if (error) console.error("planner_places", error.code);
  const list = readPlaces(data, bundled);
  return list.length ? { ...bundled, places: list } : bundled;
}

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
  const all = await places(db);
  const today = new Date(Date.now() + 3 * 3_600_000).toISOString().slice(0, 10); // Amman
  const request = readRequest(body, all, today);
  if (!request) return send(400, { error: "bad_request" });
  const cat = forRequest(request, all);

  const key = Deno.env.get("GEMINI_API_KEY");
  if (!key) return send(503, { error: "not_ready" });

  const claim = await db.rpc("claim_ai_plan", { p_user: auth.user.id, p_kind: request.kind });
  if (claim.error) {
    console.error("claim_ai_plan", claim.error.code);
    return send(503, { error: "not_ready" });
  }
  if (!claim.data.allowed) return send(429, { error: "limit", reason: claim.data.reason });

  let input = 0, output = 0, done = false, model = MODEL;
  // The app waits 130 seconds.
  const deadline = Date.now() + 115_000;
  try {
    const out = await makePlan(request, cat, async (user) => {
      const reply = await askGemini({
        key, models: MODELS, system: systemPrompt(cat), schema: answerSchema(cat), user, deadline,
        failed: (m, status) => console.error("gemini", m, status || "no answer"),
      });
      model = reply.model;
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
    if (!(e instanceof GeminiError)) console.error("plan-trip", e instanceof Error ? e.name : "error");
    // Google's own limit for this key: same message as our daily total.
    if (status === 429) return send(429, { error: "limit", reason: "total" });
    return send(502, { error: "failed" });
  } finally {
    await db.rpc("finish_ai_plan", { p_id: claim.data.id, p_ok: done, p_model: model, p_input: input, p_output: output });
  }
});
