const assert = require("node:assert/strict");
const api = require("../lib/index");
const { getFirestore, Timestamp } = require("firebase-admin/firestore");
module.exports = async function branches() {
  if (
    process.env.GCLOUD_PROJECT !== "demo-gymflow" ||
    !process.env.FIRESTORE_EMULATOR_HOST
  )
    throw Error("Use the demo emulator.");
  const db = getFirestore(),
    legacy = db.doc("tenants/alpha"),
    second = db.doc("tenants/riverside");
  const call = (fn, uid, data) => fn.run({ auth: { uid, token: {} }, data });
  const create = {
    action: "create",
    branch: "riverside",
    name: "Riverside",
    requestId: "branch-2",
  };
  await assert.rejects(call(api.changeGymBranch, "staff", create));
  await call(api.changeGymBranch, "owner", create);
  await call(api.changeGymBranch, "owner", create);
  assert.equal((await second.get()).get("accessUntil").toMillis(), 0);
  assert.equal((await second.get()).get("billingSlot"), 2);
  assert.equal((await second.get()).get("billingCustomer"), "alpha");
  assert.equal((await call(api.listGymBranches, "owner", {})).length, 2);
  await assert.rejects(call(api.listGymBranches, "staff", {}));
  await assert.rejects(
    call(api.changeGymBranch, "owner", {
      action: "switch",
      branch: "shop-test",
    }),
  );
  const expiration = Date.now() + 86400000;
  await second.update({ accessUntil: Timestamp.fromMillis(expiration) });
  await assert.rejects(
    call(api.createGymInvite, "owner", { role: "staff", branch: "alpha" }),
  );
  await call(api.changeGymBranch, "owner", {
    action: "switch",
    branch: "alpha",
  });
  assert.equal((await db.doc("users/staff").get()).get("tenantId"), "alpha");
  await legacy.update({ trialUntil: Timestamp.fromMillis(0) });
  const original = global.fetch;
  process.env.REVENUECAT_SERVER_KEY = "emulator-fixture";
  let date = Date.now(),
    entitlements = {
      pro_gym: {
        product_identifier: "main",
        expires_date: new Date(expiration).toISOString(),
      },
    };
  global.fetch = async (url) => {
    assert.equal(url, "https://api.revenuecat.com/v1/subscribers/alpha");
    return {
      ok: true,
      json: async () => ({
        request_date_ms: date,
        subscriber: {
          entitlements,
          subscriptions: {
            main: { store: "play_store" },
            second: { store: "play_store" },
          },
        },
      }),
    };
  };
  try {
    await call(api.refreshGymSubscription, "owner", { branch: "alpha" });
    assert.equal((await legacy.get()).get("subscriptionStatus"), "active");
    assert.equal((await second.get()).get("subscriptionStatus"), "expired");
    date++;
    entitlements = {
      pro_gym_branch_2: {
        product_identifier: "second",
        expires_date: new Date(expiration).toISOString(),
      },
    };
    await call(api.refreshGymSubscription, "owner", { branch: "alpha" });
    assert.equal((await legacy.get()).get("subscriptionStatus"), "expired");
    assert.equal((await second.get()).get("subscriptionStatus"), "active");
    await call(api.changeGymBranch, "owner", {
      action: "switch",
      branch: "riverside",
    });
    await db
      .doc("users/east-staff")
      .set({ role: "staff", tenantId: "riverside" });
    const team = await call(api.branchTeam, "owner", {
      action: "list",
      branch: "riverside",
    });
    assert.deepEqual(
      team.map((t) => t.id),
      ["east-staff"],
    );
    await assert.rejects(
      call(api.branchTeam, "owner", {
        action: "change",
        branch: "riverside",
        user: "staff",
        role: "suspended",
        previous: "staff",
      }),
    );
    await call(api.branchTeam, "owner", {
      action: "change",
      branch: "riverside",
      user: "east-staff",
      role: "suspended",
      previous: "staff",
    });
    assert.equal(
      (await db.doc("users/east-staff").get()).get("role"),
      "suspended",
    );
  } finally {
    global.fetch = original;
  }
  console.log(
    "Legacy owner branch creation, ownership checks, branch switching, stale commands and independent billing refresh passed.",
  );
};
