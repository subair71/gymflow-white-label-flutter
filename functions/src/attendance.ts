import { countChallengeVisit } from "./challenges";
import * as admin from "firebase-admin";
import { onDocumentCreated } from "firebase-functions/v2/firestore";

export const trackGymEntry = onDocumentCreated(
  "tenants/{gym}/attendance/{event}",
  async (event) => {
    const d = event.data?.data();
    if (
      !d ||
      typeof d.memberId !== "string" ||
      !/^[\w-]{1,128}$/.test(d.memberId)
    )
      return;
    const at = Date.parse(d.checkedInAt);
    if (!Number.isFinite(at)) return;
    const db = admin.firestore(),
      ref = db
        .collection("tenants")
        .doc(event.params.gym)
        .collection("onFloor")
        .doc(d.memberId);
    await db.runTransaction(async (tx) => {
      const prev = (await tx.get(ref)).data();
      // Out-of-order or retried offline events must not reopen an older visit.
      if ((prev?.changedAt?.toMillis() ?? 0) >= at) return;
      tx.set(ref, {
        name: d.memberName || d.memberId,
        inside: true,
        changedAt: admin.firestore.Timestamp.fromMillis(at),
      });
    });
    await countChallengeVisit(event.params.gym, d.memberId, at);
  },
);
