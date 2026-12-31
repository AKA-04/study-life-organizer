// Everything the AI endpoint does, without Supabase or Deno in it, so the
// tests can run it with a stand-in for OpenAI.

import { Buffer } from "node:buffer";
import { Fail, isMap, jobs, type Plan } from "./jobs.ts";

export type Usage = { input: number; output: number };

export type Deps = {
  key: string | undefined;
  model: string;
  smallModel: string;
  effort: string;
  /** The signed-in user's id, or null. Fails with "not_allowed" for a user without AI. */
  user(token: string): Promise<string | null>;
  /** Counts the request. "busy": too many this minute. "limit": today's are used up. */
  begin(user: string, job: string): Promise<number | "busy" | "limit">;
  finish(id: number, usage: Usage, ok: boolean): Promise<void>;
  fetch: typeof fetch;
  wait(ms: number): Promise<void>;
  log(message: string): void;
};

const api = "https://api.openai.com/v1";
const maxBody = 28_000_000;
// Supabase closes a request that stays silent for 150 seconds.
const maxTime = 140_000;

const statuses: Record<string, number> = {
  bad_request: 400, signed_out: 401, not_allowed: 403, too_long: 413, refused: 422, busy: 429, limit: 429, no_credit: 402,
  bad_answer: 502, not_configured: 503,
};

const reply = (body: unknown, status = 200) =>
  new Response(JSON.stringify(body), { status, headers: { "content-type": "application/json" } });

export async function handle(req: Request, d: Deps): Promise<Response> {
  try {
    return await run(req, d);
  } catch (e) {
    const code = e instanceof Fail ? e.code : "server";
    // Never the message of an unknown error to the app, and never user content to the log.
    if (!(e instanceof Fail)) d.log(`failed: ${e instanceof Error ? e.name : "unknown"}`);
    return reply({ error: code }, statuses[code] ?? 500);
  }
}

async function run(req: Request, d: Deps): Promise<Response> {
  if (req.method !== "POST") return reply({ error: "bad_request" }, 405);
  const token = /^Bearer (.+)$/i.exec(req.headers.get("authorization") ?? "")?.[1];
  const user = token ? await d.user(token) : null;
  if (!user) throw new Fail("signed_out");
  if (!d.key) throw new Fail("not_configured");

  if (Number(req.headers.get("content-length") ?? 0) > maxBody) throw new Fail("too_long");
  const raw = await req.text();
  if (raw.length > maxBody) throw new Fail("too_long");
  let body: unknown;
  try {
    body = JSON.parse(raw);
  } catch {
    throw new Fail("bad_request");
  }
  if (!isMap(body) || typeof body.job !== "string" || !isMap(body.input)) throw new Fail("bad_request");
  const { job, input } = body as { job: string; input: Record<string, unknown> };

  // Built first, so a request that can't work doesn't use up the allowance.
  const audio = job === "transcribe" ? readAudio(input) : null;
  if (!audio && !Object.hasOwn(jobs, job)) throw new Fail("bad_request");
  const plan = audio ? null : jobs[job](input);

  const id = await d.begin(user, job);
  if (typeof id !== "number") throw new Fail(id);
  const usage: Usage = { input: 0, output: 0 };
  let ok = false, streaming = false;
  try {
    if (audio) {
      const text = await transcribe(audio, d, req.signal);
      ok = true;
      return reply({ result: { text } });
    }
    if (job === "chat") {
      const r = await openStream(plan!, d, req.signal, (good, u) => d.finish(id, u, good));
      streaming = true;
      return r;
    }
    const result = await answer(plan!, d, req.signal, usage);
    ok = true;
    return reply({ result });
  } finally {
    if (!streaming) await d.finish(id, usage, ok);
  }
}

// OpenAI ------------------------------------------------------------------------------

