import { serverDatabase } from "@/lib/db/server";

export const dynamic = "force-dynamic";
export async function GET() {
  try {
    const { data, error } = await serverDatabase().rpc("sv_public_visitor_count");
    const count = Number(data);
    if (error || data === null || !Number.isSafeInteger(count) || count < 0) {
      throw new Error("Visitor count unavailable.");
    }
    return Response.json({ count }, { headers: { "Cache-Control": "public, max-age=30, s-maxage=30" } });
  } catch {
    return Response.json({ error: "Visitor count unavailable." }, { status: 503, headers: { "Cache-Control": "no-store" } });
  }
}
