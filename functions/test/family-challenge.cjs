const assert = require("node:assert/strict");
const { getFirestore, Timestamp } = require("firebase-admin/firestore");
const api = require("../lib/index"),
  { challengeWeek, countChallengeVisit } = require("../lib/challenges");
module.exports = async function verifyFamilyAndChallenge() {
  if (
    process.env.GCLOUD_PROJECT !== "demo-gymflow" ||
    !process.env.FIRESTORE_EMULATOR_HOST
  )
    throw Error("Use the demo emulator.");
  const db = getFirestore(),
    g = db.doc("tenants/community"),
    now = Date.now(),
    day = 86400000;
  await g.set({
    accessUntil: Timestamp.fromMillis(now + 30 * day),
    currencySymbol: "INR",
  });
  for (const id of ["payer", "relative"]) {
    await g
      .collection("members")
      .doc(id)
      .set({
        fullName: id,
        phone: "",
        status: "active",
        expiryDate: new Date(now + 3 * day).toISOString(),
      });
  }
  await db.doc("users/community-desk").set({ tenantId: g.id, role: "staff" });
  await db
    .doc("users/community-member")
    .set({ tenantId: g.id, role: "member", memberId: "payer" });
  const call = (fn, uid, data) => fn.run({ auth: { uid }, data });
  const link = {
    branch: g.id,
    payer: "payer",
    action: "link",
    member: "relative",
    consent: true,
  };
  await assert.rejects(call(api.manageFamilyPlan, "community-member", link));
  await call(api.manageFamilyPlan, "community-desk", link);
  const pay = {
    payer: "payer",
    action: "renew",
    branch: g.id,
    expectedMembers: ["payer", "relative"],
    id: "r1",
    method: "Cash",
    minor: 120000,
    days: 30,
  };
  await call(api.manageFamilyPlan, "community-desk", pay);
  await call(api.manageFamilyPlan, "community-desk", pay);
  for (const id of pay.expectedMembers)
    assert.equal(
      Date.parse(
        (await g.collection("members").doc(id).get()).get("expiryDate"),
      ),
      now + 33 * day,
    );
  assert.equal((await g.collection("payments").get()).size, 1);
  await call(api.joinGymChallenge, "community-member", {
    action: "join",
    alias: "Lifter",
  });
  const at = Date.now() + 5,
    scores = g
      .collection("challengeWeeks")
      .doc(challengeWeek(at))
      .collection("scores");
  await countChallengeVisit(g.id, "payer", at);
  await countChallengeVisit(g.id, "payer", at);
  const top = (await scores.get()).docs[0].data();
  assert.deepEqual(top, { alias: "Lifter", count: 1 });
  await call(api.joinGymChallenge, "community-member", { action: "leave" });
  assert.equal((await scores.get()).size, 0);
  console.log(
    "Family payment replay and shared expiry, opt-in challenge, private aliases and repeat visits passed.",
  );
};
