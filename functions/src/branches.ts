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

export const branchTeam = onCall(async ({ auth, data }) => {
  if (!auth) throw new HttpsError("unauthenticated", "Sign in to continue.");
  const db = getFirestore(),
    owner = db.doc("users/" + auth.uid),
    id = branchId(data.branch);
  const gym = db.doc("tenants/" + id);
  return db.runTransaction(async (tx) => {
    const [profile, branch] = await tx.getAll(owner, gym);
    if (
      profile.get("role") !== "owner" ||
      profile.get("tenantId") !== id ||
      branch.get("ownerUid") !== auth.uid ||
      !(branch.get("accessUntil")?.toMillis() > Date.now())
    )
      throw new HttpsError(
        "permission-denied",
        "Active branch owner required.",
      );
    if (data.action === "list") {
      const users = await tx.get(
        db.collection("users").where("tenantId", "==", id),
      );
      return users.docs
        .filter((u) =>
          ["staff", "trainer", "suspended"].includes(u.get("role")),
        )
        .map((u) => ({
          id: u.id,
          name: u.get("displayName") || u.get("email") || u.id,
          role: u.get("role"),
        }));
    }
    if (
      data.action !== "change" ||
      !["staff", "trainer", "suspended"].includes(data.role) ||
      !["staff", "trainer", "suspended"].includes(data.previous)
    )
      throw new HttpsError("invalid-argument", "Select a valid team role.");
    const person = db.doc("users/" + branchId(data.user)),
      current = await tx.get(person);
    if (
      !current.exists ||
      current.get("tenantId") !== id ||
      !["staff", "trainer", "suspended"].includes(current.get("role"))
    )
      throw new HttpsError("permission-denied", "Team member unavailable.");
    if (current.get("role") === data.role) return null;
    if (current.get("role") !== data.previous)
      throw new HttpsError(
        "failed-precondition",
        "The role changed. Review it again.",
      );
    tx.update(person, { role: data.role });
    tx.create(gym.collection("activityLog").doc(), {
      action: "Updated",
      category: "Team access",
      record: "team/" + person.id,
      fields: [data.previous + " → " + data.role],
      actor: auth.uid,
      at: Timestamp.now(),
    });
    return null;
  });
});
