import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/auth_provider.dart';
import '../providers/locale_provider.dart';
import '../theme.dart';
import '../widgets/common.dart';
import '../widgets/pressable.dart';

/// Lets a signed-in customer edit their name, email and password. Email and
/// password changes re-authenticate with the current password.
class EditProfileScreen extends StatefulWidget {
  const EditProfileScreen({super.key});

  @override
  State<EditProfileScreen> createState() => _EditProfileScreenState();
}

class _EditProfileScreenState extends State<EditProfileScreen> {
  final _name = TextEditingController();
  final _newEmail = TextEditingController();
  final _emailPassword = TextEditingController();
  final _currentPassword = TextEditingController();
  final _newPassword = TextEditingController();

  /// Which section is currently saving ('name' | 'email' | 'password'), so only
  /// that button shows a spinner.
  String? _saving;

  @override
  void initState() {
    super.initState();
    // Prefill only the real profile name (not the email-derived fallback), so
    // Save doesn't accidentally persist the local part of the email as a name.
    _name.text = context.read<AuthProvider>().user?.displayName ?? '';
    // Drop any error left over from a previous screen (e.g. a failed sign-in).
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) context.read<AuthProvider>().clearError();
    });
  }

  @override
  void dispose() {
    _name.dispose();
    _newEmail.dispose();
    _emailPassword.dispose();
    _currentPassword.dispose();
    _newPassword.dispose();
    super.dispose();
  }

  void _snack(String message) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(message)));
  }

  Future<void> _saveName() async {
    final t = context.read<LocaleProvider>().t;
    final auth = context.read<AuthProvider>();
    if (_name.text.trim().isEmpty) {
      _snack(t.enterName);
      return;
    }
    setState(() => _saving = 'name');
    final ok = await auth.updateDisplayName(_name.text);
    if (!mounted) return;
    setState(() => _saving = null);
    if (ok) _snack(t.changesSaved);
  }

  Future<void> _saveEmail() async {
    final t = context.read<LocaleProvider>().t;
    final auth = context.read<AuthProvider>();
    if (_newEmail.text.trim().isEmpty || _emailPassword.text.isEmpty) {
      _snack(t.fillAllFields);
      return;
    }
    setState(() => _saving = 'email');
    final ok = await auth.updateEmail(_newEmail.text, _emailPassword.text);
    if (!mounted) return;
    setState(() => _saving = null);
    if (ok) {
      _emailPassword.clear();
      _snack(t.confirmationSent);
    }
  }

  Future<void> _savePassword() async {
    final t = context.read<LocaleProvider>().t;
    final auth = context.read<AuthProvider>();
    if (_currentPassword.text.isEmpty) {
      _snack(t.fillAllFields);
      return;
    }
    if (_newPassword.text.length < 6) {
      _snack(t.passwordTooShort);
      return;
    }
    setState(() => _saving = 'password');
    final ok = await auth.updatePassword(_currentPassword.text, _newPassword.text);
    if (!mounted) return;
    setState(() => _saving = null);
    if (ok) {
      _currentPassword.clear();
      _newPassword.clear();
      _snack(t.passwordChanged);
    }
  }

  @override
  Widget build(BuildContext context) {
    final t = context.watch<LocaleProvider>().t;
    final auth = context.watch<AuthProvider>();

    // Guard: only signed-in customers reach this screen.
    if (!auth.isSignedIn) {
      return Scaffold(
        backgroundColor: AppColors.screenBg,
        body: SafeArea(
          child: Column(
            children: [
              const SizedBox(height: 12),
              HeaderBar(title: t.editProfile, onBack: () => Navigator.of(context).pop()),
            ],
          ),
        ),
      );
    }

    return Scaffold(
      backgroundColor: AppColors.screenBg,
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.only(bottom: 30),
          children: [
            const SizedBox(height: 12),
            HeaderBar(title: t.editProfile, onBack: () => Navigator.of(context).pop()),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 22),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // ---- Name ----
                  _sectionLabel(t.sectionName),
                  _field(controller: _name, hint: t.name),
                  const SizedBox(height: 12),
                  _saveButton(t.save, busy: auth.busy, spinning: _saving == 'name', onTap: _saveName),
                  const SizedBox(height: 24),

                  // ---- Email ----
                  _sectionLabel(t.sectionEmail),
                  _field(controller: _newEmail, hint: t.newEmail, keyboardType: TextInputType.emailAddress),
                  const SizedBox(height: 12),
                  _field(controller: _emailPassword, hint: t.currentPassword, obscure: true),
                  const SizedBox(height: 12),
                  _saveButton(t.save, busy: auth.busy, spinning: _saving == 'email', onTap: _saveEmail),
                  const SizedBox(height: 24),

                  // ---- Password ----
                  _sectionLabel(t.sectionPassword),
                  _field(controller: _currentPassword, hint: t.currentPassword, obscure: true),
                  const SizedBox(height: 12),
                  _field(controller: _newPassword, hint: t.newPassword, obscure: true),
                  const SizedBox(height: 12),
                  _saveButton(t.save, busy: auth.busy, spinning: _saving == 'password', onTap: _savePassword),

                  if (auth.error != null) ...[
                    const SizedBox(height: 16),
                    Text(auth.error!,
                        style: nunito(size: 13, weight: FontWeight.w700, color: AppColors.primary)),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _sectionLabel(String text) => Padding(
        padding: const EdgeInsets.fromLTRB(4, 0, 4, 10),
        child: Text(text.toUpperCase(),
            style: nunito(size: 11, weight: FontWeight.w800, color: AppColors.textMuted, letterSpacing: 0.8)),
      );

  /// [busy] disables all save buttons during any operation; [spinning] shows the
  /// spinner only on the section that's actually saving.
  Widget _saveButton(String label, {required bool busy, required bool spinning, required VoidCallback onTap}) {
    return PressableScale(
      onTap: busy ? null : onTap,
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.symmetric(vertical: 14),
        decoration: BoxDecoration(
          color: busy ? AppColors.primary.withValues(alpha: 0.6) : AppColors.primary,
          borderRadius: BorderRadius.circular(999),
          boxShadow: [
            BoxShadow(color: AppColors.primary.withValues(alpha: 0.28), blurRadius: 18, offset: const Offset(0, 10)),
          ],
        ),
        alignment: Alignment.center,
        child: spinning
            ? const SizedBox(
                width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
            : Text(label, style: baloo(size: 15, weight: FontWeight.w800, color: Colors.white)),
      ),
    );
  }

  Widget _field({
    required TextEditingController controller,
    required String hint,
    bool obscure = false,
    TextInputType? keyboardType,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: softShadow(blur: 18, y: 8, opacity: 0.06),
      ),
      child: TextField(
        controller: controller,
        obscureText: obscure,
        keyboardType: keyboardType,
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
