import { createHash, createHmac, timingSafeEqual } from "node:crypto";
import * as admin from "firebase-admin";
import { onCall, onRequest, HttpsError } from "firebase-functions/v2/https";
import { onDocumentCreated } from "firebase-functions/v2/firestore";
import { onSchedule } from "firebase-functions/v2/scheduler";
import { defineSecret } from "firebase-functions/params";

admin.initializeApp();
const db = admin.firestore();

const whatsappToken = defineSecret("WHATSAPP_TOKEN");
const whatsappPhoneNumberId = defineSecret("WHATSAPP_PHONE_NUMBER_ID");
const whatsappAppSecret = defineSecret("WHATSAPP_APP_SECRET");
const whatsappVerifyToken = defineSecret("WHATSAPP_VERIFY_TOKEN");

async function postToWhatsAppCloudApi(
  to: string,
  templateName: string,
  bodyParams: string[]
) {
  const token = whatsappToken.value();
  const phoneNumberId = whatsappPhoneNumberId.value();
  const normalized = to.replace(/[^0-9]/g, "");

  const res = await fetch(
    `https://graph.facebook.com/v21.0/${phoneNumberId}/messages`,
    {
      method: "POST",
      headers: {
        Authorization: `Bearer ${token}`,
        "Content-Type": "application/json",
      },
      body: JSON.stringify({
        messaging_product: "whatsapp",
        to: normalized,
        type: "template",
        template: {
          name: templateName,
          language: { code: "en" },
          components: [
            {
              type: "body",
              parameters: bodyParams.map((text) => ({ type: "text", text })),
            },
          ],
        },
      }),
    }
  );

  const json = await res.json();
  if (!res.ok) {
    throw new Error(`WhatsApp API error: ${JSON.stringify(json)}`);
  }
  return json;
}

export const sendWhatsAppTemplate = onCall(
  { secrets: [whatsappToken, whatsappPhoneNumberId] },
  async (request) => {
    if (!request.auth) {
      throw new HttpsError("unauthenticated", "Authentication required.");
    }
    const { tenantId, to, templateName } = request.data as {
      tenantId: string;
      to: string;
      templateName: string;
      bodyParams: string[];
    };
    const profile = (await db.doc(`users/${request.auth.uid}`).get()).data();
    if (profile?.tenantId !== tenantId || !["owner","staff"].includes(profile?.role) || !/^[a-zA-Z0-9_-]+$/.test(tenantId))
      throw new HttpsError("permission-denied", "Gym staff access required.");
    const gym = await db.doc(`tenants/${tenantId}`).get();
    if ((gym.get("accessUntil")?.toMillis() ?? 0) <= Date.now() || templateName !== "gym_welcome")
      throw new HttpsError("permission-denied", "Template is unavailable.");
    const recipient = await gym.ref.collection("members").where("phone","==",to).limit(1).get();
    if (recipient.empty) throw new HttpsError("invalid-argument", "Unknown member.");
    const bodyParams = [String(recipient.docs[0].get("fullName")), String(recipient.docs[0].get("planName"))];
    const response = await postToWhatsAppCloudApi(to, templateName, bodyParams);
    await db.collection(`tenants/${tenantId}/whatsapp_logs`).add({
      to,
      templateName,
      bodyParams,
      status: "sent",
      providerResponse: response,
      createdAt: admin.firestore.FieldValue.serverTimestamp(),
    });
    return { success: true, response };
  }
);

export const onPaymentCreated = onDocumentCreated(
  {
    document: "tenants/{tenantId}/payments/{paymentId}",
    secrets: [whatsappToken, whatsappPhoneNumberId],
  },
  async (event) => {
    const data = event.data?.data();
    if (!data || !data.sendWhatsAppReceipt || typeof data.memberId !== "string" || data.memberId.includes("/")) return;

    const tenantId = event.params.tenantId;
    const member = await db.doc(`tenants/${tenantId}/members/${data.memberId}`).get();
    if (!member.exists || !member.get("phone")) return;
    const phone = String(member.get("phone"));
    const params = [
      String(member.get("fullName") ?? "Member"),
      `${data.currency ?? "AED"} ${data.amount ?? 0}`,
      String(data.planName ?? "Membership"),
    ];

    try {
      const response = await postToWhatsAppCloudApi(
        phone,
        "gymflow_payment_receipt",
        params
      );
      await db.collection(`tenants/${tenantId}/whatsapp_logs`).add({
        to: phone,
        templateName: "gymflow_payment_receipt",
        status: "sent",
        providerResponse: response,
        createdAt: admin.firestore.FieldValue.serverTimestamp(),
      });
    } catch (err) {
      await db.collection(`tenants/${tenantId}/whatsapp_logs`).add({
        to: phone,
        templateName: "gymflow_payment_receipt",
        status: "failed",
        error: String(err),
        createdAt: admin.firestore.FieldValue.serverTimestamp(),
      });
    }
  }
);

