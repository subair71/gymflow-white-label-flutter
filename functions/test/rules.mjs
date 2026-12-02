import {
  initializeTestEnvironment,
  assertFails,
  assertSucceeds,
} from "@firebase/rules-unit-testing";
import {
  doc,
  setDoc,
  getDoc,
  Timestamp,
  updateDoc,
  serverTimestamp,
  writeBatch,
  deleteField,
} from "firebase/firestore";
import fs from "node:fs";
const env = await initializeTestEnvironment({
  projectId: "demo-gymflow",
  firestore: { rules: fs.readFileSync("firestore.rules", "utf8") },
});
try {
  await env.withSecurityRulesDisabled(async (ctx) => {
    const db = ctx.firestore();
    for (const [gym, owner] of [
      ["a", "o"],
      ["b", "bOwner"],
      ["expired", "x"],
    ]) {
      await setDoc(doc(db, "tenants", gym), {
        ownerUid: owner,
        accessUntil: Timestamp.fromMillis(
          Date.now() + (gym === "expired" ? -1 : 1) * 86400000,
        ),
      });
      await setDoc(doc(db, "users", owner), { tenantId: gym, role: "owner" });
      await setDoc(doc(db, "tenants", gym, "members", "m"), {
        fullName: "Test",
      });
    }
    await setDoc(doc(db, "users", "s"), { tenantId: "a", role: "staff" });
    await setDoc(doc(db, "users", "member"), {
      tenantId: "a",
      role: "member",
      memberId: "m",
    });
  });
  const owner = env.authenticatedContext("o").firestore(),
    staff = env.authenticatedContext("s").firestore(),
    member = env.authenticatedContext("member").firestore(),
    expired = env.authenticatedContext("x").firestore();
  await assertFails(updateDoc(doc(staff, "users/s"), { role: "owner" }));
  await assertFails(
    updateDoc(doc(owner, "tenants/a"), { subscriptionStatus: "active" }),
  );
  await assertFails(getDoc(doc(staff, "tenants/b/members/m")));
  await assertFails(getDoc(doc(expired, "tenants/expired/members/m")));
  await assertSucceeds(getDoc(doc(expired, "tenants/expired")));
  await assertSucceeds(
    updateDoc(doc(owner, "tenants/a"), { gymName: "Fitness" }),
  );
  await assertSucceeds(getDoc(doc(member, "tenants/a/members/m")));
  await assertFails(getDoc(doc(member, "tenants/a/members/other")));
  await assertSucceeds(
    setDoc(doc(staff, "tenants/a/attendance/r"), { memberId: "m" }),
  );
  await assertFails(
    setDoc(doc(member, "tenants/a/attendance/r2"), { memberId: "m" }),
  );
  const sample = {
    type: "set",
    name: "Cable row",
    amount: 30,
    reps: 10,
    unit: "kg",
    recordedAt: Timestamp.now(),
  };
  await assertSucceeds(
    setDoc(doc(member, "tenants/a/members/m/trainingJournal/set1"), sample),
  );
  await assertFails(
    getDoc(doc(staff, "tenants/a/members/m/trainingJournal/set1")),
  );
  await assertFails(
    setDoc(doc(member, "tenants/a/members/other/trainingJournal/set1"), sample),
  );
  await assertFails(
    setDoc(doc(member, "tenants/a/classes/test/roster/m"), {
      status: "booked",
    }),
  );
  await assertFails(
    setDoc(doc(member, "tenants/a/facilityAssets/a"), { kind: "stock" }),
  );
  const pass = {
    member: "m",
    name: "Guest",
    used: false,
    issued: serverTimestamp(),
    expiry: Timestamp.fromMillis(Date.now() + 86400000),
  };
  await assertSucceeds(
    setDoc(doc(member, "tenants/a/guestPasses/visit"), pass),
  );
  await assertFails(
    setDoc(doc(member, "tenants/a/guestPasses/other"), {
      ...pass,
      member: "other",
    }),
  );
  await assertFails(
    updateDoc(doc(member, "tenants/a/guestPasses/visit"), { used: true }),
  );
  const redeemed = {
    used: true,
    redeemedBy: "s",
    redeemedAt: serverTimestamp(),
  };
  await assertSucceeds(
    updateDoc(doc(staff, "tenants/a/guestPasses/visit"), redeemed),
  );
  await assertFails(
    updateDoc(doc(staff, "tenants/a/guestPasses/visit"), redeemed),
  );
  await env.withSecurityRulesDisabled(async (ctx) => {
    const db = ctx.firestore();
    await setDoc(doc(db, "users/coach-user"), {
      tenantId: "a",
      role: "trainer",
    });
    await setDoc(doc(db, "tenants/a/coaching/m"), {
      coachUid: "coach-user",
      name: "Strength",
      exercises: [],
    });
  });
  const coach = env.authenticatedContext("coach-user").firestore();
  await assertFails(
    getDoc(doc(coach, "tenants/a/members/m/trainingJournal/set1")),
  );
  await assertSucceeds(
    updateDoc(doc(member, "tenants/a/members/m/trainingJournal/set1"), {
      shared: true,
    }),
  );
  await assertSucceeds(
    getDoc(doc(coach, "tenants/a/members/m/trainingJournal/set1")),
  );
  await assertSucceeds(
    updateDoc(doc(member, "tenants/a/members/m/trainingJournal/set1"), {
      shared: false,
    }),
  );
  await assertFails(
    getDoc(doc(coach, "tenants/a/members/m/trainingJournal/set1")),
  );
  const asset = doc(staff, "tenants/a/facilityAssets/treadmill"),
    ticket = doc(staff, "tenants/a/workOrders/repair");
  await assertSucceeds(
    setDoc(asset, {
      kind: "equipment",
      label: "Treadmill",
      status: "Ready",
      quantity: 0,
      reorder: 0,
      note: "",
    }),
  );
  const open = writeBatch(staff);
  open.update(asset, { workOrder: "repair", status: "Out of service" });
  open.set(ticket, {
    asset: "treadmill",
    label: "Treadmill",
    issue: "Belt",
    assigned: "Front desk",
    inspection: Timestamp.now(),
    status: "Open",
    openedAt: serverTimestamp(),
  });
  await assertSucceeds(open.commit());
  await assertSucceeds(updateDoc(ticket, { status: "In progress" }));
  const close = writeBatch(staff);
  close.update(ticket, { status: "Resolved" });
  close.update(asset, { status: "Ready", workOrder: deleteField() });
  await assertSucceeds(close.commit());
  await assertFails(getDoc(doc(member, "tenants/a/workOrders/repair")));
  const agreement = {
    title: "Gym rules",
    version: "v1",
    text: "Sample terms",
    published: serverTimestamp(),
  };
  await assertFails(setDoc(doc(staff, "tenants/a/agreements/v2"), agreement));
  await assertSucceeds(
    setDoc(doc(owner, "tenants/a/agreements/v1"), agreement),
  );
  const signature = {
    version: "v1",
    signature: "Member",
    acceptedAt: serverTimestamp(),
  };
  await assertFails(
    setDoc(
      doc(member, "tenants/a/members/other/signedAgreements/v1"),
      signature,
    ),
  );
  await assertSucceeds(
    setDoc(doc(member, "tenants/a/members/m/signedAgreements/v1"), signature),
  );
  await assertFails(
    updateDoc(doc(member, "tenants/a/members/m/signedAgreements/v1"), {
      signature: "Different",
    }),
  );
  const workout = {
    name: "Upper body A",
    exercises: ["Cable row"],
    startedAt: serverTimestamp(),
    finishedAt: null,
  };
  await assertSucceeds(
    setDoc(doc(member, "tenants/a/members/m/workouts/one"), workout),
  );
  await assertFails(getDoc(doc(staff, "tenants/a/members/m/workouts/one")));
  await assertSucceeds(
    updateDoc(doc(member, "tenants/a/members/m/workouts/one"), {
      finishedAt: serverTimestamp(),
    }),
  );
  await assertFails(
    updateDoc(doc(member, "tenants/a/members/m/workouts/one"), {
      exercises: [],
    }),
  );
  await assertFails(
    setDoc(doc(member, "tenants/a/ptPackages/m"), { available: 20 }),
  );
  await assertFails(getDoc(doc(member, "tenants/a/ptPackages/other")));
  await assertFails(
    getDoc(doc(member, "tenants/a/ptSlots/slot/private/booking")),
  );
  await env.withSecurityRulesDisabled(async (ctx) => {
    const db = ctx.firestore();
    await setDoc(doc(db, "tenants/other-location"), {
      ownerUid: "o",
      accessUntil: Timestamp.fromMillis(Date.now() + 86400000),
    });
    await setDoc(doc(db, "tenants/other-location/members/local"), {
      fullName: "Local",
    });
    await updateDoc(doc(db, "users/o"), { tenantId: "other-location" });
  });
  await assertFails(getDoc(doc(staff, "tenants/other-location/members/local")));
  await assertSucceeds(
    getDoc(doc(owner, "tenants/other-location/members/local")),
  );
  await assertFails(getDoc(doc(owner, "tenants/a/members/m")));
  await assertSucceeds(getDoc(doc(staff, "tenants/a/members/m")));
  console.log(
    "Tenant, member privacy, roster and facility access checks passed.",
  );
} finally {
  await env.cleanup();
}
