import { checkBranch } from "./branch_scope";
import { pausedAt } from "./membership_pause";
import { getFirestore, Timestamp, FieldValue } from "firebase-admin/firestore";
import { HttpsError, onCall } from "firebase-functions/v2/https";

const interval = 30 * 60_000;
const invalid = (message: string) =>
  new HttpsError("failed-precondition", message);
function key(value: unknown): string {
  if (typeof value !== "string" || !/^[\w-]{1,128}$/.test(value))
    throw new HttpsError("invalid-argument", "Invalid record.");
  return value;
}

/** The balance, trainer slot and private member reservation change together. */
export const managePersonalTraining = onCall(async ({ auth, data }) => {
  if (!auth) throw new HttpsError("unauthenticated", "Sign in to continue.");
  const db = getFirestore(),
    uid = auth.uid;
  return db.runTransaction(async (tx) => {
    const profile = (await tx.get(db.doc("users/" + uid))).data();
    if (!profile?.tenantId) throw invalid("Join a gym first.");
    checkBranch(data.branch, profile.tenantId, profile.branchCount);
    const gym = db.doc("tenants/" + profile.tenantId),
      role = profile.role;
    if (!((await tx.get(gym)).get("accessUntil")?.toMillis() > Date.now()))
      throw invalid("Gym access is paused.");
    const { action } = data;
    if (action === "open") {
      if (role !== "trainer")
        throw new HttpsError("permission-denied", "Trainer access required.");
      const start = data.start;
      if (
        !Number.isSafeInteger(start) ||
        start % interval ||
        start <= Date.now() ||
        start > Date.now() + 366 * 86400000
      )
        throw invalid("Choose a future half-hour slot within a year.");
      const slot = gym.collection("ptSlots").doc(uid + "_" + start);
      if (!(await tx.get(slot)).exists)
        tx.create(slot, {
          coachUid: uid,
          coachName: String(
            profile.name || profile.displayName || "Gym trainer",
          ),
          start: Timestamp.fromMillis(start),
          status: "available",
        });
      return;
    }
    if (action === "issue") {
      if (!["staff", "owner"].includes(role))
        throw new HttpsError(
          "permission-denied",
          "Front desk access required.",
        );
      const memberId = key(data.member),
        member = gym.collection("members").doc(memberId);
      const wallet = gym.collection("ptPackages").doc(memberId),
        request = wallet.collection("issues").doc(key(data.requestId));
      const [person, balance, issued] = await tx.getAll(
        member,
        wallet,
        request,
      );
      if (issued.exists) return;
      if (
        !person.exists ||
        !Number.isInteger(data.credits) ||
        data.credits < 1 ||
        data.credits > 100 ||
        !Number.isSafeInteger(data.until) ||
        data.until <= Date.now()
      )
        throw invalid("Select a member, a future expiry and 1–100 sessions.");
      const old = balance.data();
      if (
        old &&
        (old.reserved > 0 ||
          (old.available > 0 && old.until.toMillis() > Date.now()))
      )
        throw invalid(
          "An existing package still has sessions. Complete it before issuing another.",
        );
      tx.set(wallet, {
        available: data.credits,
        reserved: 0,
        completed: 0,
        until: Timestamp.fromMillis(data.until),
      });
      tx.create(request, {
        credits: data.credits,
        until: Timestamp.fromMillis(data.until),
        issuer: uid,
        at: FieldValue.serverTimestamp(),
      });
      return;
    }
    if (!["reserve", "cancel", "complete"].includes(action))
      throw invalid("Unknown appointment action.");
    const slot = gym.collection("ptSlots").doc(key(data.slot));
    const booking = slot.collection("private").doc("booking");
    const [slotDoc, details] = await tx.getAll(slot, booking);
    const current = slotDoc.data();
    if (!current) throw invalid("Session unavailable.");
    let memberId: string;
    if (action === "complete") {
      if (role !== "trainer" || uid !== current.coachUid)
        throw new HttpsError("permission-denied", "Assigned trainer required.");
      if (current.status === "completed") return;
      if (!details.exists || Date.now() < current.start.toMillis() + interval)
        throw invalid("The session must finish before it can be completed.");
      memberId = details.get("member");
    } else {
      if (role !== "member")
        throw new HttpsError("permission-denied", "Member access required.");
      memberId = key(profile.memberId || uid);
      if (current.start.toMillis() <= Date.now())
        throw invalid("The booking window closed.");
      if (action === "reserve" && details.data()?.member === memberId) return;
      if (action === "cancel" && !details.exists) return;
      if (action === "cancel" && details.get("member") !== memberId)
        throw new HttpsError(
          "permission-denied",
          "This booking belongs to another member.",
        );
    }
    const wallet = gym.collection("ptPackages").doc(memberId);
    const calendar = wallet
      .collection("appointments")
      .doc(String(current.start.toMillis()));
    const [balance, appointment, person] = await tx.getAll(
      wallet,
      calendar,
      gym.collection("members").doc(memberId),
    );
    const w = balance.data();
    if (!w) throw invalid("Ask the desk for a PT package.");
    if (action === "reserve") {
      const m = person.data();
      if (
        !m ||
        !["active", "expiring"].includes(m.status) ||
        pausedAt(m, current.start.toMillis()) ||
        !(Date.parse(m.expiryDate) > current.start.toMillis())
      )
        throw invalid("An active membership on the session date is required.");
      if (
        current.status !== "available" ||
        appointment.exists ||
        w.available < 1 ||
        w.until.toMillis() < current.start.toMillis() + interval
      )
        throw invalid("The slot or package is unavailable.");
      tx.update(slot, { status: "reserved" });
      tx.create(booking, { member: memberId, name: m.fullName || memberId });
      tx.create(calendar, {
        slot: slot.id,
        start: current.start,
        coach: current.coachName,
        status: "reserved",
      });
      tx.update(wallet, {
        available: w.available - 1,
        reserved: w.reserved + 1,
      });
    } else if (action === "cancel") {
      tx.delete(booking);
      tx.delete(calendar);
      tx.update(slot, { status: "available" });
      tx.update(wallet, {
        available: w.available + 1,
        reserved: w.reserved - 1,
      });
    } else {
      tx.update(wallet, {
        reserved: w.reserved - 1,
        completed: w.completed + 1,
      });
      tx.update(slot, { status: "completed" });
      tx.update(calendar, { status: "completed" });
    }
  });
});