export const sendExpiryReminders = onSchedule(
  {
    schedule: "every day 09:00",
    secrets: [whatsappToken, whatsappPhoneNumberId],
  },
  async () => {
    const now = new Date();
    const threeDaysAhead = new Date(now.getTime() + 3 * 24 * 60 * 60 * 1000);
    const tenantsSnap = await db.collection("tenants").get();

    for (const tenant of tenantsSnap.docs) {
      if ((tenant.get("accessUntil")?.toMillis() ?? 0) <= now.getTime()) continue;
      const membersSnap = await db
        .collection(`tenants/${tenant.id}/members`)
        .where("status", "==", "active")
        .get();

      for (const mDoc of membersSnap.docs) {
        const member = mDoc.data();
        const expiry = new Date(member.expiryDate);
        if (expiry > now && expiry <= threeDaysAhead && member.whatsappReminders === true && member.phone) {
          await postToWhatsAppCloudApi(
            String(member.phone),
            "gymflow_expiry_reminder",
            [String(member.fullName), expiry.toISOString().slice(0, 10)]
          );
        }
      }
    }
  }
);

export const whatsappWebhook = onRequest(
  { secrets: [whatsappVerifyToken, whatsappAppSecret] },
  async (req, res) => {
    if (req.method === "GET") {
      const mode = req.query["hub.mode"];
      const token = req.query["hub.verify_token"];
      const challenge = req.query["hub.challenge"];
      if (mode === "subscribe" && token === whatsappVerifyToken.value()) {
        res.status(200).send(challenge);
        return;
      }
      res.sendStatus(403);
      return;
    }

    if (req.method === "POST") {
      const actual = Buffer.from(req.get("x-hub-signature-256") ?? "");
      const signature = Buffer.from("sha256=" + createHmac("sha256", whatsappAppSecret.value()).update(req.rawBody).digest("hex"));
      if (actual.length !== signature.length || !timingSafeEqual(actual,signature)) { res.sendStatus(403); return; }
      await db.collection("whatsapp_webhook_events").add({
        payload: req.body,
        receivedAt: admin.firestore.FieldValue.serverTimestamp(),
      });
      res.sendStatus(200);
      return;
    }

    res.sendStatus(405);
  }
);

export * from "./workspaces";

export const esslAdmsPush = onRequest(async (req, res) => {
  const sn = String(req.query.SN ?? "");
  if (!/^[a-zA-Z0-9_-]{1,128}$/.test(sn)) {
    res.status(400).send("Missing SN");
    return;
  }
  if (req.method === "GET") {
    res.status(200).send("OK");
    return;
  }
  if (req.method === "POST" && req.query.table === "ATTLOG") {
    const deviceSnap = await db.doc(`devices/${sn}`).get();
    const tenantId = deviceSnap.data()?.tenantId as string | undefined;
    if (!tenantId || !deviceSnap.get("deviceToken") || req.get("authorization") !== `Bearer ${deviceSnap.get("deviceToken")}`) {
      res.status(404).send("Unregistered device");
      return;
    }
    const gym = await db.doc(`tenants/${tenantId}`).get();
    if ((gym.get("accessUntil")?.toMillis() ?? 0) <= Date.now()) { res.sendStatus(403); return; }
    const raw = typeof req.body === "string" ? req.body : String(req.body ?? "");
    const lines = raw.split(/\r?\n/).filter((l) => l.trim().length > 0);
    for (const line of lines) {
      const [biometricUserId, timestamp] = line.split("\t");
      const time = Date.parse(timestamp);
      if (!biometricUserId || !Number.isFinite(time)) continue;
      const eventId = createHash("sha256").update(JSON.stringify([sn,biometricUserId,timestamp])).digest("hex");
      await gym.ref.collection("attendance").doc(eventId).set({
        memberId: biometricUserId.trim(),
        memberName: `Biometric #${biometricUserId.trim()}`,
        method: "essl",
        deviceSn: sn,
        checkedInAt: new Date(time).toISOString(),
      });
    }
    res.status(200).send("OK");
    return;
  }
  res.status(200).send("OK");
});

export { changeClassBooking, releaseClassOffers } from "./classes";
export {trackGymEntry} from "./attendance";
export {managePersonalTraining} from "./personal_training";
export {recordRetailSale} from "./retail";
export {scheduleMembershipPause} from "./membership_pause";
export {auditGymPayment,auditRetailReceipt,auditMembershipPause,auditFacilityChange} from "./audit";

export {changeGymBranch,listGymBranches,branchTeam} from "./branches";
export {joinGymChallenge} from "./challenges";
export {manageFamilyPlan} from "./families";
