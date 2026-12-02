import { getFirestore, Timestamp } from "firebase-admin/firestore";
import { HttpsError, onCall } from "firebase-functions/v2/https";

export function challengeWeek(time: number) {
  const d = new Date(time);
  d.setUTCHours(0, 0, 0, 0);
  d.setUTCDate(d.getUTCDate() - ((d.getUTCDay() + 6) % 7));
  return d.toISOString().slice(0, 10);
}
/** No member identifiers are published to the branch leaderboard. */
export const joinGymChallenge = onCall(async ({ auth, data }) => {
  if (!auth) throw new HttpsError("unauthenticated", "Sign in to continue.");
  const db = getFirestore(),
    uid = auth.uid;
  if (
    !["join", "leave"].includes(data.action) ||
    (data.action === "join" &&
      (typeof data.alias !== "string" ||
        !data.alias.trim() ||
        data.alias.length > 32))
  )
    throw new HttpsError(
      "invalid-argument",
      "Choose an alias of up to 32 characters.",
    );
  return db.runTransaction(async (tx) => {
    const p = (await tx.get(db.doc("users/" + uid))).data();
    if (!p?.tenantId || p.role !== "member")
      throw new HttpsError("permission-denied", "Member access required.");
    const g = db.doc("tenants/" + p.tenantId),
      week = challengeWeek(Date.now());
    if (!((await tx.get(g)).get("accessUntil")?.toMillis() > Date.now()))
      throw new HttpsError("failed-precondition", "Gym access paused.");
    const opt = g
      .collection("members")
      .doc(p.memberId || uid)
      .collection("challengeEntries")
      .doc(week);
    const existing = (await tx.get(opt)).data(),
      ranks = g.collection("challengeWeeks").doc(week).collection("scores");
    if (data.action === "leave") {
      if (existing) {
        tx.delete(ranks.doc(existing.key));
        tx.delete(opt);
      }
      return;
    }
    if (existing) return;
    const row = ranks.doc();
    tx.create(opt, {
      key: row.id,
      alias: data.alias.trim(),
      joinedAt: Timestamp.now(),
      days: [],
    });
    tx.create(row, { alias: data.alias.trim(), count: 0 });
  });
});
export async function countChallengeVisit(
  gym: string,
  member: string,
  at: number,
) {
  if (at > Date.now() + 60000) return;
  const db = getFirestore(),
    g = db.doc("tenants/" + gym),
    week = challengeWeek(at);
  const opt = g
      .collection("members")
      .doc(member)
      .collection("challengeEntries")
      .doc(week),
    day = new Date(at).toISOString().slice(0, 10);
  await db.runTransaction(async (tx) => {
    const row = (await tx.get(opt)).data();
    if (!row || row.joinedAt.toMillis() > at || row.days.includes(day)) return;
    const days = [...row.days, day];
    tx.update(opt, { days });
    tx.update(
      g
        .collection("challengeWeeks")
        .doc(week)
        .collection("scores")
        .doc(row.key),
      { count: days.length },
    );
  });
}
