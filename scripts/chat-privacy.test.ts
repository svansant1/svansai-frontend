import assert from "node:assert/strict";
import test from "node:test";

process.env.NEXT_PUBLIC_SUPABASE_URL = "https://privacy-test.supabase.co";
process.env.NEXT_PUBLIC_SUPABASE_ANON_KEY = "public-test-key";
process.env.SUPABASE_SERVICE_ROLE_KEY = "server-test-key";
const requests: string[] = [];
const keys: Array<string | null> = [];
globalThis.fetch = async (input, init) => {
  const url = typeof input === "string" ? input : input instanceof URL ? input.href : input.url;
  requests.push(url);
  if (url === "/api/engagement/views") return Response.json({ count: 321 });
  const headers = new Headers(init?.headers ?? (input instanceof Request ? input.headers : undefined));
  keys.push(headers.get("apikey"));
  if (url.endsWith("/rpc/sv_public_visitor_count")) return Response.json(321);
  return Response.json([]);
};

test("visitor counter requests only an aggregate, never visitor records", async () => {
  const { getTotalViews } = await import("../lib/db/engagement");
  requests.length = 0;
  assert.equal(await getTotalViews(), 321);
  assert.deepEqual(requests, ["/api/engagement/views"]);
});

test("visitor deduplication never queries public tracking records", async () => {
  const { hasVisitorBeenCounted } = await import("../lib/db/engagement");
  requests.length = 0;
  assert.equal(await hasVisitorBeenCounted("fixture"), false);
  assert.equal(requests.length, 0);
});

test("server knowledge survives removal of browser table grants", async () => {
  const { getLearnedKnowledge } = await import("../lib/ai/knowledge-learning");
  requests.length = 0;
  await getLearnedKnowledge("fixture");
  assert.equal(requests.length, 1);
  assert.match(requests[0], /learned_knowledge/);
  assert.equal(keys.at(-1), "server-test-key", "private knowledge must use server credentials");
});

test("public counter endpoint returns only a count through the private aggregate", async () => {
  const { GET } = await import("../app/api/engagement/views/route");
  requests.length = 0;
  const response = await GET();
  assert.equal(response.status, 200);
  assert.deepEqual(await response.json(), { count: 321 });
  assert.match(requests[0], /rpc\/sv_public_visitor_count$/);
  assert.equal(keys.at(-1), "server-test-key");
});

test("missing server credentials fail closed without an anonymous fallback", async () => {
  const { GET } = await import("../app/api/engagement/views/route");
  delete process.env.SUPABASE_SERVICE_ROLE_KEY;
  requests.length = 0;
  try {
    const response = await GET();
    assert.equal(response.status, 503);
    assert.deepEqual(await response.json(), { error: "Visitor count unavailable." });
    assert.equal(requests.length, 0);
  } finally {
    process.env.SUPABASE_SERVICE_ROLE_KEY = "server-test-key";
  }
});
