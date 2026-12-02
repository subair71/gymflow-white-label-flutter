import { getFirestore, FieldValue } from "firebase-admin/firestore";
import { HttpsError, onCall } from "firebase-functions/v2/https";
import { checkBranch } from "./branch_scope";
const recordKey = (v: unknown): v is string =>
  typeof v === "string" && /^[\w-]{1,128}$/.test(v);
export const manageFamilyPlan = onCall(async ({ auth, data }) => {
  if (!auth) throw new HttpsError("unauthenticated", "Sign in to continue.");
  const { payer, action } = data;
  if (!recordKey(payer) || !["link", "remove", "renew"].includes(action))
    throw new HttpsError("invalid-argument", "Select a family payer.");
  const db = getFirestore();
  return db.runTransaction(async (tx) => {
    const profile = (await tx.get(db.doc("users/" + auth.uid))).data();
    if (!profile?.tenantId || !["owner", "staff"].includes(profile.role))
      throw new HttpsError("permission-denied", "Front desk access required.");
    checkBranch(data.branch, profile.tenantId, profile.branchCount);
    const gym = db.doc("tenants/" + profile.tenantId),
      group = gym.collection("families").doc(payer),
      members = gym.collection("members");
    const [workspace, family, primary] = await tx.getAll(
      gym,
      group,
      members.doc(payer),
    );
    if (
      !(workspace.get("accessUntil")?.toMillis() > Date.now()) ||
      !primary.exists
    )
      throw new HttpsError(
        "failed-precondition",
        "Branch or payer unavailable.",
      );
    const ids: string[] = family.data()?.members || [payer];
    if (action === "link" || action === "remove") {
      if (!recordKey(data.member) || payer === data.member)
        throw new HttpsError("invalid-argument", "Select another member.");
      const other = members.doc(data.member),
        person = await tx.get(other);
      if (!person.exists)
        throw new HttpsError("not-found", "Member unavailable.");
      if (action === "link") {
        if (
          !data.consent ||
          ids.length >= 30 ||
          [primary, person].some(
            (p) => p.get("familyPayer") && p.get("familyPayer") !== payer,
          )
        )
          throw new HttpsError(
            "failed-precondition",
            "Confirm eligibility, consent and existing group.",
          );
        if (ids.includes(person.id)) return;
        tx.update(primary.ref, { familyPayer: payer });
        tx.update(other, { familyPayer: payer });
        tx.set(
          group,
          {
            members: [...ids, person.id],
            updatedBy: auth.uid,
            updatedAt: FieldValue.serverTimestamp(),
          },
          { merge: true },
        );
      } else {
        if (!ids.includes(person.id)) return;
        const remaining = ids.filter((v) => v !== person.id);
        tx.update(other, { familyPayer: FieldValue.delete() });
        if (remaining.length === 1) {
          tx.delete(group);
          tx.update(primary.ref, { familyPayer: FieldValue.delete() });
        } else
          tx.update(group, {
            members: remaining,
            updatedAt: FieldValue.serverTimestamp(),
            updatedBy: auth.uid,
          });
      }
      return;
    }
    if (
      !recordKey(data.id) ||
      !Number.isInteger(data.days) ||
      data.days < 1 ||
      data.days > 730 ||
      !Number.isSafeInteger(data.minor) ||
      data.minor < 1 ||
      data.minor > 1000000000 ||
      !["Cash", "Card", "UPI"].includes(data.method)
    )
      throw new HttpsError(
        "invalid-argument",
        "Enter a term, amount and method.",
      );
    const receipt = gym.collection("payments").doc("family_" + data.id);
    if ((await tx.get(receipt)).exists) return;
    if (
      !family.exists ||
      ids.length < 2 ||
      !Array.isArray(data.expectedMembers) ||
      [...ids].sort().join("|") !== [...data.expectedMembers].sort().join("|")
    )
      throw new HttpsError(
        "failed-precondition",
        "Family changed. Review the group again.",
      );
    const rows = await tx.getAll(...ids.map((v) => members.doc(v)));
    if (rows.some((r) => !r.exists || r.get("familyPayer") !== payer))
      throw new HttpsError("failed-precondition", "Member group changed.");
    const now = Date.now(),
      anchor = Math.max(
        now,
        ...rows.map((r) => Date.parse(r.get("expiryDate")) || 0),
      ),
      expiry = new Date(anchor + data.days * 86400000).toISOString();
    for (const r of rows)
      tx.update(r.ref, {
        expiryDate: expiry,
        status: r.get("status") === "frozen" ? "frozen" : "active",
      });
    tx.update(group, {
      renewal: expiry,
      updatedBy: auth.uid,
      updatedAt: FieldValue.serverTimestamp(),
    });
    tx.create(receipt, {
      id: receipt.id,
      tenantId: gym.id,
      memberId: payer,
      memberName: primary.get("fullName"),
      memberPhone: primary.get("phone") || "",
      planId: "family",
      planName: "Family renewal",
      amount: data.minor / 100,
      currency: workspace.get("currencySymbol") || "AED",
      method: data.method,
      paidAt: new Date(now).toISOString(),
      durationDays: data.days,
      sendWhatsAppReceipt: false,
      actor: auth.uid,
      coveredMembers: ids,
    });
  });
});
