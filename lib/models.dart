import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';

import 'secrets.dart';

/// Formats a price like `$12.99`. Shared across catalog and cart UI.
String money(double n) => '\$${n.toStringAsFixed(2)}';

/// Converts a USD amount to UZS using the demo exchange rate ([kUzsPerUsd]).
/// App prices are stored in USD; payment links and the "≈ … сум" hints use this.
double usdToUzs(double usd) => usd * kUzsPerUsd;

/// Formats a UZS amount with thousands grouped by spaces, e.g. `245 000 сум`.
/// "сум" reads the same in the app's en + ru copy (Uzbekistan), so it's baked in.
String moneyUzs(double uzs) {
  final digits = uzs.round().toString();
  final buf = StringBuffer();
  for (var i = 0; i < digits.length; i++) {
    if (i > 0 && (digits.length - i) % 3 == 0) buf.write(' ');
    buf.write(digits[i]);
  }
  return '$buf сум';
}

/// Parses a Firestore hex colour string (e.g. `"FFE0D2"` or `"#FFE0D2"`,
/// optionally 8-digit ARGB) into a [Color]. Falls back to the cream surface.
Color colorFromHex(String? hex) {
  var h = (hex ?? '').replaceAll('#', '').trim();
  if (h.length == 6) h = 'FF$h'; // assume opaque
  final value = int.tryParse(h, radix: 16);
  return value == null ? const Color(0xFFFFF6E9) : Color(value);
}

/// Serialises a [Color] back to a 6-digit RGB hex string (e.g. `"FFE0D2"`).
String hexFromColor(Color color) =>
    (color.toARGB32() & 0xFFFFFF).toRadixString(16).padLeft(6, '0').toUpperCase();

class Tag {
  final String emoji;
  final String label;
  const Tag(this.emoji, this.label);

  Map<String, dynamic> toMap() => {'emoji': emoji, 'label': label};

  factory Tag.fromMap(Map<String, dynamic> map) =>
      Tag(map['emoji'] as String? ?? '', map['label'] as String? ?? '');
}

class Dish {
  final String id;
  final String name;
  final String emoji;

  /// Optional remote image. When empty, [emoji] is used as the visual fallback.
  final String imageUrl;
  final Color color;
  final double price;
  final double rating;
  final String category;
  final String description;
  final List<Tag> tags;

  /// Owning restaurant id (empty until dishes are assigned to restaurants).
  final String restaurantId;

  const Dish({
    required this.id,
    required this.name,
    required this.emoji,
    required this.color,
    required this.price,
    required this.rating,
    required this.category,
    required this.description,
    required this.tags,
    this.imageUrl = '',
    this.restaurantId = '',
  });

  bool get hasImage => imageUrl.isNotEmpty;

  factory Dish.fromFirestore(DocumentSnapshot<Map<String, dynamic>> doc) {
    final d = doc.data() ?? const {};
    return Dish(
      id: doc.id,
      name: d['name'] as String? ?? '',
      emoji: d['emoji'] as String? ?? '🍽️',
      imageUrl: d['imageUrl'] as String? ?? '',
      color: colorFromHex(d['color'] as String?),
      price: (d['price'] as num?)?.toDouble() ?? 0,
      rating: (d['rating'] as num?)?.toDouble() ?? 0,
      category: d['category'] as String? ?? '',
      description: d['description'] as String? ?? '',
      tags: (d['tags'] as List<dynamic>? ?? const [])
          .map((t) => Tag.fromMap(Map<String, dynamic>.from(t as Map)))
          .toList(),
      restaurantId: d['restaurantId'] as String? ?? '',
    );
  }

  /// Document body for seeding / writing to Firestore. Colour is stored as hex.
  Map<String, dynamic> toFirestore({int? order}) => {
        'name': name,
        'emoji': emoji,
        'imageUrl': imageUrl,
        'color': hexFromColor(color),
        'price': price,
        'rating': rating,
        'category': category,
        'description': description,
        'tags': tags.map((t) => t.toMap()).toList(),
        'restaurantId': restaurantId,
        'order': ?order,
      };
}

/// A restaurant shown in the Home "Restaurants" strip.
class Restaurant {
  final String id;
  final String name;
  final String emoji;

  /// Optional remote logo. When empty, [emoji] on [color] is the fallback.
  final String imageUrl;
  final Color color;
  final double rating;

  /// Human-readable delivery estimate, e.g. "20–30 min".
  final String deliveryTimeLabel;

