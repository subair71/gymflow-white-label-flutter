import { createHash } from "node:crypto";
import { getFirestore, Timestamp } from "firebase-admin/firestore";
import { onDocumentWrittenWithAuthContext } from "firebase-functions/v2/firestore";

/** Keep metadata only. Member details, signatures and payment payloads stay in their source records. */
function auditDocument(path: string, label: string) {
  return onDocumentWrittenWithAuthContext(path, async (event) => {
    const change = event.data;
    if (!change) return;
    const doc = change.after.exists ? change.after : change.before;
    const before = change.before.data() || {},
      after = change.after.data() || {};
    const fields = Object.keys({ ...before, ...after })
      .filter((k) => JSON.stringify(before[k]) !== JSON.stringify(after[k]))
      .sort();
    const id = createHash("sha256")
      .update(event.source + "|" + event.id)
      .digest("hex");
    const parts = doc.ref.path.split("/");
    const action = !change.before.exists
      ? "Created"
      : !change.after.exists
        ? "Deleted"
        : "Updated";
    await getFirestore()
      .doc("tenants/" + parts[1] + "/activityLog/" + id)
      .set({
        action,
        category: label,
        record: parts.slice(2).join("/"),
        fields,
        actor: String(
          (event.authType === "service_account" ? after.actor : undefined) ||
            event.authId ||
            event.authType ||
            "System",
        ),
        at: Timestamp.fromDate(new Date(event.time)),
      });
  });
}
export const auditGymPayment = auditDocument(
  "tenants/{gym}/payments/{id}",
  "Membership payment",
);
export const auditRetailReceipt = auditDocument(
  "tenants/{gym}/shopReceipts/{id}",
  "Retail sale",
);
export const auditMembershipPause = auditDocument(
  "tenants/{gym}/members/{member}/pauseHistory/{id}",
  "Membership pause",
);
export const auditFacilityChange = auditDocument(
  "tenants/{gym}/facilityAssets/{id}",
  "Facility",
);
