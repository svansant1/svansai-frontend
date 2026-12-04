import { env } from "node:process";
import { createClient } from "@supabase/supabase-js";

/** Private server data must never fall back to browser/anonymous credentials. */
export function serverDatabase() {
  if (typeof window !== "undefined") throw new Error("Server database cannot run in a browser.");
  const url = env.NEXT_PUBLIC_SUPABASE_URL;
  const key = env.SUPABASE_SERVICE_ROLE_KEY;
  if (!url || !key) throw new Error("Server database is not configured.");
  return createClient(url, key, {
    auth: { persistSession: false, autoRefreshToken: false, detectSessionInUrl: false },
  });
}
