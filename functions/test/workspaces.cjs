const assert = require("node:assert/strict");
if (
  !process.env.FIRESTORE_EMULATOR_HOST ||
  process.env.GCLOUD_PROJECT !== "demo-gymflow"
)
  throw Error("Use the demo-gymflow Firestore emulator.");
const api = require("../lib/index");
const db = require("firebase-admin").firestore();
const call = (fn, uid, data) =>
  fn.run({ auth: { uid, token: { email: uid + "@example.com" } }, data });
async function main() {
  const tenantId = "alpha";
  const data = {
    tenantId,
    displayName: "Owner",
    brand: {
      gymName: "Alpha",
      branchName: "Main",
      shiftStatus: "Open",
      memberIdPrefix: "GF",
      currencySymbol: "INR",
      localeCode: "en_IN",
      primaryColorHex: 1,
      primaryContainerColorHex: 2,
    },
  };
  await call(api.createGym, "owner", data);
  await call(api.createGym, "owner", data);
  await assert.rejects(call(api.createGym, "other", data));
  const gym = db.doc("tenants/alpha");
  assert.equal((await gym.get()).get("subscriptionStatus"), "trial");
  const { code } = await call(api.createGymInvite, "owner", { role: "staff" });
  await call(api.acceptGymInvite, "staff", { code });
  await call(api.acceptGymInvite, "staff", { code });
  await assert.rejects(call(api.acceptGymInvite, "other", { code }));
  await assert.rejects(call(api.createGymInvite, "staff", { role: "trainer" }));
  await gym.collection("members").doc("m").set({ fullName: "Member" });
  const invite = await call(api.createGymInvite, "owner", {
    role: "member",
    memberId: "m",
  });
  await call(api.acceptGymInvite, "member", { code: invite.code });
  assert.equal((await db.doc("users/member").get()).get("memberId"), "m");
  await call(api.requestAccountDeletion, "member", {});
  await call(api.requestAccountDeletion, "member", {});
  assert.equal(
    (await db.doc("accountDeletionRequests/member").get()).get("status"),
    "pending",
  );
  await gym.update({
    accessUntil: require("firebase-admin").firestore.Timestamp.fromMillis(0),
  });
  await assert.rejects(call(api.createGymInvite, "owner", { role: "staff" }));
  console.log(
    "Workspace onboarding, role invitations, retry, expiry and deletion request checks passed.",
  );
}
main()
  .then(() => require("./class-bookings.cjs")())
  .then(() => require("./personal-training.cjs")())
  .then(() => require("./retail.cjs")())
  .then(() => require("./pause.cjs")())
  .then(() => require("./branches.cjs")())
  .then(() => require("./family-challenge.cjs")())
  .catch((e) => {
    console.error(e);
    process.exitCode = 1;
  });
