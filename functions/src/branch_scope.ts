import { HttpsError } from "firebase-functions/v2/https";

/** Existing single-branch clients can omit the location. Multi-branch commands must bind it explicitly. */
export function checkBranch(
  expected: unknown,
  current: string,
  branchCount = 1,
) {
  if ((expected !== undefined || branchCount > 1) && expected !== current)
    throw new HttpsError(
      "failed-precondition",
      "The active branch changed. Reopen this screen and try again.",
    );
}
