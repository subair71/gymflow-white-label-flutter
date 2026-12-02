const assert = require("node:assert/strict");
if (
  !process.env.FIRESTORE_EMULATOR_HOST ||
  process.env.GCLOUD_PROJECT !== "demo-gymflow"
)
  throw Error("Use the demo-gymflow Firestore emulator.");
const { changeClassBooking } = require("../lib/index");
const { getFirestore, Timestamp } = require("firebase-admin/firestore");
const db = getFirestore();
async function main() {
  const gym = db.doc("tenants/booking-test");
  const future = Timestamp.fromMillis(Date.now() + 86400000);
  await gym.set({ accessUntil: future });
  for (const id of ["red", "blue"]) {
    await db
      .doc("users/" + id)
      .set({ role: "member", memberId: id, tenantId: gym.id });
    await gym
      .collection("members")
      .doc(id)
      .set({
        fullName: id,
        status: "active",
        expiryDate: future.toDate().toISOString(),
      });
  }
  await db.doc("users/booking-desk").set({ role: "staff", tenantId: gym.id });
  const cls = gym.collection("classes").doc("strength");
  await cls.set({ capacity: 1, booked: 0, startsAt: future });
  const call = (uid, action, memberId) =>
    changeClassBooking.run({
      auth: { uid },
      data: { classId: cls.id, action, memberId },
    });
  const results = await Promise.all(
    ["red", "blue"].map((uid) => call(uid, "join")),
  );
  assert.deepEqual(results.map((r) => r.status).sort(), [
    "booked",
    "waitlisted",
  ]);
  const first = results[0].status === "booked" ? "red" : "blue",
    other = first === "red" ? "blue" : "red";
  await call(first, "join");
  assert.equal((await cls.get()).get("booked"), 1);
  await assert.rejects(call(other, "arrive", first));
  await call(first, "cancel");
  assert.equal(
    (await cls.collection("roster").doc(other).get()).get("status"),
    "offered",
  );
  await call(other, "accept");
  await call("booking-desk", "arrive", other);
  assert.equal(
    (await cls.collection("roster").doc(other).get()).get("status"),
    "arrived",
  );
  await assert.rejects(call(other, "cancel"));
  console.log(
    "Concurrent booking, replay, waitlist promotion and attendance passed.",
  );
}
module.exports = main;
if (require.main === module)
  main().catch((e) => {
    console.error(e);
    process.exitCode = 1;
  });