/** Turns an OpenAI error into one of the app's codes. */
export function codeOf(status: number, error: unknown): string {
  const e = isMap(error) ? error : {};
  const code = String(e.code ?? ""), type = String(e.type ?? "");
  if (
    type === "insufficient_quota" || code === "insufficient_quota" || code === "credit_balance_exhausted" ||
    code === "billing_not_active" || code.endsWith("spend_limit_exceeded") || code === "organization_usage_limit_exceeded"
  ) return "no_credit";
  if (code === "context_length_exceeded") return "too_long";
  if (code === "content_policy_violation" || code === "content_filter") return "refused";
  if (status === 429 || code === "rate_limit_exceeded" || code === "slow_down") return "busy";
  // A wrong key or model name is for the owner of the server to fix.
  if (status === 401 || status === 403 || status === 404) return "not_configured";
  if (status === 413) return "too_long";
  return "server";
}

async function call(path: string, init: () => RequestInit, d: Deps, stop: AbortSignal): Promise<Response> {
  for (let attempt = 0; ; attempt++) {
    let r: Response;
    try {
      const o = init();
      r = await d.fetch(api + path, {
        ...o,
        headers: { ...(o.headers as Record<string, string>), authorization: `Bearer ${d.key}` },
        signal: stop,
      });
    } catch (e) {
      if (stop.aborted || attempt >= 2) throw e;
      await d.wait(1000 * 2 ** attempt);
      continue;
    }
    if (r.ok) return r;
    const body = await r.json().catch(() => null);
    const error = isMap(body) ? body.error : null;
    const code = codeOf(r.status, error);
    if ((code === "busy" || r.status >= 500) && attempt < 2) {
      const after = Number(r.headers.get("retry-after"));
      if (!(after > 20)) {
        await d.wait(after > 0 ? after * 1000 : 1000 * 2 ** attempt);
        continue;
      }
    }
    const e = isMap(error) ? error : {};
    d.log(`openai ${r.status} ${String(e.code ?? e.type ?? "")} ${String(e.param ?? "")}`);
    throw new Fail(code);
  }
}

function request(p: Plan, d: Deps, stream: boolean): () => RequestInit {
  const body = JSON.stringify({
    model: p.small ? d.smallModel : d.model,
    input: p.input,
    max_output_tokens: p.maxTokens,
    store: false,
    stream,
    ...(d.effort ? { reasoning: { effort: d.effort } } : {}),
    ...(p.schema ? { text: { format: { type: "json_schema", name: "answer", strict: true, schema: p.schema } } } : {}),
  });
  return () => ({ method: "POST", headers: { "content-type": "application/json" }, body });
}

function readUsage(r: unknown): Usage {
  const u = isMap(r) && isMap(r.usage) ? r.usage : {};
  return { input: Number(u.input_tokens) || 0, output: Number(u.output_tokens) || 0 };
}

function why(r: unknown): string {
  const d = isMap(r) && isMap(r.incomplete_details) ? r.incomplete_details.reason : "";
  return d === "content_filter" ? "refused" : "bad_answer";
}

async function answer(p: Plan, d: Deps, stop: AbortSignal, usage: Usage): Promise<unknown> {
  const r = await call("/responses", request(p, d, false), d, AbortSignal.any([stop, AbortSignal.timeout(maxTime)]));
  const body = await r.json();
  Object.assign(usage, readUsage(body));
  if (!isMap(body)) throw new Fail("bad_answer");
  if (body.status === "failed") throw new Fail(codeOf(500, body.error));
  if (body.status !== "completed") throw new Fail(why(body));
  let text = "";
  for (const item of Array.isArray(body.output) ? body.output : []) {
    if (item?.type !== "message") continue;
    for (const c of item.content ?? []) {
      if (c?.type === "refusal") throw new Fail("refused");
      if (c?.type === "output_text") text += c.text;
    }
  }
  try {
    const result = JSON.parse(text);
    if (isMap(result)) return result;
  } catch { /* reported below */ }
  throw new Fail("bad_answer");
}

