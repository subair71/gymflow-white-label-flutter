import { checkBranch } from "./branch_scope";
import { pausedAt } from "./membership_pause";
import * as admin from "firebase-admin";
import { onSchedule } from "firebase-functions/v2/scheduler";
import { HttpsError, onCall } from "firebase-functions/v2/https";

/** Serialize capacity and roster changes for each class. Repeated requests keep the same seat. */
export const changeClassBooking = onCall(async ({ auth, data }) => {
  if (!auth) throw new HttpsError("unauthenticated", "Sign in to continue.");
  const { classId, action } = data;
  if (
    typeof classId !== "string" ||
    !/^[\w-]{1,128}$/.test(classId) ||
    !["join", "accept", "cancel", "arrive"].includes(action)
  ) {
    throw new HttpsError("invalid-argument", "Choose a class and action.");
  }
  const db = admin.firestore();
  return db.runTransaction(async (tx) => {
    const profile = await tx.get(db.doc(`users/${auth.uid}`));
    const gymId = profile.get("tenantId");
    checkBranch(data.branch, gymId, profile.get("branchCount") || 1);
    const role = profile.get("role");
    if (typeof gymId !== "string")
      throw new HttpsError("permission-denied", "Gym unavailable.");
    const isDesk = ["owner", "staff", "trainer"].includes(role);
    if (action === "arrive" ? !isDesk : role !== "member")
      throw new HttpsError("permission-denied", "Action unavailable.");
    const member =
      action === "arrive" ? data.memberId : profile.get("memberId") || auth.uid;
    if (typeof member !== "string" || !/^[\w-]{1,128}$/.test(member))
      throw new HttpsError("invalid-argument", "Select a member.");
    const gym = db.doc(`tenants/${gymId}`);
    const session = gym.collection("classes").doc(classId);
    const roster = session.collection("roster");
    const seat = roster.doc(member);
    const [tenant, cls, booking, person] = await tx.getAll(
      gym,
      session,
      seat,
      gym.collection("members").doc(member),
    );
    if (!tenant.exists || !(tenant.get("accessUntil")?.toMillis() > Date.now()))
      throw new HttpsError("failed-precondition", "Gym access is paused.");
    if (!cls.exists || !person.exists)
      throw new HttpsError("not-found", "Class or member unavailable.");
    const status = booking.data()?.status;
    if (action === "join" || action === "accept" || action === "arrive") {
      const m = person.data()!;
      if (
        !["active", "expiring"].includes(m.status) ||
        pausedAt(
          m,
          action === "arrive" ? Date.now() : cls.get("startsAt").toMillis(),
        ) ||
        !(Date.parse(m.expiryDate) > Date.now())
      )
        throw new HttpsError("failed-precondition", "Membership is inactive.");
    }
    if (action === "accept") {
      if (status === "booked") return { status };
      if (
        status !== "offered" ||
        !(booking.get("offerUntil").toMillis() > Date.now()) ||
        !(cls.get("startsAt").toMillis() > Date.now())
      )
        throw new HttpsError("failed-precondition", "This offer has expired.");
      tx.update(seat, {
        status: "booked",
        offerUntil: admin.firestore.FieldValue.delete(),
      });
      return { status: "booked" };
    }
    if (action === "arrive") {
      if (status === "arrived") return { status };
      if (status !== "booked")
        throw new HttpsError(
          "failed-precondition",
          "A confirmed booking is required.",
        );
      tx.update(seat, { status: "arrived" });
      return { status: "arrived" };
    }
    if (!(cls.get("startsAt").toMillis() > Date.now()))
      throw new HttpsError("failed-precondition", "Booking has closed.");
    const booked = cls.get("booked");
    if (action === "join") {
      if (status) return { status };
      const next = booked < cls.get("capacity") ? "booked" : "waitlisted";
      tx.create(seat, {
        memberId: member,
        name: person.get("fullName") || member,
        status: next,
        joinedAt: admin.firestore.FieldValue.serverTimestamp(),
      });
      if (next === "booked") tx.update(session, { booked: booked + 1 });
      return { status: next };
    }
    if (status === "arrived")
      throw new HttpsError(
        "failed-precondition",
        "Attendance is already recorded.",
      );
    if (!status) return { status: "cancelled" };
    if (status === "booked" || status === "offered") {
      const queue = await tx.get(
        roster.where("status", "==", "waitlisted").orderBy("joinedAt").limit(1),
      );
      if (queue.empty) tx.update(session, { booked: booked - 1 });
      else tx.update(queue.docs[0].ref, offer());
    }
    tx.delete(seat);
    return { status: "cancelled" };
  });
});

function offer() {
  return {
    status: "offered",
    offerUntil: admin.firestore.Timestamp.fromMillis(Date.now() + 10 * 60_000),
  };
}

export const releaseClassOffers = onSchedule("every 1 minutes", async () => {
  const db = admin.firestore();
  const due = await db
    .collectionGroup("roster")
    .where("offerUntil", "<=", admin.firestore.Timestamp.now())
    .limit(100)
    .get();
  for (const expired of due.docs) {
    await db.runTransaction(async (tx) => {
      const seat = await tx.get(expired.ref);
      if (
        !seat.exists ||
        seat.get("status") !== "offered" ||
        seat.get("offerUntil").toMillis() > Date.now()
      )
        return;
      const roster = expired.ref.parent,
        session = roster.parent!;
      const cls = await tx.get(session);
      if (!cls.exists) {
        tx.delete(expired.ref);
        return;
      }
      const queue = await tx.get(
        roster.where("status", "==", "waitlisted").orderBy("joinedAt").limit(1),
      );
      if (queue.empty || cls.get("startsAt").toMillis() <= Date.now()) {
        tx.update(session, { booked: Math.max(0, cls.get("booked") - 1) });
      } else {
        tx.update(queue.docs[0].ref, offer());
      }
      tx.delete(expired.ref);
    });
  }
});
