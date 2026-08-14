import 'package:flutter/material.dart';
import '../l10n/app_text.dart';
import '../models.dart';
import '../theme.dart';
import 'pressable.dart';

/// Short human-readable order timestamp, e.g. "Jul 6, 14:32".
String orderTimeLabel(DateTime? dt) {
  if (dt == null) return 'Just now';
  const months = ['Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', 'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'];
  final h = dt.hour.toString().padLeft(2, '0');
  final m = dt.minute.toString().padLeft(2, '0');
  return '${months[dt.month - 1]} ${dt.day}, $h:$m';
}

/// Accent colour for an order status.
Color orderStatusColor(String status) => switch (status) {
      'delivered' => AppColors.green,
      'delivering' => AppColors.primary,
      'cooking' => AppColors.amber,
      _ => AppColors.textMuted,
    };

/// Small rounded status pill (e.g. "Cooking"). Pass [label] to override the
/// default English text (e.g. a localized label).
class StatusBadge extends StatelessWidget {
  final String status;
  final String? label;
  const StatusBadge(this.status, {super.key, this.label});

  @override
  Widget build(BuildContext context) {
    final color = orderStatusColor(status);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(999),
      ),
      child: Text(label ?? orderStatusLabel(status),
          style: nunito(size: 12, weight: FontWeight.w800, color: color)),
    );
  }
}

/// Brand chip for a payment gateway — the Payme (teal #33CCCC) or Click
/// (blue #0072BC) name in white bold on the brand colour. Used instead of a
/// remote logo (no network images) on the checkout card, the method sheet and
/// the redirect sheet.
class PaymentBrandBadge extends StatelessWidget {
  // Official brand colours (kept out of AppColors — they're third-party brand
  // identity, not app theme tokens).
  static const Color paymeTeal = Color(0xFF33CCCC);
  static const Color clickBlue = Color(0xFF0072BC);

  /// `'payme'` or `'click'`.
  final String provider;
  final double fontSize;
  final EdgeInsets padding;
  const PaymentBrandBadge(
    this.provider, {
    super.key,
    this.fontSize = 13,
    this.padding = const EdgeInsets.symmetric(horizontal: 11, vertical: 6),
  });

  @override
  Widget build(BuildContext context) {
    final isPayme = provider == 'payme';
    final bg = isPayme ? paymeTeal : clickBlue;
    return Container(
      padding: padding,
      decoration: BoxDecoration(color: bg, borderRadius: BorderRadius.circular(10)),
      child: Text(
        isPayme ? 'Payme' : 'Click',
        style: nunito(size: fontSize, weight: FontWeight.w800, color: Colors.white),
      ),
    );
  }
}

/// Payment-status pill for an order, e.g. "✅ Paid via Payme",
/// "⏳ Cash on delivery", "⏳ Payment pending" or "❌ Payment failed".
class PaymentStatusBadge extends StatelessWidget {
  final OrderModel order;
  final AppText t;
  const PaymentStatusBadge({super.key, required this.order, required this.t});

  static String _providerTitle(String provider) => switch (provider) {
        'payme' => 'Payme',
        'click' => 'Click',
        'cash' => 'Cash',
        _ => 'Card',
      };

  @override
  Widget build(BuildContext context) {
    final String glyph;
    final String text;
    final Color color;
    if (order.isPaid) {
      glyph = '✅';
      text = '${t.paidVia} ${_providerTitle(order.paymentProvider)}';
      color = AppColors.green;
    } else if (order.paymentFailed) {
      glyph = '❌';
      text = t.paymentFailed;
      color = AppColors.primary;
    } else if (order.paymentProvider == 'cash') {
      glyph = '⏳';
      text = t.cashOnDelivery;
      color = AppColors.textMuted;
    } else {
      glyph = '⏳';
      text = t.paymentPending;
      color = AppColors.amber;
    }
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(999),
      ),
      child: Text('$glyph $text',
          style: nunito(size: 12, weight: FontWeight.w800, color: color)),
    );
  }
}

