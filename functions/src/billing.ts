export interface CustomerInfo {
  request_date_ms: number;
  subscriber: {
    entitlements: Record<
      string,
      { expires_date: string | null; product_identifier: string }
    >;
    subscriptions: Record<
      string,
      {
        grace_period_expires_date?: string | null;
        is_sandbox?: boolean;
        store?: string;
      }
    >;
  };
}

// A Play subscription always has an end date, even after auto-renew is cancelled.
export function paidUntil(
  info: CustomerInfo,
  allowSandbox: boolean,
  slot = 1,
): number {
  const id = slot === 1 ? "pro_gym" : "pro_gym_branch_" + slot;
  const entitlement = info.subscriber.entitlements[id];
  if (!entitlement) return 0;
  // Require a distinct Play subscription for each additional location.
  if (
    slot > 1 &&
    Object.entries(info.subscriber.entitlements).some(
      ([key, other]) =>
        key !== id &&
        /^pro_gym(?:_branch_\d+)?$/.test(key) &&
        other.product_identifier.split(":")[0] ===
          entitlement.product_identifier.split(":")[0],
    )
  )
    return 0;
  const subscription =
    info.subscriber.subscriptions[entitlement.product_identifier];
  if (
    subscription?.store !== "play_store" ||
    (subscription.is_sandbox && !allowSandbox)
  )
    return 0;
  const expiry = Date.parse(entitlement.expires_date ?? "");
  const grace = Date.parse(subscription.grace_period_expires_date ?? "");
  return Math.max(
    Number.isFinite(expiry) ? expiry : 0,
    Number.isFinite(grace) ? grace : 0,
  );
}
