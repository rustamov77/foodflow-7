import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import '../l10n/app_text.dart';
import '../models.dart';
import '../providers/locale_provider.dart';
import '../providers/payment_provider.dart';
import '../theme.dart';
import '../widgets/common.dart';
import '../widgets/pressable.dart';

/// Manage saved (mock) payment methods: select, delete cards, add a new card.
class PaymentMethodsScreen extends StatelessWidget {
  const PaymentMethodsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final t = context.watch<LocaleProvider>().t;
    final payment = context.watch<PaymentProvider>();
    final methods = payment.methods;

    return Scaffold(
      backgroundColor: AppColors.screenBg,
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.only(bottom: 30),
          children: [
            const SizedBox(height: 12),
            HeaderBar(title: t.paymentMethods, onBack: () => Navigator.of(context).pop()),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 22),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Center(child: Text('💳', style: TextStyle(fontSize: 56))),
                  const SizedBox(height: 20),
                  SoftCard(
                    padding: const EdgeInsets.symmetric(vertical: 6),
                    child: Column(
                      children: [
                        for (int i = 0; i < methods.length; i++) ...[
                          if (i > 0)
                            const Divider(
                                height: 1, thickness: 1, indent: 18, endIndent: 18, color: AppColors.divider),
                          _MethodRow(
                            method: methods[i],
                            selected: methods[i].id == payment.selectedId,
                            t: t,
                            onTap: () => payment.select(methods[i].id),
                            onRemove: methods[i].isCash ? null : () => payment.removeCard(methods[i].id),
                          ),
                        ],
                      ],
                    ),
                  ),
                  const SizedBox(height: 20),
                  PressableScale(
                    onTap: () => showAddCardSheet(context),
                    child: Container(
                      width: double.infinity,
                      padding: const EdgeInsets.symmetric(vertical: 16),
                      decoration: BoxDecoration(
                        color: AppColors.primary,
                        borderRadius: BorderRadius.circular(999),
                        boxShadow: [
                          BoxShadow(
                              color: AppColors.primary.withValues(alpha: 0.32),
                              blurRadius: 20,
                              offset: const Offset(0, 10)),
                        ],
                      ),
                      alignment: Alignment.center,
                      child: Text('${t.addCard} 💳',
                          style: baloo(size: 16, weight: FontWeight.w800, color: Colors.white)),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// One method row: emoji, label + expiry, selected check, optional delete.
/// Cards are also swipe-to-delete.
class _MethodRow extends StatelessWidget {
  final PaymentMethod method;
  final bool selected;
  final AppText t;
  final VoidCallback onTap;
  final VoidCallback? onRemove;
  const _MethodRow({
    required this.method,
    required this.selected,
    required this.t,
    required this.onTap,
    this.onRemove,
  });

  @override
  Widget build(BuildContext context) {
    final name = method.isCash ? t.cashOnDelivery : method.label;
    final row = InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
        child: Row(
          children: [
            Container(
              width: 46,
              height: 46,
              decoration: const BoxDecoration(color: AppColors.peach, shape: BoxShape.circle),
              alignment: Alignment.center,
              child: Text(method.emoji, style: const TextStyle(fontSize: 22)),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(name, style: baloo(size: 15, weight: FontWeight.w700)),
                  if (method.expiry.isNotEmpty) ...[
                    const SizedBox(height: 2),
                    Text('${t.expires} ${method.expiry}',
                        style: nunito(size: 12, weight: FontWeight.w600, color: AppColors.textMuted)),
                  ],
                ],
              ),
            ),
            if (selected)
              const Padding(
                padding: EdgeInsets.only(left: 8),
                child: Icon(Icons.check_circle, color: AppColors.primary, size: 22),
              ),
            if (onRemove != null)
              IconButton(
                onPressed: onRemove,
                icon: const Icon(Icons.delete_outline, color: AppColors.textFaint, size: 22),
                tooltip: t.removeCard,
              ),
          ],
        ),
      ),
    );

    if (onRemove == null) return row;
    return Dismissible(
      key: ValueKey(method.id),
      direction: DismissDirection.endToStart,
      onDismissed: (_) => onRemove!(),
      background: Container(
        alignment: Alignment.centerRight,
        padding: const EdgeInsets.only(right: 24),
        color: AppColors.primary.withValues(alpha: 0.12),
        child: const Icon(Icons.delete_outline, color: AppColors.primary),
      ),
      child: row,
    );
  }
}