/// Gentle floating bob, used on hero emojis (the CSS `flt` keyframes).
class FloatingEmoji extends StatefulWidget {
  final String emoji;
  final double size;
  final Duration duration;
  const FloatingEmoji(
    this.emoji, {
    super.key,
    required this.size,
    this.duration = const Duration(seconds: 3),
  });

  @override
  State<FloatingEmoji> createState() => _FloatingEmojiState();
}

class _FloatingEmojiState extends State<FloatingEmoji>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c =
      AnimationController(vsync: this, duration: widget.duration)..repeat(reverse: true);

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _c,
      builder: (_, child) {
        final t = Curves.easeInOut.transform(_c.value);
        return Transform.translate(offset: Offset(0, -10 * t), child: child);
      },
      child: Text(widget.emoji, style: TextStyle(fontSize: widget.size)),
    );
  }
}

/// Round soft-shadowed icon button (back arrows, bell, etc.).
class CircleIconButton extends StatelessWidget {
  final String glyph;
  final double size;
  final double fontSize;
  final Color background;
  final Color? color;
  final VoidCallback? onTap;
  final List<BoxShadow>? shadow;

  const CircleIconButton({
    super.key,
    required this.glyph,
    this.size = 46,
    this.fontSize = 20,
    this.background = Colors.white,
    this.color,
    this.onTap,
    this.shadow,
  });

  @override
  Widget build(BuildContext context) {
    return PressableScale(
      onTap: onTap,
      child: Container(
        width: size,
        height: size,
        decoration: BoxDecoration(
          color: background,
          shape: BoxShape.circle,
          boxShadow: shadow ?? softShadow(blur: 18, y: 8, opacity: 0.14),
        ),
        alignment: Alignment.center,
        child: Text(
          glyph,
          style: TextStyle(fontSize: fontSize, color: color),
        ),
      ),
    );
  }
}

/// Title row with a back button used on Cart / Checkout / Tracking.
class HeaderBar extends StatelessWidget {
  final String title;
  final VoidCallback onBack;
  const HeaderBar({super.key, required this.title, required this.onBack});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(22, 8, 22, 18),
      child: Row(
        children: [
          CircleIconButton(
            glyph: '←',
            size: 44,
            color: AppColors.textDark,
            shadow: softShadow(blur: 16, y: 7, opacity: 0.10),
            onTap: onBack,
          ),
          const SizedBox(width: 14),
          Text(title, style: baloo(size: 24, weight: FontWeight.w800)),
        ],
      ),
    );
  }
}

/// White rounded card container.
class SoftCard extends StatelessWidget {
  final Widget child;
  final EdgeInsets padding;
  final double radius;
  const SoftCard({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(18),
    this.radius = 28,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: padding,
      decoration: BoxDecoration(
        color: AppColors.card,
        borderRadius: BorderRadius.circular(radius),
        boxShadow: softShadow(),
      ),
      child: child,
    );
  }
}

/// Small +/- stepper circle.
class StepperButton extends StatelessWidget {
  final String glyph;
  final double size;
  final double fontSize;
  final Color background;
  final Color color;
  final List<BoxShadow>? shadow;
  final VoidCallback onTap;

  const StepperButton({
    super.key,
    required this.glyph,
    required this.background,
    required this.color,
    required this.onTap,
    this.size = 48,
    this.fontSize = 30,
    this.shadow,
  });

  @override
  Widget build(BuildContext context) {
    return PressableScale(
      onTap: onTap,
      child: Container(
        width: size,
        height: size,
        decoration: BoxDecoration(
          color: background,
          shape: BoxShape.circle,
          boxShadow: shadow,
        ),
        alignment: Alignment.center,
        child: Text(
          glyph,
          style: baloo(size: fontSize, weight: FontWeight.w700, color: color, height: 1),
        ),
      ),
    );
  }
}

/// A dish's visual: the remote [Dish.imageUrl] when present, otherwise the
/// emoji as a fallback. Fills its parent (use inside a sized box).
class DishImage extends StatelessWidget {
  final Dish dish;
  final double emojiSize;
  final double borderRadius;
  const DishImage({
    super.key,
    required this.dish,
    required this.emojiSize,
    this.borderRadius = 0,
  });

  Widget _fallback() =>
      Center(child: Text(dish.emoji, style: TextStyle(fontSize: emojiSize)));

