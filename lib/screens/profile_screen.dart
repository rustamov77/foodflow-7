import 'package:flutter/material.dart';
import 'package:latlong2/latlong.dart';
import 'package:provider/provider.dart';
import '../l10n/app_text.dart';
import '../providers/auth_provider.dart';
import '../providers/locale_provider.dart';
import '../providers/location_provider.dart';
import '../providers/navigation_provider.dart';
import '../theme.dart';
import '../widgets/common.dart';
import '../widgets/pressable.dart';
import 'auth_screen.dart';
import 'edit_profile_screen.dart';
import 'help_screen.dart';
import 'map_screen.dart';
import 'payment_methods_screen.dart';

class ProfileScreen extends StatelessWidget {
  const ProfileScreen({super.key});

  Future<void> _pickAddress(BuildContext context, LocationProvider loc) async {
    final initial = loc.hasLocation ? LatLng(loc.lat!, loc.lng!) : null;
    final result = await Navigator.of(context).push<MapPickResult>(
      MaterialPageRoute(builder: (_) => MapScreen(initial: initial)),
    );
    if (result != null) {
      loc.setManual(
        lat: result.location.latitude,
        lng: result.location.longitude,
        address: result.address,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final loc = context.watch<LocationProvider>();
    final locale = context.watch<LocaleProvider>();
    final auth = context.watch<AuthProvider>();
    final t = locale.t;

    return ListView(
      padding: const EdgeInsets.fromLTRB(22, 12, 22, 104),
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(0, 8, 0, 18),
          child: Text('${t.profile} 👤', style: baloo(size: 24, weight: FontWeight.w800)),
        ),

        _accountCard(context, auth, t),
        const SizedBox(height: 20),

        _sectionLabel(t.deliveryAddress),
        _addressCard(context, loc, t),
        const SizedBox(height: 20),

        _sectionLabel(t.preferences),
        SoftCard(
          padding: EdgeInsets.zero,
          child: _Tile(
            icon: '🌐',
            label: t.language,
            value: locale.lang == AppLang.ru ? 'Русский' : 'English',
            onTap: () => _showLanguageSheet(context, locale, t),
          ),
        ),
        const SizedBox(height: 20),

        _sectionLabel(t.more),
        SoftCard(
          padding: EdgeInsets.zero,
          child: Column(
            children: [
              _Tile(
                icon: '🧾',
                label: t.myOrders,
                onTap: () => context.read<NavigationProvider>().openHistory(),
              ),
              const _Divider(),
              _Tile(
                icon: '💳',
                label: t.paymentMethods,
                onTap: () => Navigator.of(context).push(
                  MaterialPageRoute(builder: (_) => const PaymentMethodsScreen()),
                ),
              ),
              const _Divider(),
              _Tile(
                icon: '❓',
                label: t.helpSupport,
                onTap: () => Navigator.of(context).push(
                  MaterialPageRoute(builder: (_) => const HelpScreen()),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _sectionLabel(String text) => Padding(
        padding: const EdgeInsets.fromLTRB(4, 0, 4, 10),
        child: Text(text.toUpperCase(),
            style: nunito(size: 11, weight: FontWeight.w800, color: AppColors.textMuted, letterSpacing: 0.8)),
      );

  // ---- Account hero (identity + auth) ----
  Widget _accountCard(BuildContext context, AuthProvider auth, AppText t) {
    final signedIn = auth.isSignedIn;
    // Signed in: show the display name (bold) with the email as the subtitle.
    final name = signedIn ? auth.displayName : t.guest;
    final subtitle = signedIn ? (auth.user?.email ?? t.signedIn) : t.syncOrdersHint;

    return SoftCard(
      padding: const EdgeInsets.all(20),
      child: Column(
        children: [
          Row(
            children: [
              Container(
                width: 60,
                height: 60,
                decoration: const BoxDecoration(color: AppColors.peach, shape: BoxShape.circle),
                alignment: Alignment.center,
                child: const Text('👤', style: TextStyle(fontSize: 30)),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Flexible(
                          child: Text(name,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: baloo(size: 18, weight: FontWeight.w800)),
                        ),
                        if (signedIn)
                          PressableScale(
                            onTap: () => Navigator.of(context)
                                .push(MaterialPageRoute(builder: (_) => const EditProfileScreen())),
                            child: const Padding(
                              // Generous padding so the tap target clears ~40px.
                              padding: EdgeInsets.fromLTRB(8, 8, 4, 8),
                              child: Text('✏️', style: TextStyle(fontSize: 17)),
                            ),
                          ),
                      ],
                    ),
                    const SizedBox(height: 2),
                    Text(subtitle,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: nunito(size: 13, weight: FontWeight.w600, color: AppColors.textMuted)),
                  ],
                ),
              ),
              if (signedIn)
                PressableScale(
                  onTap: auth.signOut,
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 9),
                    decoration: BoxDecoration(color: AppColors.peach, borderRadius: BorderRadius.circular(999)),
                    child: Text(t.signOut, style: nunito(size: 13, weight: FontWeight.w800, color: AppColors.primary)),
                  ),
                ),
            ],
          ),
          if (!signedIn) ...[
            const SizedBox(height: 16),
            PressableScale(
              onTap: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => const AuthScreen())),
              child: Container(
                width: double.infinity,
                padding: const EdgeInsets.symmetric(vertical: 14),
                decoration: BoxDecoration(
                  color: AppColors.primary,
                  borderRadius: BorderRadius.circular(999),
                  boxShadow: [
                    BoxShadow(color: AppColors.primary.withValues(alpha: 0.32), blurRadius: 20, offset: const Offset(0, 10)),
                  ],
                ),
                alignment: Alignment.center,
                child: Text(t.signInOrUp, style: baloo(size: 16, weight: FontWeight.w800, color: Colors.white)),
              ),
            ),
          ],
        ],
      ),
    );
  }