/// Opens the mock "Add card" bottom sheet. Shared by the payment-methods screen
/// and the checkout payment sheet.
Future<void> showAddCardSheet(BuildContext context) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    builder: (_) => const _AddCardSheet(),
  );
}

class _AddCardSheet extends StatefulWidget {
  const _AddCardSheet();

  @override
  State<_AddCardSheet> createState() => _AddCardSheetState();
}

class _AddCardSheetState extends State<_AddCardSheet> {
  final _number = TextEditingController();
  final _expiry = TextEditingController();
  final _cvv = TextEditingController();
  final _name = TextEditingController();
  String? _error;

  @override
  void dispose() {
    _number.dispose();
    _expiry.dispose();
    _cvv.dispose();
    _name.dispose();
    super.dispose();
  }

  /// Card brand from the first digit (mock heuristic — no Luhn check).
  String _brandOf(String digits) {
    if (digits.startsWith('4')) return 'Visa';
    if (digits.startsWith('5')) return 'Mastercard';
    return 'Card';
  }

  void _submit() {
    final t = context.read<LocaleProvider>().t;
    final digits = _number.text.replaceAll(RegExp(r'\D'), '');
    final exp = _expiry.text;

    if (digits.length != 16) {
      setState(() => _error = t.invalidCardNumber);
      return;
    }
    if (!_validExpiry(exp)) {
      setState(() => _error = t.invalidExpiry);
      return;
    }
    if (_cvv.text.length != 3) {
      setState(() => _error = t.invalidCvv);
      return;
    }
    if (_name.text.trim().isEmpty) {
      setState(() => _error = t.enterCardholderName);
      return;
    }

    // Persist only brand + last4 + expiry. The full number and CVV are dropped.
    context.read<PaymentProvider>().addCard(
          brand: _brandOf(digits),
          last4: digits.substring(12),
          expiry: exp,
        );
    Navigator.of(context).pop();
  }

  bool _validExpiry(String value) {
    final m = RegExp(r'^(\d{2})/(\d{2})$').firstMatch(value);
    if (m == null) return false;
    final month = int.parse(m.group(1)!);
    if (month < 1 || month > 12) return false;
    // Reject already-expired cards (compare against the current month).
    final year = 2000 + int.parse(m.group(2)!);
    final now = DateTime.now();
    return year > now.year || (year == now.year && month >= now.month);
  }