  @override
  Widget build(BuildContext context) {
    if (!dish.hasImage) return _fallback();
    return ClipRRect(
      borderRadius: BorderRadius.circular(borderRadius),
      child: Image.network(
        dish.imageUrl,
        fit: BoxFit.cover,
        width: double.infinity,
        height: double.infinity,
        // Web: fall back to an HTML <img> for cross-origin (no-CORS) images.
        webHtmlElementStrategy: WebHtmlElementStrategy.fallback,
        errorBuilder: (_, _, _) => _fallback(),
        loadingBuilder: (_, child, progress) =>
            progress == null ? child : _fallback(),
      ),
    );
  }
}

/// A restaurant's logo: the remote [Restaurant.imageUrl] clipped to a circle
/// when present, otherwise the emoji fallback. Place inside the coloured plate.
class RestaurantLogo extends StatelessWidget {
  final Restaurant restaurant;
  final double size;
  final double emojiSize;
  const RestaurantLogo({
    super.key,
    required this.restaurant,
    required this.size,
    required this.emojiSize,
  });

  Widget _emoji() => Text(restaurant.emoji, style: TextStyle(fontSize: emojiSize));

  @override
  Widget build(BuildContext context) {
    if (!restaurant.hasImage) return _emoji();
    return ClipOval(
      child: Image.network(
        restaurant.imageUrl,
        width: size,
        height: size,
        fit: BoxFit.cover,
        // On Flutter Web, fall back to an HTML <img> element so cross-origin
        // images without CORS headers (e.g. ImgBB) still display instead of
        // erroring out to the emoji.
        webHtmlElementStrategy: WebHtmlElementStrategy.fallback,
        loadingBuilder: (_, child, progress) => progress == null ? child : _emoji(),
        errorBuilder: (_, _, _) => _emoji(),
      ),
    );
  }
}

/// A restaurant's wide cover: the remote [Restaurant.imageUrl] (BoxFit.cover)
/// with a skeleton while loading, falling back to a coloured plate with the
/// emoji. Fills its parent — wrap in a sized box / ClipRRect / Hero.
class RestaurantCover extends StatelessWidget {
  final Restaurant restaurant;
  final double emojiSize;
  const RestaurantCover({super.key, required this.restaurant, this.emojiSize = 64});

  Widget _plate() => Container(
        color: restaurant.color,
        alignment: Alignment.center,
        child: Text(restaurant.emoji, style: TextStyle(fontSize: emojiSize)),
      );

  @override
  Widget build(BuildContext context) {
    if (!restaurant.hasImage) return _plate();
    return Image.network(
      restaurant.imageUrl,
      width: double.infinity,
      height: double.infinity,
      fit: BoxFit.cover,
      // Web: show cross-origin (no-CORS) images via an HTML <img> fallback.
      webHtmlElementStrategy: WebHtmlElementStrategy.fallback,
      loadingBuilder: (_, child, progress) => progress == null
          ? child
          : const SkeletonBox(width: double.infinity, height: double.infinity, radius: 0),
      errorBuilder: (_, _, _) => _plate(),
    );
  }
}

/// A soft pulsing placeholder block used by loading skeletons. Warm cream tones
/// keep it on-brand with the rest of the design.
class SkeletonBox extends StatefulWidget {
  final double? width;
  final double? height;
  final double radius;
  const SkeletonBox({super.key, this.width, this.height, this.radius = 12});

  @override
  State<SkeletonBox> createState() => _SkeletonBoxState();
}

class _SkeletonBoxState extends State<SkeletonBox>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c =
      AnimationController(vsync: this, duration: const Duration(milliseconds: 1100))
        ..repeat(reverse: true);

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _c,
      builder: (_, _) {
        final t = Curves.easeInOut.transform(_c.value);
        final color = Color.lerp(const Color(0xFFF3E7D4), const Color(0xFFFBF3E6), t)!;
        return Container(
          width: widget.width,
          height: widget.height,
          decoration: BoxDecoration(
            color: color,
            borderRadius: BorderRadius.circular(widget.radius),
          ),
        );
      },
    );
  }
}
