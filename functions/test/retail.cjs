const assert = require("node:assert/strict");
const { recordRetailSale } = require("../lib/index");
const { getFirestore, Timestamp } = require("firebase-admin/firestore");
module.exports = async function verifyRetail() {
  if (
    process.env.GCLOUD_PROJECT !== "demo-gymflow" ||
    !process.env.FIRESTORE_EMULATOR_HOST
  )
    throw Error("Use the demo gym emulator.");
  const db = getFirestore(),
    gym = db.doc("tenants/shop-test"),
    asset = gym.collection("facilityAssets").doc("bottle");
  await gym.set({
    accessUntil: Timestamp.fromMillis(Date.now() + 86400000),
    currencySymbol: "₹",
  });
  await db.doc("users/shop-desk").set({ role: "staff", tenantId: gym.id });
  await db.doc("users/shop-member").set({ role: "member", tenantId: gym.id });
  await asset.set({ kind: "stock", label: "Water bottle", quantity: 1 });
  const call = (uid, id) =>
    recordRetailSale.run({
      auth: { uid },
      data: {
        id,
        method: "Cash",
        lines: [{ asset: asset.id, quantity: 1, unitMinor: 6000 }],
      },
    });
  await assert.rejects(call("shop-member", "x"));
  const ids = ["one", "two"],
    results = await Promise.allSettled(ids.map((id) => call("shop-desk", id)));
  assert.equal(results.filter((v) => v.status === "fulfilled").length, 1);
  const won = ids[results.findIndex((v) => v.status === "fulfilled")];
  await call("shop-desk", won);
  assert.equal((await asset.get()).get("quantity"), 0);
  assert.equal(
    (await gym.collection("shopReceipts").doc(won).get()).get("totalMinor"),
    6000,
  );
  assert.equal((await asset.collection("movements").get()).size, 1);
  console.log(
    "Retail authorization, concurrent inventory, receipt total and replay passed.",
  );
};
