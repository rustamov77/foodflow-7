import 'dart:math';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'pressable.dart';

/// Marks the cart icon in the bottom nav so the "fly to cart" animation knows
/// where to land. This is the *fallback* target used on Home (and anywhere no
/// screen registered its own cart button), keeping the classic fly-down
/// behaviour.
final GlobalKey cartIconKey = GlobalKey();

/// A priority stack of on-screen cart targets. Screens that show their own cart
/// icon (restaurant / dish detail) push their key on entry and pop it on
/// dispose; [flyToCart] always lands in the most-recently-registered one that's
/// currently laid out, falling back to the bottom-nav [cartIconKey].
final List<GlobalKey> _flyTargets = <GlobalKey>[];

/// Registers [key] as the current top-priority fly-to-cart target.
void registerFlyTarget(GlobalKey key) {
  _flyTargets.remove(key); // avoid duplicates; move to top if re-registered
  _flyTargets.add(key);
}

/// Removes [key] from the target stack (call from the owner's dispose).
void unregisterFlyTarget(GlobalKey key) => _flyTargets.remove(key);

/// Resolves the render box of the highest-priority target that's actually laid
/// out right now, or the bottom-nav fallback.
RenderBox? _resolveTargetBox() {
  for (var i = _flyTargets.length - 1; i >= 0; i--) {
    final box = _flyTargets[i].currentContext?.findRenderObject() as RenderBox?;
    if (box != null && box.hasSize) return box;
  }
  final fallback = cartIconKey.currentContext?.findRenderObject() as RenderBox?;
  return (fallback != null && fallback.hasSize) ? fallback : null;
}

/// Launches a small emoji that arcs from [from] to the current cart target
/// (a screen's floating cart if registered, otherwise the bottom-nav icon).
void flyToCart(BuildContext context, {required Offset from, required String emoji, double size = 30}) {
  final overlay = Overlay.maybeOf(context);
  final box = _resolveTargetBox();
  if (box == null || overlay == null) return;
  final to = box.localToGlobal(box.size.center(Offset.zero));
  // Keep the arc's apex out from under the status bar / notch.
  final minY = (MediaQuery.maybeOf(context)?.padding.top ?? 0) + 8;

  late OverlayEntry entry;
  entry = OverlayEntry(
    builder: (_) => _FlyingEmoji(
      from: from,
      to: to,
      minY: minY,
      emoji: emoji,
      size: size,
      onDone: () => entry.remove(),
    ),
  );
  overlay.insert(entry);
}

Offset _quadBezier(Offset p0, Offset p1, Offset p2, double t) {
  final u = 1 - t;
  return p0 * (u * u) + p1 * (2 * u * t) + p2 * (t * t);
}

class _FlyingEmoji extends StatefulWidget {
  final Offset from;
  final Offset to;
  final double minY;
  final String emoji;
  final double size;
  final VoidCallback onDone;
  const _FlyingEmoji({
    required this.from,
    required this.to,
    required this.minY,
    required this.emoji,
    required this.size,
    required this.onDone,
  });

  @override
  State<_FlyingEmoji> createState() => _FlyingEmojiState();
}

class _FlyingEmojiState extends State<_FlyingEmoji> with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 520),
  )..forward().whenComplete(widget.onDone);

  late final Offset _control = _computeControl(widget.from, widget.to, widget.minY);

  /// Control point for the arc. It sits above both endpoints (the classic
  /// fly-down look on Home is unchanged). When flying *up* to a cart above the
  /// button, a straight vertical would look flat, so the control is nudged
  /// sideways for a gentle S-curve, and its Y is clamped to [minY] so the apex
  /// stays on-screen and below the safe-area inset.
  static Offset _computeControl(Offset from, Offset to, double minY) {
    final goingUp = to.dy < from.dy;
    final lateral = goingUp ? (from.dx >= to.dx ? 60.0 : -60.0) : 0.0;
    final y = (min(from.dy, to.dy) - 150).clamp(minY, double.infinity);
    return Offset((from.dx + to.dx) / 2 + lateral, y);
  }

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
        final t = Curves.easeInOutCubic.transform(_c.value);
        final pos = _quadBezier(widget.from, _control, widget.to, t);
        final scale = 1.0 - 0.55 * t;
        final opacity = t < 0.85 ? 1.0 : (1 - (t - 0.85) / 0.15);
        return Positioned(
          left: pos.dx - widget.size / 2,
          top: pos.dy - widget.size / 2,
          child: Opacity(
            opacity: opacity.clamp(0.0, 1.0),
            child: Transform.scale(
              scale: scale,
              child: Text(widget.emoji, style: TextStyle(fontSize: widget.size)),
            ),
          ),
        );
      },
    );
  }
}

/// A press-scaled button that, on tap, fires light haptics, launches the
/// [emoji] flying to the cart, then runs [onAdd].
class FlyToCartButton extends StatefulWidget {
  final Widget child;
  final String emoji;
  final VoidCallback onAdd;

  /// Optional gate: when it returns false the flight is skipped (but [onAdd] is
  /// still called, e.g. to surface a conflict dialog). Defaults to always fly.
  final bool Function()? shouldFly;

  const FlyToCartButton({
    super.key,
    required this.child,
    required this.emoji,
    required this.onAdd,
    this.shouldFly,
  });

  @override
  State<FlyToCartButton> createState() => _FlyToCartButtonState();
}

class _FlyToCartButtonState extends State<FlyToCartButton> {
  final GlobalKey _key = GlobalKey();

  void _handle() {
    HapticFeedback.lightImpact();
    // Only launch the emoji when the tap will actually add the dish, so a
    // conflict/closed case doesn't falsely animate a landing in the cart.
    if (widget.shouldFly?.call() ?? true) {
      final ctx = _key.currentContext;
      if (ctx != null) {
        final box = ctx.findRenderObject() as RenderBox?;
        if (box != null && box.hasSize) {
          flyToCart(context, from: box.localToGlobal(box.size.center(Offset.zero)), emoji: widget.emoji);
        }
      }
    }
    widget.onAdd();
  }

  @override
  Widget build(BuildContext context) {
    return PressableScale(
      onTap: _handle,
      child: KeyedSubtree(key: _key, child: widget.child),
    );
  }
}
