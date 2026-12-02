import { checkBranch } from "./branch_scope";
import * as admin from "firebase-admin";
import { randomBytes, createHash, timingSafeEqual } from "node:crypto";
import { onCall, onRequest, HttpsError } from "firebase-functions/v2/https";
import { defineBoolean, defineSecret } from "firebase-functions/params";
import { paidUntil, CustomerInfo } from "./billing";

const rcKey = defineSecret("REVENUECAT_SERVER_KEY");
const webhookAuth = defineSecret("REVENUECAT_WEBHOOK_AUTH");
const allowSandbox = defineBoolean("ALLOW_SANDBOX_PURCHASES", {
  default: false,
});
const db = () => admin.firestore();
const stamp = admin.firestore.Timestamp;
const keyHash = (s: string) => createHash("sha256").update(s).digest("hex");
function requiredUid(uid?: string) {
  if (!uid) throw new HttpsError("unauthenticated", "Sign in to continue.");
  return uid;
}
function validId(s: unknown): s is string {
  return typeof s === "string" && /^[a-zA-Z0-9_-]{1,128}$/.test(s);
}
async function ownerGym(uid: string) {
  const profile = (await db().doc(`users/${uid}`).get()).data();
  if (!validId(profile?.tenantId) || profile?.role !== "owner")
    throw new HttpsError("permission-denied", "Owner access required.");
  const gym = await db().doc(`tenants/${profile.tenantId}`).get();
  if (gym.get("ownerUid") !== uid)
    throw new HttpsError("permission-denied", "Owner access required.");
  return gym;
}

export const createGym = onCall(async ({ auth, data }) => {
  const uid = requiredUid(auth?.uid);
  const { tenantId, displayName, brand } = data;
  if (
    !validId(tenantId) ||
    typeof displayName !== "string" ||
    !brand ||
    typeof brand.gymName !== "string" ||
    !brand.gymName.trim()
  )
    throw new HttpsError(
      "invalid-argument",
      "Enter a gym name and valid gym code.",
    );
  const branding: Record<string, string | number> = {};
  for (const field of [
    "gymName",
    "branchName",
    "shiftStatus",
    "memberIdPrefix",
    "currencySymbol",
    "localeCode",
  ]) {
    if (typeof brand[field] !== "string" || brand[field].length > 160)
      throw new HttpsError("invalid-argument", "Invalid gym details.");
    branding[field] = brand[field];
  }
  for (const field of ["primaryColorHex", "primaryContainerColorHex"]) {
    if (!Number.isInteger(brand[field]))
      throw new HttpsError("invalid-argument", "Invalid branding.");
    branding[field] = brand[field];
  }
  const gym = db().doc(`tenants/${tenantId}`);
  const user = db().doc(`users/${uid}`);
  await db().runTransaction(async (tx) => {
    const [g, u] = await tx.getAll(gym, user);
    if (g.get("ownerUid") === uid && u.get("tenantId") === tenantId) return;
    if (u.exists || g.exists)
      throw new HttpsError(
        "already-exists",
        "Account or gym code is already in use.",
      );
    const trial = stamp.fromMillis(Date.now() + 14 * 86400000);
    tx.create(gym, {
      ...branding,
      tenantId,
      slug: tenantId,
      ownerUid: uid,
      subscriptionStatus: "trial",
      trialEndsAt: trial.toDate().toISOString(),
      trialUntil: trial,
      accessUntil: trial,
      createdAt: stamp.now(),
    });
    tx.create(user, {
      uid,
      email: auth!.token.email ?? "",
      displayName,
      tenantId,
      role: "owner",
      createdAt: stamp.now(),
    });
  });
});

export const createGymInvite = onCall(async ({ auth, data }) => {
  const gym = await ownerGym(requiredUid(auth?.uid));
  checkBranch(
    data.branch,
    gym.id,
    (
      await db()
        .doc("users/" + auth!.uid)
        .get()
    ).get("branchCount") || 1,
  );
  if ((gym.get("accessUntil")?.toMillis() ?? 0) <= Date.now())
    throw new HttpsError("failed-precondition", "Gym plan has expired.");
  if (!["staff", "trainer", "member"].includes(data.role))
    throw new HttpsError("invalid-argument", "Choose a role.");
  if (
    data.role === "member" &&
    (!validId(data.memberId) ||
      !(await gym.ref.collection("members").doc(data.memberId).get()).exists)
  )
    throw new HttpsError("invalid-argument", "Select an existing member.");
  const code = randomBytes(24).toString("hex");
  await db()
    .doc(`gymInvites/${keyHash(code)}`)
    .create({
      tenantId: gym.id,
      role: data.role,
      memberId: data.role === "member" ? data.memberId : null,
      expiresAt: stamp.fromMillis(Date.now() + 86400000),
    });
  return { code };
});

