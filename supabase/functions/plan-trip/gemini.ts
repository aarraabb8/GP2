// One call to the Gemini API (Google AI Studio). No Deno API here, so it can
// be tested on its own. https://aistudio.google.com/api-reference/generate-content
import type { Reply } from "./core.ts";

export class GeminiError extends Error {
  constructor(readonly status: number) {
    super(`gemini ${status}`);
  }
}

const REFUSED = ["SAFETY", "PROHIBITED_CONTENT", "BLOCKLIST", "SPII", "RECITATION"];

export async function askGemini(o: { key: string; model: string; system: string; schema: unknown; user: string; fetcher?: typeof fetch; base?: string }): Promise<Reply> {
  const url = `${o.base ?? "https://generativelanguage.googleapis.com"}/v1beta/models/${encodeURIComponent(o.model)}:generateContent`;
  const call = () =>
    (o.fetcher ?? fetch)(url, {
      method: "POST",
      headers: { "Content-Type": "application/json", "x-goog-api-key": o.key },
      signal: AbortSignal.timeout(50_000),
      body: JSON.stringify({
        systemInstruction: { parts: [{ text: o.system }] },
        contents: [{ role: "user", parts: [{ text: o.user }] }],
        generationConfig: {
          responseMimeType: "application/json",
          responseJsonSchema: o.schema,
          maxOutputTokens: 16000,
          thinkingConfig: { thinkingLevel: "MEDIUM" },
        },
        store: false,
      }),
    });
  let res = await call();
  if (res.status === 500 || res.status === 503) {
    await res.body?.cancel();
    res = await call();
  }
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
