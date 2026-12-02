import { getFirestore, Timestamp } from "firebase-admin/firestore";
import { HttpsError, onCall } from "firebase-functions/v2/https";

function branchId(value: unknown): string {
  if (typeof value !== "string" || !/^[a-zA-Z0-9_-]{1,128}$/.test(value))
    throw new HttpsError("invalid-argument", "Choose a valid branch code.");
  return value;
}
export const listGymBranches = onCall(async ({ auth }) => {
  if (!auth) throw new HttpsError("unauthenticated", "Sign in to continue.");
  const db = getFirestore();
  const user = (await db.doc("users/" + auth.uid).get()).data();
  if (user?.role !== "owner")
    throw new HttpsError("permission-denied", "Owner access required.");
  const rows = await db
    .collection("tenants")
    .where("ownerUid", "==", auth.uid)
    .get();
  return rows.docs
    .map((d) => ({
      id: d.id,
      name: d.data().branchName || d.data().gymName,
      status: d.data().subscriptionStatus || "expired",
      until: d.data().accessUntil?.toMillis() || 0,
    }))
    .sort((a, b) => a.name.localeCompare(b.name));
});
export const changeGymBranch = onCall(async ({ auth, data }) => {
  if (!auth) throw new HttpsError("unauthenticated", "Sign in to continue.");
  const db = getFirestore(),
    id = branchId(data.branch),
    actor = db.doc("users/" + auth.uid);
  if (!["create", "switch"].includes(data.action))
    throw new HttpsError("invalid-argument", "Unknown branch action.");
  return db.runTransaction(async (tx) => {
    const profile = (await tx.get(actor)).data();
    if (!profile?.tenantId || profile.role !== "owner")
      throw new HttpsError("permission-denied", "Owner access required.");
    const current = db.doc("tenants/" + profile.tenantId),
      desired = db.doc("tenants/" + id);
    const [a, b] = await tx.getAll(current, desired);
    if (a.get("ownerUid") !== auth.uid)
      throw new HttpsError("permission-denied", "Owner access required.");
    if (data.action === "switch") {
      if (b.data()?.ownerUid !== auth.uid)
        throw new HttpsError("permission-denied", "Branch unavailable.");
      tx.update(actor, { tenantId: id });
      return;
    }
    if (b.exists) {
      if (
        b.data()?.ownerUid === auth.uid &&
        b.data()?.branchCreateId === data.requestId
      )
        return;
      throw new HttpsError("already-exists", "Branch code already exists.");
    }
    if (
      typeof data.name !== "string" ||
      !data.name.trim() ||
      data.name.length > 100 ||
      typeof data.requestId !== "string" ||
      !/^[-\w]{1,128}$/.test(data.requestId)
    )
      throw new HttpsError(
        "invalid-argument",
        "Enter a branch name and request identifier.",
      );
    const first =
      profile.billingHome || a.data()?.billingCustomer || current.id;
    const slot = (profile.branchCount || 1) + 1;
    const copy: Record<string, unknown> = {};
    for (const key of [
      "gymName",
      "shiftStatus",
      "memberIdPrefix",
      "currencySymbol",
      "localeCode",
      "primaryColorHex",
      "primaryContainerColorHex",
      "logoUrl",
    ]) {
      if (a.data()?.[key] !== undefined) copy[key] = a.get(key);
    }
    tx.create(desired, {
      ...copy,
      ownerUid: auth.uid,
      tenantId: id,
      slug: id,
      branchName: data.name.trim(),
      billingCustomer: first,
      billingSlot: slot,
      branchCreateId: data.requestId,
      accessUntil: Timestamp.fromMillis(0),
      subscriptionStatus: "expired",
      createdAt: Timestamp.now(),
    });
    tx.update(actor, { billingHome: first, branchCount: slot, tenantId: id });
  });
});
