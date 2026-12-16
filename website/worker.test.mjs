import test from "node:test";
import assert from "node:assert/strict";
import worker from "./worker.mjs";

test("redirects only the legacy domain and preserves the resource", async () => {
  const path = "/docs/example.md?source=readme";
  const old = new Request("https://ocf.pyahu.io" + path);
  const canonical = new Request("https://k8s.pyahu.io" + path);
  const reply = await worker.fetch(old, {});
  assert.equal(reply.status, 308);
  assert.equal(reply.headers.get("location"), canonical.url);
  const env = { ASSETS: { fetch: request => new Response(request.url) } };
  assert.equal(await (await worker.fetch(canonical, env)).text(), canonical.url);
});
