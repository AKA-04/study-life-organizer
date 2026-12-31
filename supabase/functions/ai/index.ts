// The app's only way to OpenAI. The key is a server secret and never leaves here.

import { createClient } from "@supabase/supabase-js";
import { handle } from "./handler.ts";
import { Fail } from "./jobs.ts";

const env = (name: string) => Deno.env.get(name)?.trim() || undefined;

function serverKey(): string {
  const keys = env("SUPABASE_SECRET_KEYS");
  if (keys) {
    const all = JSON.parse(keys) as Record<string, string>;
    const key = all.default ?? Object.values(all)[0];
    if (key) return key;
  }
  return env("SUPABASE_SERVICE_ROLE_KEY")!;
}

const db = createClient(env("SUPABASE_URL")!, serverKey(), {
  auth: { persistSession: false, autoRefreshToken: false },
});

/** Empty means everyone with an account may use AI. */
const allowed = (env("AI_ALLOWED_EMAILS") ?? "").toLowerCase().split(",").map((s: string) => s.trim()).filter(Boolean);

Deno.serve((req: Request) =>
  handle(req, {
    key: env("OPENAI_API_KEY"),
    model: env("OPENAI_MODEL") ?? "gpt-6.2-sol",
    smallModel: env("OPENAI_MODEL_SMALL") ?? "gpt-6-luna",
    effort: env("OPENAI_EFFORT") ?? "low",
    async user(token) {
      const { data, error } = await db.auth.getUser(token);
      if (error || !data.user) return null;
      const { id, email, email_confirmed_at } = data.user;
      if (allowed.length && !(email_confirmed_at && email && allowed.includes(email.toLowerCase()))) throw new Fail("not_allowed");
      return id;
    },
    async begin(user, job) {
      const { data, error } = await db.rpc("ai_begin", {
        p_user: user,
        p_job: job,
        p_per_minute: Number(env("AI_PER_MINUTE") ?? 15),
        p_per_day: Number(env("AI_PER_DAY") ?? 200),
      });
      if (error) throw new Error("ai_begin");
      return data === null ? "limit" : data === 0 ? "busy" : Number(data);
    },
    async finish(id, usage, ok) {
      await db.from("ai_usage").update({ input_tokens: usage.input, output_tokens: usage.output, ok }).eq("id", id);
    },
    fetch,
    wait: (ms) => new Promise((r) => setTimeout(r, ms)),
    log: (m) => console.error(m),
  })
);