  /// Delivery fee in dollars; 0 means Free.
  final double deliveryFee;
  final List<String> categories;
  final String description;
  final bool isOpen;

  const Restaurant({
    required this.id,
    required this.name,
    required this.emoji,
    required this.color,
    required this.rating,
    required this.deliveryTimeLabel,
    this.deliveryFee = 0,
    this.categories = const [],
    this.description = '',
    this.imageUrl = '',
    this.isOpen = true,
  });

  bool get hasImage => imageUrl.isNotEmpty;
  bool get freeDelivery => deliveryFee <= 0;

  factory Restaurant.fromFirestore(DocumentSnapshot<Map<String, dynamic>> doc) {
    final d = doc.data() ?? const {};
    return Restaurant(
      id: doc.id,
      name: d['name'] as String? ?? '',
      emoji: d['emoji'] as String? ?? '🍴',
      imageUrl: d['imageUrl'] as String? ?? '',
      color: colorFromHex(d['color'] as String?),
      rating: (d['rating'] as num?)?.toDouble() ?? 0,
      deliveryTimeLabel: d['deliveryTimeLabel'] as String? ?? '',
      deliveryFee: (d['deliveryFee'] as num?)?.toDouble() ?? 0,
      categories: (d['categories'] as List<dynamic>? ?? const [])
          .whereType<String>()
          .toList(),
      description: d['description'] as String? ?? '',
      isOpen: d['isOpen'] as bool? ?? true,
    );
  }

  Map<String, dynamic> toFirestore({int? order}) => {
        'name': name,
        'emoji': emoji,
        'imageUrl': imageUrl,
        'color': hexFromColor(color),
        'rating': rating,
        'deliveryTimeLabel': deliveryTimeLabel,
        'deliveryFee': deliveryFee,
        'categories': categories,
        'description': description,
        'isOpen': isOpen,
        'order': ?order,
      };
}

class Promo {
  final String title;
  final String subtitle;
  final String cta;
  final String emoji;
  final Color color;
  final Color fg;

  /// What tapping the banner does. Understood forms:
  /// `category:<Name>` (filter the menu), `search:<query>` (search the menu),
  /// or `none` (just scroll to the menu). Defaults to `none`.
  final String action;

  const Promo({
    required this.title,
    required this.subtitle,
    required this.cta,
    required this.emoji,
    required this.color,
    required this.fg,
    this.action = 'none',
  });

  factory Promo.fromFirestore(DocumentSnapshot<Map<String, dynamic>> doc) {
    final d = doc.data() ?? const {};
    return Promo(
      title: d['title'] as String? ?? '',
      subtitle: d['subtitle'] as String? ?? '',
      cta: d['cta'] as String? ?? '',
      emoji: d['emoji'] as String? ?? '',
      color: colorFromHex(d['color'] as String? ?? 'E84C3D'),
      fg: colorFromHex(d['fg'] as String? ?? 'FFFFFF'),
      action: d['action'] as String? ?? 'none',
    );
  }

  Map<String, dynamic> toFirestore({int? order}) => {
        'title': title,
        'subtitle': subtitle,
        'cta': cta,
        'emoji': emoji,
        'color': hexFromColor(color),
        'fg': hexFromColor(fg),
        'action': action,
        'order': ?order,
      };
}

class FoodCategory {
  final String name;
  final String icon;
  final Color color;
  const FoodCategory(this.name, this.icon, this.color);
}

class CartLine {
  final String id;
  int qty;
  CartLine(this.id, this.qty);

  Map<String, dynamic> toJson() => {'id': id, 'qty': qty};

  factory CartLine.fromJson(Map<String, dynamic> json) =>
      CartLine(json['id'] as String, (json['qty'] as num).toInt());
}

// ---- Payment ----

/// How the order is paid. `cash` is the always-present default; `card` is a
/// (mock) saved card; `payme` / `click` are the Uzbek payment gateways (demo
/// integration — see payment_gateway_service.dart). No real card processing
/// happens anywhere in the app.
enum PaymentType { card, cash, payme, click }

// ---- Payment status (of an order) ----
// `pending` — created, not paid yet (also the resting state for cash on
// delivery). `paid` — the gateway confirmed (simulated in demo). `failed` — the
// gateway declined; the order stays so the user can retry with another method.
const String kPaymentPending = 'pending';
const String kPaymentPaid = 'paid';
const String kPaymentFailed = 'failed';