  // ---- Delivery address ----
  Widget _addressCard(BuildContext context, LocationProvider loc, AppText t) {
    final hasAddress = loc.address != null;
    final addressText = loc.loading ? t.detectingAddress : (loc.address ?? t.chooseAddress);
    return GestureDetector(
      onTap: () => _pickAddress(context, loc),
      child: SoftCard(
        padding: const EdgeInsets.all(16),
        child: Row(
          children: [
            Container(
              width: 46,
              height: 46,
              decoration: const BoxDecoration(color: AppColors.peach, shape: BoxShape.circle),
              alignment: Alignment.center,
              child: const Text('📍', style: TextStyle(fontSize: 20)),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Text(addressText,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: baloo(
                      size: 15,
                      weight: FontWeight.w700,
                      color: hasAddress ? AppColors.textDark : AppColors.textMuted)),
            ),
            const SizedBox(width: 10),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
              decoration: BoxDecoration(color: AppColors.peach, borderRadius: BorderRadius.circular(999)),
              child: Text(hasAddress ? t.change : t.select,
                  style: nunito(size: 13, weight: FontWeight.w800, color: AppColors.primary)),
            ),
          ],
        ),
      ),
    );
  }

  // ---- Language (bottom sheet) ----
  void _showLanguageSheet(BuildContext context, LocaleProvider locale, AppText t) {
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (_) => _LanguageSheet(
        title: t.language,
        current: locale.lang,
        onSelect: (lang) {
          locale.setLang(lang);
          Navigator.of(context).pop();
        },
      ),
    );
  }
}

class _LanguageSheet extends StatelessWidget {
  final String title;
  final AppLang current;
  final ValueChanged<AppLang> onSelect;
  const _LanguageSheet({required this.title, required this.current, required this.onSelect});

  @override
  Widget build(BuildContext context) {
    return Container(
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
              Text(title, style: baloo(size: 20, weight: FontWeight.w800)),
              const SizedBox(height: 14),
              _option('🇬🇧', 'English', AppLang.en),
              const SizedBox(height: 10),
              _option('🇷🇺', 'Русский', AppLang.ru),
            ],
          ),
        ),
      ),
    );
  }

  Widget _option(String flag, String label, AppLang lang) {
    final selected = current == lang;
    return PressableScale(
      onTap: () => onSelect(lang),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 15),
        decoration: BoxDecoration(
          color: selected ? AppColors.peach : AppColors.screenBg,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: selected ? AppColors.primary : AppColors.divider,
            width: 1.5,
          ),
        ),
        child: Row(
          children: [
            Text(flag, style: const TextStyle(fontSize: 22)),
            const SizedBox(width: 14),
            Expanded(
              child: Text(label,
                  style: nunito(
                      size: 15,
                      weight: FontWeight.w800,
                      color: selected ? AppColors.primary : AppColors.textDark)),
            ),
            if (selected) const Icon(Icons.check_circle, color: AppColors.primary, size: 22),
          ],
        ),
      ),
    );
  }
}

class _Tile extends StatelessWidget {
  final String icon;
  final String label;
  final String? value;
  final VoidCallback? onTap;
  const _Tile({required this.icon, required this.label, this.value, this.onTap});

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 16),
        child: Row(
          children: [
            Text(icon, style: const TextStyle(fontSize: 20)),
            const SizedBox(width: 14),
            Expanded(
              child: Text(label, style: nunito(size: 15, weight: FontWeight.w700, color: AppColors.textDark)),
            ),
            if (value != null) ...[
              Text(value!, style: nunito(size: 14, weight: FontWeight.w700, color: AppColors.textMuted)),
              const SizedBox(width: 8),
            ],
            const Text('›', style: TextStyle(fontSize: 20, color: AppColors.textFaint)),
          ],
        ),
      ),
    );
  }
}

class _Divider extends StatelessWidget {
  const _Divider();

  @override
  Widget build(BuildContext context) {
    return const Divider(height: 1, thickness: 1, indent: 18, endIndent: 18, color: AppColors.divider);
  }
}
