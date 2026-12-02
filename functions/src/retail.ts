import { checkBranch } from "./branch_scope";
import { getFirestore, FieldValue } from "firebase-admin/firestore";
import { HttpsError, onCall } from "firebase-functions/v2/https";

type Line = { asset: string; quantity: number; unitMinor: number };
export const recordRetailSale = onCall(async ({ auth, data }) => {
  if (!auth) throw new HttpsError("unauthenticated", "Sign in to continue.");
  const { id, method } = data,
    lines: Line[] = data.lines;
  const validKey = (v: unknown) =>
    typeof v === "string" && /^[\w-]{1,128}$/.test(v);
  if (
    !validKey(id) ||
    !["Cash", "Card", "UPI"].includes(method) ||
    !Array.isArray(lines) ||
    lines.length < 1 ||
    lines.length > 30 ||
    !lines.every(
      (l) =>
        l &&
        validKey(l.asset) &&
        Number.isInteger(l.quantity) &&
        l.quantity >= 1 &&
        l.quantity <= 1000 &&
        Number.isSafeInteger(l.unitMinor) &&
        l.unitMinor >= 1 &&
        l.unitMinor <= 10000000,
    ) ||
    new Set(lines.map((l) => l.asset)).size !== lines.length
  )
    throw new HttpsError(
      "invalid-argument",
      "Check the basket, prices and payment method.",
    );
  const db = getFirestore();
  return db.runTransaction(async (tx) => {
    const p = (await tx.get(db.doc("users/" + auth.uid))).data();
    if (!p?.tenantId || !["owner", "staff"].includes(p.role))
      throw new HttpsError("permission-denied", "Front desk access required.");
    checkBranch(data.branch, p.tenantId, p.branchCount);
    const gym = db.doc("tenants/" + p.tenantId),
      receipt = gym.collection("shopReceipts").doc(id);
    const [tenant, existing] = await tx.getAll(gym, receipt);
    if (!(tenant.get("accessUntil")?.toMillis() > Date.now()))
      throw new HttpsError("failed-precondition", "Gym access paused.");
    if (existing.exists) return { id };
    const assets = await tx.getAll(
      ...lines.map((l) => gym.collection("facilityAssets").doc(l.asset)),
    );
    const items = assets.map((a, i) => {
      const l = lines[i];
      if (
        !a.exists ||
        a.get("kind") !== "stock" ||
        a.get("quantity") < l.quantity
      )
        throw new HttpsError(
          "failed-precondition",
          "Insufficient stock for this sale.",
        );
      return { ...l, label: a.get("label") as string };
    });
    const totalMinor = items.reduce(
      (sum, l) => sum + l.quantity * l.unitMinor,
      0,
    );
    items.forEach((item, i) => {
      tx.update(assets[i].ref, {
        quantity: assets[i].get("quantity") - item.quantity,
      });
      tx.create(assets[i].ref.collection("movements").doc("sale_" + id), {
        delta: -item.quantity,
        reference: id,
        at: FieldValue.serverTimestamp(),
      });
    });
    tx.create(receipt, {
      items,
      totalMinor,
      method,
      currency: tenant.data()?.currencySymbol || "AED",
      actor: auth.uid,
      at: FieldValue.serverTimestamp(),
    });
    return { id };
  });
});