/// A saved payment method. For cards only the [brand], [last4] and [expiry] are
/// kept — the full card number and CVV are NEVER stored or sent to Firestore.
class PaymentMethod {
  final String id;
  final PaymentType type;
  final String brand; // 'Visa' / 'Mastercard' / 'Card' (cards only)
  final String last4;
  final String expiry; // 'MM/YY'

  const PaymentMethod({
    required this.id,
    required this.type,
    this.brand = '',
    this.last4 = '',
    this.expiry = '',
  });

  /// The un-removable default method.
  static const PaymentMethod cash = PaymentMethod(id: 'cash', type: PaymentType.cash);

  /// The two Uzbek payment gateways. Like [cash] they're always present and are
  /// never persisted (re-added on every load), so they carry no card data.
  static const PaymentMethod payme = PaymentMethod(id: 'payme', type: PaymentType.payme);
  static const PaymentMethod click = PaymentMethod(id: 'click', type: PaymentType.click);

  bool get isCash => type == PaymentType.cash;
  bool get isPayme => type == PaymentType.payme;
  bool get isClick => type == PaymentType.click;

  /// A gateway that redirects to an external payment page (Payme / Click).
  bool get isGateway => isPayme || isClick;

  /// Stable key written to [OrderModel.paymentProvider].
  String get providerKey => switch (type) {
        PaymentType.cash => 'cash',
        PaymentType.payme => 'payme',
        PaymentType.click => 'click',
        PaymentType.card => 'card',
      };

  /// Visual glyph for lists/checkout. Gateways render a branded badge in the UI
  /// instead of this glyph; it's only a fallback.
  String get emoji => switch (type) {
        PaymentType.cash => '💵',
        PaymentType.payme => '🅿️',
        PaymentType.click => '🔵',
        PaymentType.card => '💳',
      };

  /// Stable, non-localized label (also what gets snapshotted onto an order),
  /// e.g. "Visa •••• 4242", "Payme" or "Cash on delivery".
  String get label => switch (type) {
        PaymentType.cash => 'Cash on delivery',
        PaymentType.payme => 'Payme',
        PaymentType.click => 'Click',
        PaymentType.card => '$brand •••• $last4',
      };

  Map<String, dynamic> toJson() => {
        'id': id,
        'type': type.name,
        'brand': brand,
        'last4': last4,
        'expiry': expiry,
      };

  factory PaymentMethod.fromJson(Map<String, dynamic> json) => PaymentMethod(
        id: json['id'] as String? ?? '',
        type: PaymentType.values.firstWhere(
          (e) => e.name == json['type'],
          orElse: () => PaymentType.card,
        ),
        brand: json['brand'] as String? ?? '',
        last4: json['last4'] as String? ?? '',
        expiry: json['expiry'] as String? ?? '',
      );
}

// ---- Orders ----

/// The ordered status lifecycle. Index maps to the tracking timeline step.
/// `cancelled` is a terminal off-timeline status and is deliberately not here.
const List<String> kOrderStatuses = ['placed', 'cooking', 'delivering', 'delivered'];

/// The terminal status when a customer cancels a still-'placed' order.
const String kOrderCancelled = 'cancelled';

int orderStatusStep(String status) {
  // Cancelled orders sit off the timeline; treat as step 0.
  if (status == kOrderCancelled) return 0;
  final i = kOrderStatuses.indexOf(status);
  return i < 0 ? 0 : i;
}

String orderStatusLabel(String status) => switch (status) {
      'placed' => 'Order placed',
      'cooking' => 'Cooking',
      'delivering' => 'On the way',
      'delivered' => 'Delivered',
      kOrderCancelled => 'Cancelled',
      _ => status,
    };

/// A line captured at order time (name/price/emoji are snapshotted so orders
/// don't change if the catalog later changes).
class OrderItem {
  final String id;
  final String name;
  final String emoji;
  final int qty;
  final double price;
  final Color color;

  const OrderItem({
    required this.id,
    required this.name,
    required this.emoji,
    required this.qty,
    required this.price,
    required this.color,
  });

  double get lineTotal => price * qty;

  Map<String, dynamic> toMap() => {
        'id': id,
        'name': name,
        'emoji': emoji,
        'qty': qty,
        'price': price,
        'color': hexFromColor(color),
      };

  factory OrderItem.fromMap(Map<String, dynamic> m) => OrderItem(
        id: m['id'] as String? ?? '',
        name: m['name'] as String? ?? '',
        emoji: m['emoji'] as String? ?? '🍽️',
        qty: (m['qty'] as num?)?.toInt() ?? 1,
        price: (m['price'] as num?)?.toDouble() ?? 0,
        color: colorFromHex(m['color'] as String?),
      );
}

