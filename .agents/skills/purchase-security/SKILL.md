---
name: purchase-security
description: "Review Scream Beam Simulator server purchase validation, pass ownership refresh, receipt idempotency, durable grants and safe failure recovery."
---

# Purchase Security

Use the [monetization brief](../../../docs/MONETIZATION.md) for offer scope and the [economy review](../../../docs/ECONOMY_REVIEW.md) for pacing evidence.

Trace an allowlisted key from [ShopCatalog](../../../src/ReplicatedStorage/Shared/ShopCatalog.luau) to [Commerce](../../../src/ServerScriptService/Commerce.luau). Verify eligibility, active session, save readiness, positive unique offer mapping, sale gate and request limits. Never take price, ownership, grant quantity or purchase completion from a client.

For passes, refresh [server ownership](../../../src/ServerScriptService/Entitlements.luau) on join and after a known successful prompt. Protect against stale lookups and departure. For repeatable products, route through the existing receipt handler and [BoostLedger](../../../src/ReplicatedStorage/Shared/BoostLedger.luau). Atomically persist the grant and receipt deduplication marker. Only acknowledge a confirmed durable result.

Exercise duplicate delivery, lost response, simultaneous requests, shutdown, unavailable storage, unknown product, saturated ledger and reconnect in local fixtures. Leave unresolved purchases pending. Preserve retired owner and receipt mappings during rollback. No live transaction is needed for this review.