export const acceptGymInvite = onCall(async ({ auth, data }) => {
  const uid = requiredUid(auth?.uid);
  if (typeof data.code !== "string")
    throw new HttpsError("invalid-argument", "Enter an invitation.");
  const token = db().doc(`gymInvites/${keyHash(data.code.trim())}`);
  const user = db().doc(`users/${uid}`);
  await db().runTransaction(async (tx) => {
    const [invite, profile] = await tx.getAll(token, user);
    if (profile.exists && invite.get("usedBy") === uid) return;
    if (
      profile.exists ||
      !invite.exists ||
      invite.get("usedBy") ||
      invite.get("expiresAt").toMillis() <= Date.now()
    )
      throw new HttpsError(
        "failed-precondition",
        "Invitation is expired or already used.",
      );
    const tenantId = invite.get("tenantId");
    const gym = await tx.get(db().doc(`tenants/${tenantId}`));
    if ((gym.get("accessUntil")?.toMillis() ?? 0) <= Date.now())
      throw new HttpsError("failed-precondition", "Gym plan has expired.");
    const memberId = invite.get("memberId");
    if (memberId) {
      const member = await tx.get(gym.ref.collection("members").doc(memberId));
      if (!member.exists || member.get("loginUid"))
        throw new HttpsError(
          "failed-precondition",
          "Member already linked or unavailable.",
        );
      tx.update(member.ref, { loginUid: uid });
    }
    tx.create(user, {
      uid,
      email: auth!.token.email ?? "",
      tenantId,
      role: invite.get("role"),
      memberId,
    });
    tx.update(token, { usedBy: uid });
  });
});

async function syncBilling(tenantId: string) {
  const gym = db().doc(`tenants/${tenantId}`);
  const source = await gym.get();
  if (!source.exists) return;
  const customer = source.get("billingCustomer") || tenantId;
  const response = await fetch(
    `https://api.revenuecat.com/v1/subscribers/${encodeURIComponent(customer)}`,
    {
      headers: { Authorization: `Bearer ${rcKey.value()}` },
      signal: AbortSignal.timeout(12000),
    },
  );
  if (!response.ok) throw new Error("RevenueCat verification unavailable");
  const info = (await response.json()) as CustomerInfo;
  if (!Number.isSafeInteger(info.request_date_ms))
    throw new Error("Missing verification time");
  const branches = await db()
    .collection("tenants")
    .where("billingCustomer", "==", customer)
    .get();
  const ids = new Set([
    customer,
    ...branches.docs
      .filter((d) => d.get("ownerUid") === source.get("ownerUid"))
      .map((d) => d.id),
  ]);
  for (const id of ids) {
    const target = db().doc("tenants/" + id);
    await db().runTransaction(async (tx) => {
      const current = await tx.get(target);
      if (!current.exists || current.get("ownerUid") !== source.get("ownerUid"))
        return;
      const paid = paidUntil(
        info,
        allowSandbox.value(),
        current.get("billingSlot") || 1,
      );
      if (
        (current.get("billingCheckedAtMs") ?? 0) >= info.request_date_ms
      )
        return;
      const trial = current.get("trialUntil")?.toMillis() ?? 0;
      const until = Math.max(trial, paid);
      tx.update(target, {
        accessUntil: stamp.fromMillis(until),
        billingCheckedAtMs: info.request_date_ms,
        subscriptionStatus:
          paid > Date.now()
            ? "active"
            : trial > Date.now()
              ? "trial"
              : "expired",
      });
    });
  }
}
export const refreshGymSubscription = onCall(
  { secrets: [rcKey] },
  async ({ auth, data }) => {
    const gym = await ownerGym(requiredUid(auth?.uid));
    if (data?.branch && data.branch !== gym.id)
      throw new HttpsError(
        "failed-precondition",
        "Branch changed. Reopen billing.",
      );
    await syncBilling(gym.id);
  },
);

export const revenuecatWebhook = onRequest(
  { secrets: [webhookAuth, rcKey] },
  async (req, res) => {
    if (req.method !== "POST") {
      res.sendStatus(405);
      return;
    }
    const actual = Buffer.from(req.get("authorization") ?? "");
    const expected = Buffer.from(webhookAuth.value());
    if (
      !expected.length ||
      actual.length !== expected.length ||
      !timingSafeEqual(actual, expected)
    ) {
      res.sendStatus(401);
      return;
    }
    const event = req.body?.event;
    if (!event || typeof event.type !== "string") {
      res.sendStatus(400);
      return;
    }
    const ids =
      event.type === "TRANSFER"
        ? [...(event.transferred_from ?? []), ...(event.transferred_to ?? [])]
        : [
            event.app_user_id,
            event.original_app_user_id,
            ...(event.aliases ?? []),
          ];
    for (const id of new Set(ids.filter(validId)))
      await syncBilling(id as string);
    res.sendStatus(200);
  },
);

export const requestAccountDeletion = onCall(async ({ auth }) => {
  const uid = requiredUid(auth?.uid);
  const user = await db().doc(`users/${uid}`).get();
  const request = db().doc(`accountDeletionRequests/${uid}`);
  await db().runTransaction(async (tx) => {
    if (!(await tx.get(request)).exists)
      tx.create(request, {
        uid,
        email: auth!.token.email ?? "",
        tenantId: user.get("tenantId") ?? null,
        status: "pending",
        requestedAt: stamp.now(),
      });
  });
});