class OrderModel {
  final String id;
  final List<OrderItem> items;
  final double total;
  final String status;
  final DateTime? createdAt;
  final String address;

  /// Delivery point (from the map picker). Null if the user never picked one.
  final GeoPoint? location;

  /// Selected payment method label (mock), e.g. "Visa •••• 4242" or "Payme".
  final String paymentMethod;

  /// Which payment rail: `'cash'` | `'card'` | `'payme'` | `'click'`.
  final String paymentProvider;

  /// Payment lifecycle: [kPaymentPending] | [kPaymentPaid] | [kPaymentFailed].
  /// Cash rests at `pending` (paid on delivery); gateways flip to paid/failed.
  final String paymentStatus;

  /// The customer's display name at order time (or 'Guest').
  final String customerName;

  /// The restaurant this order was placed with (id + snapshotted name).
  final String restaurantId;
  final String restaurantName;

  const OrderModel({
    required this.id,
    required this.items,
    required this.total,
    required this.status,
    required this.createdAt,
    required this.address,
    this.location,
    this.paymentMethod = '',
    this.paymentProvider = 'cash',
    this.paymentStatus = kPaymentPending,
    this.customerName = '',
    this.restaurantId = '',
    this.restaurantName = '',
  });

  int get step => orderStatusStep(status);
  int get itemCount => items.fold(0, (a, i) => a + i.qty);

  bool get isPaid => paymentStatus == kPaymentPaid;
  bool get paymentFailed => paymentStatus == kPaymentFailed;

  double? get lat => location?.latitude;
  double? get lng => location?.longitude;

  /// Document body (createdAt + userId are added by the repository).
  Map<String, dynamic> toFirestore() => {
        'items': items.map((i) => i.toMap()).toList(),
        'total': total,
        'status': status,
        'address': address,
        'location': ?location,
        'paymentMethod': paymentMethod,
        'paymentProvider': paymentProvider,
        'paymentStatus': paymentStatus,
        'customerName': customerName,
        'restaurantId': restaurantId,
        'restaurantName': restaurantName,
      };

  factory OrderModel.fromFirestore(DocumentSnapshot<Map<String, dynamic>> doc) {
    final d = doc.data() ?? const {};
    final ts = d['createdAt'];
    return OrderModel(
      id: doc.id,
      items: (d['items'] as List<dynamic>? ?? const [])
          .map((e) => OrderItem.fromMap(Map<String, dynamic>.from(e as Map)))
          .toList(),
      total: (d['total'] as num?)?.toDouble() ?? 0,
      status: d['status'] as String? ?? 'placed',
      createdAt: ts is Timestamp ? ts.toDate() : null,
      address: d['address'] as String? ?? '',
      location: d['location'] as GeoPoint?,
      paymentMethod: d['paymentMethod'] as String? ?? '',
      paymentProvider: d['paymentProvider'] as String? ?? 'cash',
      paymentStatus: d['paymentStatus'] as String? ?? kPaymentPending,
      customerName: d['customerName'] as String? ?? '',
      restaurantId: d['restaurantId'] as String? ?? '',
      restaurantName: d['restaurantName'] as String? ?? '',
    );
  }
}

// ---- Admin roles (multi-tenant admin) ----

/// Admin role type. `super_` sees everything; `restaurant` is scoped to one
/// restaurant. (`super` is a Dart keyword, hence the trailing underscore.)
enum AdminRoleType { super_, restaurant }

/// A row in the `admins` collection (doc id = the admin's lowercase email).
class AdminRole {
  final String email;
  final AdminRoleType role;

  /// Only meaningful for [AdminRoleType.restaurant].
  final String restaurantId;

  const AdminRole({
    required this.email,
    required this.role,
    this.restaurantId = '',
  });

  bool get isSuper => role == AdminRoleType.super_;

  factory AdminRole.fromFirestore(DocumentSnapshot<Map<String, dynamic>> doc) {
    final d = doc.data() ?? const {};
    return AdminRole(
      email: doc.id,
      role: d['role'] == 'super' ? AdminRoleType.super_ : AdminRoleType.restaurant,
      restaurantId: d['restaurantId'] as String? ?? '',
    );
  }

  /// Body for writing an admin doc. `createdAt` is added by the repository.
  Map<String, dynamic> toFirestore() => {
        'role': role == AdminRoleType.super_ ? 'super' : 'restaurant',
        'restaurantId': restaurantId,
      };
}
