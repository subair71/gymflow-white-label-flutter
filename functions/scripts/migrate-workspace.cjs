// Run once for each independently verified legacy tenant with Admin credentials.
const admin = require("firebase-admin");
const { paidUntil } = require("../lib/billing");
const [projectId, tenantId, trustedOwnerUid, mode] = process.argv.slice(2);
if (
  !projectId ||
  !/^[\w-]+$/.test(tenantId || "") ||
  !trustedOwnerUid ||
  !["preview", "apply"].includes(mode)
) {
  throw Error(
    "Usage: node scripts/migrate-workspace.cjs PROJECT GYM VERIFIED_OWNER_UID preview|apply",
  );
}
admin.initializeApp({ projectId });
async function migrate() {
  const db = admin.firestore();
  const gym = db.doc("tenants/" + tenantId);
  const [snapshot, owner] = await Promise.all([
    gym.get(),
    db.doc("users/" + trustedOwnerUid).get(),
  ]);
  if (
    !snapshot.exists ||
    snapshot.get("ownerUid") !== trustedOwnerUid ||
    owner.get("tenantId") !== tenantId ||
    owner.get("role") !== "owner"
  )
    throw Error("Review owner assignment before migrating.");
  await admin.auth().getUser(trustedOwnerUid);
  const staff = await db
    .collection("users")
    .where("tenantId", "==", tenantId)
    .get();
  console.log(
    "Verify every authorised role against your offline roster:",
    staff.docs.map((d) => [d.id, d.get("role")]),
  );
  if (!process.env.REVENUECAT_SERVER_KEY)
    throw Error("Set REVENUECAT_SERVER_KEY to verify previous purchases.");
  const result = await fetch(
    "https://api.revenuecat.com/v1/subscribers/" + encodeURIComponent(tenantId),
    {
      headers: { Authorization: "Bearer " + process.env.REVENUECAT_SERVER_KEY },
    },
  );
  if (!result.ok) throw Error("RevenueCat unavailable");
  const info = await result.json();
  const paid = paidUntil(info, false);
  const trial = snapshot.createTime.toMillis() + 14 * 86400000;
  const until = Math.max(paid, trial);
  console.log("Verified access end:", new Date(until).toISOString());
  if (mode === "apply") {
    await gym.update(
      {
        trialUntil: admin.firestore.Timestamp.fromMillis(trial),
        trialEndsAt: new Date(trial).toISOString(),
        accessUntil: admin.firestore.Timestamp.fromMillis(until),
        subscriptionStatus:
          paid > Date.now()
            ? "active"
            : trial > Date.now()
              ? "trial"
              : "expired",
        billingCheckedAtMs: info.request_date_ms,
      },
      { lastUpdateTime: snapshot.updateTime },
    );
  }
}
migrate().catch((e) => {
  console.error(e.message);
  process.exitCode = 1;
});
