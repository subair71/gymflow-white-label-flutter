const assert = require("node:assert/strict");
const { managePersonalTraining } = require("../lib/index");
const { getFirestore, Timestamp } = require("firebase-admin/firestore");
module.exports = async function verifyPt() {
  if (
    process.env.GCLOUD_PROJECT !== "demo-gymflow" ||
    !process.env.FIRESTORE_EMULATOR_HOST
  )
    throw Error("Use the demo gym emulator.");
  const db = getFirestore(),
    gym = db.doc("tenants/pt-test");
  const day = 86400000,
    start = Math.ceil((Date.now() + day) / 1800000) * 1800000,
    until = start + day;
  await gym.set({ accessUntil: Timestamp.fromMillis(until) });
  for (const [uid, role] of [
    ["pt-a", "member"],
    ["pt-b", "member"],
    ["pt-coach", "trainer"],
    ["pt-desk", "staff"],
  ]) {
    await db
      .doc("users/" + uid)
      .set({ tenantId: gym.id, role, memberId: uid, name: uid });
    if (role === "member")
      await gym
        .collection("members")
        .doc(uid)
        .set({
          status: "active",
          fullName: uid,
          expiryDate: new Date(until).toISOString(),
        });
  }
  const call = (uid, action, args) =>
    managePersonalTraining.run({ auth: { uid }, data: { action, ...args } });
  const slot = "pt-coach_" + start;
  for (const member of ["pt-a", "pt-b"]) {
    const args = { member, credits: 4, until, requestId: "grant" };
    await call("pt-desk", "issue", args);
    await call("pt-desk", "issue", args);
    await assert.rejects(call(member, "issue", args));
  }
  await call("pt-coach", "open", { start });
  await call("pt-coach", "open", { start });
  const r = await Promise.allSettled(
    ["pt-a", "pt-b"].map((u) => call(u, "reserve", { slot })),
  );
  assert.equal(r.filter((x) => x.status === "fulfilled").length, 1);
  const winner = r[0].status === "fulfilled" ? "pt-a" : "pt-b",
    loser = winner === "pt-a" ? "pt-b" : "pt-a";
  const wallet = gym.collection("ptPackages").doc(winner);
  await call(winner, "reserve", { slot });
  assert.equal((await wallet.get()).get("available"), 3);
  await assert.rejects(call(loser, "cancel", { slot }));
  await assert.rejects(call("pt-coach", "complete", { slot }));
  await call(winner, "cancel", { slot });
  await call(winner, "cancel", { slot });
  assert.equal((await wallet.get()).get("available"), 4);
  await call(loser, "reserve", { slot });
  console.log(
    "PT credit issue, concurrent slots, idempotent reservation, cancellation and refund passed.",
  );
};
