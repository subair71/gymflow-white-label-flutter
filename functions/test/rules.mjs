import {
  initializeTestEnvironment,
  assertFails,
  assertSucceeds,
} from "@firebase/rules-unit-testing";
import { doc, setDoc, getDoc, Timestamp, updateDoc } from "firebase/firestore";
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
  console.log("10 tenant access checks passed");
} finally {
  await env.cleanup();
}
