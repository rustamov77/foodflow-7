import 'dart:convert';

import '../secrets.dart';

/// A payment gateway that redirects the customer to an external checkout page.
///
/// This models the *client* half of a real Payme/Click integration: it only
/// builds the redirect URL. In production the customer pays on that page and the
/// provider then calls YOUR Merchant API backend (server-to-server) to actually
/// confirm the transaction and flip the order's `paymentStatus` to 'paid'. This
/// app has no such backend, so [kPaymentDemoMode] drives a simulated confirm on
/// the Checkout sheet instead. The URLs below are built in the genuine provider
/// format, so opening them hits the real Payme/Click pages (which just reject
/// the demo merchant id — expected, and enough to demonstrate the link format).
abstract class PaymentGateway {
  const PaymentGateway();

  /// Stable key stored on the order (`'payme'` | `'click'`).
  String get id;

  /// Human-facing brand name ("Payme" / "Click").
  String get title;

  /// Builds the real-format checkout URL for [orderId] and [amountUzs] (the
  /// amount in Uzbek so'm; providers each expect their own sub-unit — Payme
  /// wants tiyin, Click wants so'm — handled inside each implementation).
  Uri buildPaymentUrl({required String orderId, required double amountUzs});
}

/// Payme (Paycom) checkout link.
///
/// Format: `https://checkout.paycom.uz/<base64>` where the payload is
/// `m=<merchantId>;ac.<field>=<value>;a=<amountInTiyin>`. We pass the order id
/// as the `order_id` account field and the amount in **tiyin** (so'm × 100).
///
/// In production, after the customer pays on this page, Payme calls your
/// Merchant API endpoint with CheckPerformTransaction → CreateTransaction →
/// PerformTransaction; only your PerformTransaction handler should mark the
/// order paid. None of that server side exists in this demo build.
class PaymeGateway extends PaymentGateway {
  const PaymeGateway();

  @override
  String get id => 'payme';

  @override
  String get title => 'Payme';

  @override
  Uri buildPaymentUrl({required String orderId, required double amountUzs}) {
    final amountTiyin = (amountUzs * 100).round();
    final payload = 'm=$kPaymeMerchantId;ac.order_id=$orderId;a=$amountTiyin';
    final encoded = base64.encode(utf8.encode(payload));
    return Uri.parse('https://checkout.paycom.uz/$encoded');
  }
}

/// Click checkout link.
///
/// Format: `https://my.click.uz/services/pay?service_id=<id>&merchant_id=<id>`
/// `&amount=<amountInSum>&transaction_param=<orderId>`. Click's `amount` is in
/// whole so'm (not tiyin), and `transaction_param` carries our order id.
///
/// In production Click then calls your backend's Prepare and Complete callbacks
/// (server-to-server); your Complete handler is what marks the order paid. That
/// backend does not exist in this demo build.
class ClickGateway extends PaymentGateway {
  const ClickGateway();

  @override
  String get id => 'click';

  @override
  String get title => 'Click';

  @override
  Uri buildPaymentUrl({required String orderId, required double amountUzs}) {
    final amountSum = amountUzs.round();
    return Uri.parse(
      'https://my.click.uz/services/pay'
      '?service_id=$kClickServiceId'
      '&merchant_id=$kClickMerchantId'
      '&amount=$amountSum'
      '&transaction_param=$orderId',
    );
  }
}

/// Resolves a gateway from an order's `paymentProvider` key, or null for
/// non-gateway rails (cash / card).
PaymentGateway? gatewayForProvider(String provider) => switch (provider) {
      'payme' => const PaymeGateway(),
      'click' => const ClickGateway(),
      _ => null,
    };