/** Passes the answer on piece by piece. Only a complete answer ends with "done". */
async function openStream(
  p: Plan, d: Deps, gone: AbortSignal, finish: (ok: boolean, u: Usage) => Promise<void>,
): Promise<Response> {
  const stop = new AbortController();
  const signal = AbortSignal.any([gone, stop.signal, AbortSignal.timeout(maxTime)]);
  const upstream = await call("/responses", request(p, d, true), d, signal);
  const encoder = new TextEncoder();
  let closed = false;

  const stream = new ReadableStream<Uint8Array>({
    async start(out) {
      const send = (e: unknown) => {
        if (!closed) out.enqueue(encoder.encode(`data: ${JSON.stringify(e)}\n\n`));
      };
      let usage: Usage = { input: 0, output: 0 }, ok = false, error = "server";
      try {
        for await (const e of events(upstream.body!)) {
          if (e.type === "response.output_text.delta") {
            send({ delta: e.delta });
          } else if (e.type === "response.refusal.delta") {
            error = "refused";
            break;
          } else if (e.type === "response.completed") {
            usage = readUsage(e.response);
            ok = true;
            break;
          } else if (e.type === "response.incomplete") {
            usage = readUsage(e.response);
            error = why(e.response);
            break;
          } else if (e.type === "response.failed") {
            error = codeOf(500, isMap(e.response) ? e.response.error : null);
            break;
          } else if (e.type === "error") {
            error = codeOf(500, isMap(e.error) ? e.error : e);
            break;
          }
        }
      } catch (e) {
        if (!closed) d.log(`stream: ${e instanceof Error ? e.name : "unknown"}`);
      }
      send(ok ? { done: true } : { error });
      stop.abort();
      await finish(ok, usage).catch(() => d.log("usage not saved"));
      if (!closed) out.close();
    },
    cancel() {
      closed = true;
      stop.abort();
    },
  });
  return new Response(stream, { headers: { "content-type": "text/event-stream", "cache-control": "no-cache" } });
}

async function* events(body: ReadableStream<Uint8Array>): AsyncGenerator<Record<string, unknown>> {
  const decoder = new TextDecoder();
  let rest = "";
  for await (const chunk of body as unknown as AsyncIterable<Uint8Array>) {
    rest += decoder.decode(chunk, { stream: true });
    const lines = rest.split("\n");
    rest = lines.pop()!;
    for (const line of lines) {
      if (!line.startsWith("data:")) continue;
      const data = line.slice(5).trim();
      if (data === "[DONE]") return;
      const e = JSON.parse(data);
      if (isMap(e)) yield e;
    }
  }
}

// Speech ----------------------------------------------------------------------------------

const audioTypes = ["flac", "mp3", "mp4", "mpeg", "mpga", "m4a", "ogg", "wav", "webm"];

function readAudio(i: Record<string, unknown>): { file: Blob; name: string } {
  const type = typeof i.name === "string" ? i.name.split(".").pop()!.toLowerCase() : "";
  if (!audioTypes.includes(type) || typeof i.audio !== "string") throw new Fail("bad_request");
  const bytes = Buffer.from(i.audio, "base64");
  if (!bytes.length) throw new Fail("bad_request");
  if (bytes.length > 25 * 1024 * 1024) throw new Fail("too_long");
  return { file: new Blob([bytes]), name: `audio.${type}` };
}

async function transcribe(a: { file: Blob; name: string }, d: Deps, stop: AbortSignal): Promise<string> {
  const r = await call("/audio/transcriptions", () => {
    const body = new FormData();
    body.set("model", "gpt-transcribe");
    body.set("file", a.file, a.name);
    return { method: "POST", body };
  }, d, AbortSignal.any([stop, AbortSignal.timeout(maxTime)]));
  const body = await r.json();
  if (!isMap(body) || typeof body.text !== "string") throw new Fail("bad_answer");
  return body.text;
}
