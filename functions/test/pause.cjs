const assert = require("node:assert/strict");
const { scheduleMembershipPause } = require("../lib/index");
const { pausedAt } = require("../lib/membership_pause");
const { getFirestore, Timestamp } = require("firebase-admin/firestore");
module.exports = async function verifyPause() {
  if (
    process.env.GCLOUD_PROJECT !== "demo-gymflow" ||
    !process.env.FIRESTORE_EMULATOR_HOST
  )
    throw Error("Use the demo emulator.");
  const db = getFirestore(),
    g = db.doc("tenants/pause-test"),
    day = 86400000,
    now = Date.now(),
    expires = now + 30 * day;
  await g.set({ accessUntil: Timestamp.fromMillis(expires) });
  await db.doc("users/pause-staff").set({ tenantId: g.id, role: "staff" });
  const m = g.collection("members").doc("member");
  await m.set({
    status: "active",
    expiryDate: new Date(expires).toISOString(),
  });
  const data = {
    member: "member",
    id: "once",
    start: now + day,
    end: now + 8 * day,
    extendExpiry: true,
  };
  const call = () =>
    scheduleMembershipPause.run({ auth: { uid: "pause-staff" }, data });
  await call();
  await call();
  const v = (await m.get()).data();
  assert.equal(Date.parse(v.expiryDate), expires + 7 * day);
  assert.equal(pausedAt(v, data.start - 1), false);
  assert.equal(pausedAt(v, data.start), true);
  assert.equal(pausedAt(v, data.end), false);
  console.log(
    "Scheduled pause, resume boundary and idempotent expiry extension passed.",
  );
};