  @override
  Widget build(BuildContext context) {
    final t = context.watch<LocaleProvider>().t;
    return Padding(
      // Lift the sheet above the keyboard.
      padding: EdgeInsets.only(bottom: MediaQuery.of(context).viewInsets.bottom),
      child: Container(
        decoration: const BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
        ),
        child: SafeArea(
          top: false,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 12, 20, 20),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Center(
                  child: Container(
                    width: 42,
                    height: 4,
                    decoration: BoxDecoration(
                      color: AppColors.divider,
                      borderRadius: BorderRadius.circular(999),
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                Text(t.addCard, style: baloo(size: 20, weight: FontWeight.w800)),
                const SizedBox(height: 16),
                _field(
                  controller: _number,
                  hint: t.cardNumber,
                  keyboardType: TextInputType.number,
                  formatters: [_CardNumberInputFormatter()],
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: _field(
                        controller: _expiry,
                        hint: t.expiryDate,
                        keyboardType: TextInputType.number,
                        formatters: [_ExpiryInputFormatter()],
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: _field(
                        controller: _cvv,
                        hint: t.cvv,
                        keyboardType: TextInputType.number,
                        formatters: [
                          FilteringTextInputFormatter.digitsOnly,
                          LengthLimitingTextInputFormatter(3),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                _field(
                  controller: _name,
                  hint: t.cardholderName,
                  keyboardType: TextInputType.name,
                  textCapitalization: TextCapitalization.words,
                ),
                if (_error != null) ...[
                  const SizedBox(height: 12),
                  Text(_error!, style: nunito(size: 13, weight: FontWeight.w700, color: AppColors.primary)),
                ],
                const SizedBox(height: 20),
                PressableScale(
                  onTap: _submit,
                  child: Container(
                    width: double.infinity,
                    padding: const EdgeInsets.symmetric(vertical: 16),
                    decoration: BoxDecoration(
                      color: AppColors.primary,
                      borderRadius: BorderRadius.circular(999),
                      boxShadow: [
                        BoxShadow(
                            color: AppColors.primary.withValues(alpha: 0.32),
                            blurRadius: 20,
                            offset: const Offset(0, 10)),
                      ],
                    ),
                    alignment: Alignment.center,
                    child: Text(t.save, style: baloo(size: 16, weight: FontWeight.w800, color: Colors.white)),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _field({
    required TextEditingController controller,
    required String hint,
    TextInputType? keyboardType,
    List<TextInputFormatter>? formatters,
    TextCapitalization textCapitalization = TextCapitalization.none,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      decoration: BoxDecoration(
        color: AppColors.screenBg,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.divider, width: 1.5),
      ),
      child: TextField(
        controller: controller,
        keyboardType: keyboardType,
        inputFormatters: formatters,
        textCapitalization: textCapitalization,
        cursorColor: AppColors.primary,
        style: nunito(size: 15, weight: FontWeight.w700, color: AppColors.textDark),
        decoration: InputDecoration(
          isCollapsed: true,
          border: InputBorder.none,
          hintText: hint,
          hintStyle: nunito(size: 15, weight: FontWeight.w600, color: AppColors.textFaint),
        ),
      ),
    );
  }
}

/// Digit count in [text] up to [end] (the raw cursor position), clamped to [max].
int _digitsBeforeCursor(String text, int end, int max) {
  final cursor = end.clamp(0, text.length).toInt();
  return text.substring(0, cursor).replaceAll(RegExp(r'\D'), '').length.clamp(0, max).toInt();
}

/// Formats digits as `0000 0000 0000 0000` (max 16 digits), keeping the caret
/// anchored to the digit the user was editing.
class _CardNumberInputFormatter extends TextInputFormatter {
  @override
  TextEditingValue formatEditUpdate(TextEditingValue oldValue, TextEditingValue newValue) {
    var digits = newValue.text.replaceAll(RegExp(r'\D'), '');
    if (digits.length > 16) digits = digits.substring(0, 16);
    final buffer = StringBuffer();
    for (int i = 0; i < digits.length; i++) {
      if (i > 0 && i % 4 == 0) buffer.write(' ');
      buffer.write(digits[i]);
    }
    final text = buffer.toString();
    final n = _digitsBeforeCursor(newValue.text, newValue.selection.end, 16);
    // One separator space per completed group of 4 that precedes the caret.
    final offset = n + ((n - 1) ~/ 4).clamp(0, 3);
    return TextEditingValue(
      text: text,
      selection: TextSelection.collapsed(offset: offset.clamp(0, text.length)),
    );
  }
}

/// Formats digits as `MM/YY` (max 4 digits), keeping the caret in place.
class _ExpiryInputFormatter extends TextInputFormatter {
  @override
  TextEditingValue formatEditUpdate(TextEditingValue oldValue, TextEditingValue newValue) {
    var digits = newValue.text.replaceAll(RegExp(r'\D'), '');
    if (digits.length > 4) digits = digits.substring(0, 4);
    final text = digits.length >= 3 ? '${digits.substring(0, 2)}/${digits.substring(2)}' : digits;
    final n = _digitsBeforeCursor(newValue.text, newValue.selection.end, 4);
    final offset = n + (n >= 3 ? 1 : 0); // account for the inserted '/'
    return TextEditingValue(
      text: text,
      selection: TextSelection.collapsed(offset: offset.clamp(0, text.length)),
    );
  }
}
