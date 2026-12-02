const { test } = require("node:test");
const assert = require("node:assert/strict");
const { paidUntil } = require("./lib/billing");
const end = "2026-12-02T00:00:00Z";
const grace = "2026-12-05T00:00:00Z";
function info(
  subscription = {},
  entitlements = { pro_gym: { product_identifier: "pro", expires_date: end } },
) {
  return {
    subscriber: {
      entitlements,
      subscriptions: { pro: { store: "play_store", ...subscription } },
    },
  };
}
test("paid period survives cancellation and grace extends access", () => {
  assert.equal(paidUntil(info(), false), Date.parse(end));
  assert.equal(
    paidUntil(info({ grace_period_expires_date: grace }), false),
    Date.parse(grace),
  );
});
test("missing entitlement, wrong store and sandbox are rejected in production", () => {
  assert.equal(paidUntil(info({}, {}), false), 0);
  assert.equal(paidUntil(info({ store: "app_store" }), false), 0);
  assert.equal(paidUntil(info({ is_sandbox: true }), false), 0);
  assert.equal(paidUntil(info({ is_sandbox: true }), true), Date.parse(end));
});
