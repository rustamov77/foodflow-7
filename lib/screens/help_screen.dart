import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:url_launcher/url_launcher.dart';
import '../providers/locale_provider.dart';
import '../theme.dart';
import '../widgets/common.dart';

const String _supportEmail = 'asilbek120808@gmail.com';
const String _supportPhoneDial = '+998771777712';
const String _supportPhoneLabel = '+998 77 177 77 12';

class HelpScreen extends StatelessWidget {
  const HelpScreen({super.key});

  Future<void> _launch(BuildContext context, Uri uri, String fallback) async {
    final messenger = ScaffoldMessenger.of(context);
    try {
      final ok = await launchUrl(uri);
      if (!ok) messenger.showSnackBar(SnackBar(content: Text(fallback)));
    } catch (_) {
      messenger.showSnackBar(SnackBar(content: Text(fallback)));
    }
  }

  @override
  Widget build(BuildContext context) {
    final t = context.watch<LocaleProvider>().t;

    return Scaffold(
      backgroundColor: AppColors.screenBg,
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.only(bottom: 30),
          children: [
            const SizedBox(height: 12),
            HeaderBar(title: t.helpSupport, onBack: () => Navigator.of(context).pop()),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 22),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Center(child: Text('🎧', style: TextStyle(fontSize: 56))),
                  const SizedBox(height: 20),

                  _sectionLabel(t.contactUs),
                  SoftCard(
                    padding: EdgeInsets.zero,
                    child: Column(
                      children: [
                        _ContactRow(
                          icon: Icons.mail_outline,
                          label: t.emailUs,
                          value: _supportEmail,
                          onTap: () => _launch(
                            context,
                            Uri(scheme: 'mailto', path: _supportEmail),
                            '${t.couldNotOpen}: $_supportEmail',
                          ),
                        ),
                        const Divider(height: 1, thickness: 1, indent: 18, endIndent: 18, color: AppColors.divider),
                        _ContactRow(
                          icon: Icons.phone_outlined,
                          label: t.callUs,
                          value: _supportPhoneLabel,
                          onTap: () => _launch(
                            context,
                            Uri(scheme: 'tel', path: _supportPhoneDial),
                            '${t.couldNotOpen}: $_supportPhoneLabel',
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 20),

                  _sectionLabel(t.faqTitle),
                  SoftCard(
                    padding: const EdgeInsets.symmetric(vertical: 4),
                    child: Column(
                      children: [
                        _FaqItem(question: t.faqQ1, answer: t.faqA1),
                        _FaqItem(question: t.faqQ2, answer: t.faqA2),
                        _FaqItem(question: t.faqQ3, answer: t.faqA3),
                      ],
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

  Widget _sectionLabel(String text) => Padding(
        padding: const EdgeInsets.fromLTRB(4, 0, 4, 10),
        child: Text(text.toUpperCase(),
            style: nunito(size: 11, weight: FontWeight.w800, color: AppColors.textMuted, letterSpacing: 0.8)),
      );
}

class _ContactRow extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;
  final VoidCallback onTap;
  const _ContactRow({required this.icon, required this.label, required this.value, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 16),
        child: Row(
          children: [
            Container(
              width: 42,
              height: 42,
              decoration: const BoxDecoration(color: AppColors.peach, shape: BoxShape.circle),
              alignment: Alignment.center,
              child: Icon(icon, color: AppColors.primary, size: 20),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(label, style: baloo(size: 15, weight: FontWeight.w700)),
                  const SizedBox(height: 2),
                  Text(value, style: nunito(size: 13, weight: FontWeight.w600, color: AppColors.textMuted)),
                ],
              ),
            ),
            const Text('›', style: TextStyle(fontSize: 20, color: AppColors.textFaint)),
          ],
        ),
      ),
    );
  }
}

class _FaqItem extends StatelessWidget {
  final String question;
  final String answer;
  const _FaqItem({required this.question, required this.answer});

  @override
  Widget build(BuildContext context) {
    return Theme(
      data: Theme.of(context).copyWith(dividerColor: Colors.transparent),
      child: ExpansionTile(
        tilePadding: const EdgeInsets.symmetric(horizontal: 18),
        childrenPadding: const EdgeInsets.fromLTRB(18, 0, 18, 14),
        iconColor: AppColors.primary,
        collapsedIconColor: AppColors.textMuted,
        title: Text(question, style: baloo(size: 15, weight: FontWeight.w700)),
        children: [
          Align(
            alignment: Alignment.centerLeft,
            child: Text(answer,
                style: nunito(size: 13, weight: FontWeight.w600, color: AppColors.textBody, height: 1.5)),
          ),
        ],
      ),
    );
  }
}
