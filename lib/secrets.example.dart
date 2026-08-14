// Copy this file to `lib/secrets.dart` and fill in your real keys.
// `lib/secrets.dart` is git-ignored and must NOT be committed.

/// Get a free key at https://api.imgbb.com/ (My account → API).
const String imgbbApiKey = 'YOUR_IMGBB_API_KEY';

// ---- Payments (Payme / Click) ----
//
// Keep demo mode ON until you have a real merchant account AND a Merchant API
// backend (Payme CheckPerformTransaction/CreateTransaction/PerformTransaction;
// Click Prepare/Complete callbacks) that flips an order's `paymentStatus` to
// 'paid'. In demo mode the Checkout flow simulates the redirect and lets you
// mark payments paid/failed by hand, while still building real-format URLs.
const bool kPaymentDemoMode = true;

/// Payme merchant (cashbox) id — real value looks like a 24-hex string.
const String kPaymeMerchantId = 'DEMO_MERCHANT';

/// Click service id and merchant id (both issued in the Click merchant cabinet).
const String kClickServiceId = 'DEMO_SERVICE';
const String kClickMerchantId = 'DEMO_MERCHANT';

/// Demo USD→UZS exchange rate. App prices are in USD; payment links and the
/// "≈ … сум" hints convert with this rate.
const int kUzsPerUsd = 12800;
