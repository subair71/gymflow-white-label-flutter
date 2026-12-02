import { checkBranch } from "./branch_scope";
import { FieldValue, getFirestore } from "firebase-admin/firestore";
import { HttpsError, onCall } from "firebase-functions/v2/https";

export function pausedAt(member: Record<string, unknown>, at: number) {
  return (
    typeof member.pauseStart === "string" &&
    typeof member.pauseEnd === "string" &&
    Date.parse(member.pauseStart) <= at &&
    at < Date.parse(member.pauseEnd)
  );
}

export const scheduleMembershipPause = onCall(async ({ auth, data }) => {
  if (!auth) throw new HttpsError("unauthenticated", "Sign in to continue.");
  const { member, start, end, id, extendExpiry } = data;
  if (
    typeof member !== "string" ||
    !/^[-\w]{1,128}$/.test(member) ||
    typeof id !== "string" ||
    !/^[-\w]{1,128}$/.test(id) ||
    !Number.isSafeInteger(start) ||
    !Number.isSafeInteger(end) ||
    end <= start ||
    end - start > 366 * 86400000 ||
    typeof extendExpiry !== "boolean"
  )
    throw new HttpsError("invalid-argument", "Choose valid pause dates.");
  const db = getFirestore();
  return db.runTransaction(async (tx) => {
    const actor = (await tx.get(db.doc("users/" + auth.uid))).data();
    if (!actor?.tenantId || !["owner", "staff"].includes(actor.role))
      throw new HttpsError("permission-denied", "Front desk access required.");
    checkBranch(data.branch, actor.tenantId, actor.branchCount);
    const gym = db.doc("tenants/" + actor.tenantId),
      person = gym.collection("members").doc(member),
      change = person.collection("pauseHistory").doc(id);
    const [tenant, m, previous] = await tx.getAll(gym, person, change);
    if (!(tenant.get("accessUntil")?.toMillis() > Date.now()))
      throw new HttpsError("failed-precondition", "Gym access paused.");
    if (previous.exists) return;
    const old = m.data(),
      now = Date.now();
    if (
      !old ||
      !["active", "expiring"].includes(old.status) ||
      !(Date.parse(old.expiryDate) > Math.max(start, now)) ||
      start < now - 86400000 ||
      end <= now ||
      Date.parse(old.pauseEnd) > now
    )
      throw new HttpsError(
        "failed-precondition",
        "Select an active membership without another pending pause.",
      );
    const fields = {
      pauseStart: new Date(start).toISOString(),
      pauseEnd: new Date(end).toISOString(),
    };
    const expiry = new Date(
      Date.parse(old.expiryDate) + (extendExpiry ? end - start : 0),
    ).toISOString();
    tx.update(person, { ...fields, expiryDate: expiry });
    tx.create(change, {
      ...fields,
      extendExpiry,
      previousExpiry: old.expiryDate,
      expiryDate: expiry,
      actor: auth.uid,
      at: FieldValue.serverTimestamp(),
    });
  });
});
