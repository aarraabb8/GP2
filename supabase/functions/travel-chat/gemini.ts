// The Gemini API (Google AI Studio). No Deno API here, so it can be tested on
// its own. https://aistudio.google.com/api-reference/generate-content
// Copy of ../plan-trip/gemini.ts: functions are deployed one folder at a time.
interface Reply { text: string; stop: string | null; input: number; output: number }

export class GeminiError extends Error {
  constructor(readonly status: number) {
    super(`gemini ${status}`);
  }
}

const REFUSED = ["SAFETY", "PROHIBITED_CONTENT", "BLOCKLIST", "SPII", "RECITATION"];
// Busy, over the limit of this model, down, or too slow (0): another model may answer.
const TRY_NEXT = [0, 429, 500, 503, 504];

interface Ask {
  key: string; models: string[]; system: string; schema: unknown; user: string;
  /** Milliseconds since 1970: give up by then, before the app stops waiting. */
  deadline: number;
  perTry?: number; pause?: number; fetcher?: typeof fetch; base?: string;
  failed?: (model: string, status: number) => void;
}

/** Asks the first model, then the next one when a model is busy or too slow. */
export async function askGemini(o: Ask): Promise<Reply & { model: string }> {
  let last = new GeminiError(0);
  for (const [i, model] of o.models.entries()) {
    if (i) await new Promise((r) => setTimeout(r, o.pause ?? 1000));
    const left = o.deadline - Date.now();
    if (left < 5000) break;
    try {
      return { ...(await once(o, model, Math.min(o.perTry ?? 35_000, left))), model };
    } catch (e) {
      last = e instanceof GeminiError ? e : new GeminiError(0);
      o.failed?.(model, last.status);
      if (!TRY_NEXT.includes(last.status)) throw last;
    }
  }
  throw last;
}

async function once(o: Ask, model: string, timeout: number): Promise<Reply> {
  const res = await (o.fetcher ?? fetch)(`${o.base ?? "https://generativelanguage.googleapis.com"}/v1beta/models/${encodeURIComponent(model)}:generateContent`, {
    method: "POST",
    headers: { "Content-Type": "application/json", "x-goog-api-key": o.key },
    signal: AbortSignal.timeout(timeout),
    body: JSON.stringify({
      systemInstruction: { parts: [{ text: o.system }] },
      contents: [{ role: "user", parts: [{ text: o.user }] }],
      generationConfig: {
        responseMimeType: "application/json",
        responseJsonSchema: o.schema,
        maxOutputTokens: 16000,
      },
      store: false,
    }),
  });
  if (!res.ok) {
    await res.body?.cancel();
    throw new GeminiError(res.status);
  }
  const m = await res.json();
  const c = m.candidates?.[0];
  const u = m.usageMetadata ?? {};
  const text = (c?.content?.parts ?? []).filter((p: { thought?: boolean }) => !p.thought).map((p: { text?: string }) => p.text ?? "").join("");
  const stop = m.promptFeedback?.blockReason || REFUSED.includes(c?.finishReason) ? "refusal" : c?.finishReason === "STOP" ? "end_turn" : c?.finishReason ?? null;
  return { text, stop, input: u.promptTokenCount ?? 0, output: (u.candidatesTokenCount ?? 0) + (u.thoughtsTokenCount ?? 0) };
}
