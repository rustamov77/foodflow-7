import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/auth_provider.dart';
import '../providers/locale_provider.dart';
import '../theme.dart';
import '../widgets/common.dart';
import '../widgets/pressable.dart';

/// Customer email sign-in / sign-up. Signing up while anonymous upgrades the
/// existing (anonymous) account, preserving order history.
class AuthScreen extends StatefulWidget {
  const AuthScreen({super.key});

  @override
  State<AuthScreen> createState() => _AuthScreenState();
}

class _AuthScreenState extends State<AuthScreen> {
  final _email = TextEditingController();
  final _password = TextEditingController();
  bool _signUp = false;

  @override
  void dispose() {
    _email.dispose();
    _password.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final auth = context.read<AuthProvider>();
    // Rely on the returned success flag, not auth.isSignedIn — the latter lags
    // behind until the authStateChanges stream ticks.
    final ok = _signUp
        ? await auth.signUp(_email.text, _password.text)
        : await auth.signIn(_email.text, _password.text);
    if (ok && mounted) Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final t = context.watch<LocaleProvider>().t;
    final auth = context.watch<AuthProvider>();

    return Scaffold(
      backgroundColor: AppColors.screenBg,
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(24, 16, 24, 24),
          children: [
            CircleIconButton(
              glyph: '←',
              color: AppColors.textDark,
              onTap: () => Navigator.of(context).pop(),
            ),
            const SizedBox(height: 22),
            const Text('🧈', style: TextStyle(fontSize: 46)),
            const SizedBox(height: 10),
            Text(_signUp ? t.createYourAccount : t.welcomeBack,
                style: baloo(size: 26, weight: FontWeight.w800)),
            const SizedBox(height: 24),
            _field(controller: _email, hint: t.email, keyboardType: TextInputType.emailAddress),
            const SizedBox(height: 12),
            _field(controller: _password, hint: t.password, obscure: true),
            if (auth.error != null) ...[
              const SizedBox(height: 12),
              Text(auth.authAvailable ? auth.error! : t.authUnavailable,
                  style: nunito(size: 13, weight: FontWeight.w700, color: AppColors.primary)),
            ],
            const SizedBox(height: 22),
            PressableScale(
              onTap: _submit,
              child: Container(
                padding: const EdgeInsets.symmetric(vertical: 16),
                decoration: BoxDecoration(
                  color: AppColors.primary,
                  borderRadius: BorderRadius.circular(999),
                  boxShadow: [
                    BoxShadow(color: AppColors.primary.withValues(alpha: 0.34), blurRadius: 22, offset: const Offset(0, 12)),
                  ],
                ),
                alignment: Alignment.center,
                child: auth.busy
                    ? const SizedBox(
                        width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                    : Text(_signUp ? t.signUp : t.signIn,
                        style: baloo(size: 17, weight: FontWeight.w800, color: Colors.white)),
              ),
            ),
            const SizedBox(height: 16),
            Center(
              child: TextButton(
                onPressed: () => setState(() => _signUp = !_signUp),
                child: Text(
                  _signUp ? t.haveAccountSignIn : t.noAccountSignUp,
                  style: nunito(size: 14, weight: FontWeight.w800, color: AppColors.primary),
                ),
              ),
            ),
          ],
        ),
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
