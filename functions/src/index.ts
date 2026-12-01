import * as admin from "firebase-admin";
import { onCall, onRequest, HttpsError } from "firebase-functions/v2/https";
import { onDocumentCreated } from "firebase-functions/v2/firestore";
import { onSchedule } from "firebase-functions/v2/scheduler";
import { defineSecret } from "firebase-functions/params";

admin.initializeApp();
const db = admin.firestore();

const whatsappToken = defineSecret("WHATSAPP_TOKEN");
const whatsappPhoneNumberId = defineSecret("WHATSAPP_PHONE_NUMBER_ID");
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
    const { tenantId, to, templateName, bodyParams } = request.data as {
      tenantId: string;
      to: string;
      templateName: string;
      bodyParams: string[];
    };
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
    if (!data || !data.sendWhatsAppReceipt || !data.memberPhone) return;

    const tenantId = event.params.tenantId;
    const params = [
      String(data.memberName ?? "Member"),
      `${data.currency ?? "AED"} ${data.amount ?? 0}`,
      String(data.planName ?? "Membership"),
    ];

    try {
      const response = await postToWhatsAppCloudApi(
        String(data.memberPhone),
        "gymflow_payment_receipt",
        params
      );
      await db.collection(`tenants/${tenantId}/whatsapp_logs`).add({
        to: data.memberPhone,
        templateName: "gymflow_payment_receipt",
        status: "sent",
        providerResponse: response,
        createdAt: admin.firestore.FieldValue.serverTimestamp(),
      });
    } catch (err) {
      await db.collection(`tenants/${tenantId}/whatsapp_logs`).add({
        to: data.memberPhone,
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
      const membersSnap = await db
        .collection(`tenants/${tenant.id}/members`)
        .where("status", "==", "active")
        .get();

      for (const mDoc of membersSnap.docs) {
        const member = mDoc.data();
        const expiry = new Date(member.expiryDate);
        if (expiry > now && expiry <= threeDaysAhead && member.phone) {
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
  { secrets: [whatsappVerifyToken] },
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
