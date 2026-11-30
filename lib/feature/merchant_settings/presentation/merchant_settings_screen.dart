import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../../core/presentation/app_version_label.dart';
import '../../../core/shared/constants/merchant_colors.dart';
import '../../../core/shared/widgets/logout_confirm_dialog.dart';
import '../../legal/domain/legal_document.dart';
import '../../legal/presentation/legal_document_screen.dart';
import '../../e_fidelite/application/e_fidelite_providers.dart';
import '../../../core/shared/widgets/yuztoo_pull_refresh.dart';
import '../../storefront/application/providers.dart';
import '../application/providers.dart';
import 'widgets/settings_preferences_section.dart';
import 'widgets/settings_services_section.dart';
import 'widgets/settings_storefront_section.dart';
import '../../../core/shared/widgets/yuztoo_tab_header.dart';

part 'merchant_settings_screen.part.dart';

/// "Paramètres Pro" screen – thin orchestrator.
///
/// Delegates UI to:
///  • [SettingsPreferencesSection] – account preferences items
///  • [SettingsServicesSection]    – service toggles (persisted to Firestore)
class MerchantSettingsScreen extends ConsumerStatefulWidget {
  const MerchantSettingsScreen({super.key, this.onNavigate, this.onBack});

  final ValueChanged<String>? onNavigate;
  final VoidCallback? onBack;

  @override
  ConsumerState<MerchantSettingsScreen> createState() =>
      _MerchantSettingsScreenState();
}

class _MerchantSettingsScreenState
    extends ConsumerState<MerchantSettingsScreen> {
  bool? _fidelite;
  bool? _notificationsAuto;
  bool? _galerie;
  bool? _passageCooldown;

  /// Whether we've seeded local state from the Firestore merchant doc.
  bool _initialised = false;

  void _seed(
    bool loyalty,
    bool notifications,
    bool galerie,
    bool passageCooldown,
  ) {
    if (_initialised) return;
    _initialised = true;
    _fidelite = loyalty;
    _notificationsAuto = notifications;
    _galerie = galerie;
    _passageCooldown = passageCooldown;
  }

  Future<void> _toggle({
    bool? notificationsAutoEnabled,
    bool? galerieEnabled,
    bool? loyaltyEnabled,
    bool? passageCooldownEnabled,
  }) async {
    final merchantId = ref.read(currentMerchantIdProvider);
    if (merchantId == null) return;
    final result = await ref.read(updateServiceSettingsProvider).call(
          merchantId: merchantId,
          notificationsAutoEnabled: notificationsAutoEnabled,
          galerieEnabled: galerieEnabled,
          loyaltyEnabled: loyaltyEnabled,
          passageCooldownEnabled: passageCooldownEnabled,
        );
    if (!mounted) return;
    result.fold(
      (f) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(f.message, style: GoogleFonts.outfit()),
            behavior: SnackBarBehavior.floating,
            backgroundColor: Colors.red[700],
          ),
        );
      },
      (_) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              'Paramètre mis à jour',
              style: GoogleFonts.outfit(fontWeight: FontWeight.w500),
            ),
            behavior: SnackBarBehavior.floating,
            backgroundColor: MerchantColors.gold,
            duration: const Duration(seconds: 2),
          ),
        );
      },
    );
  }

  void _setFidelite(bool v) {
    if (!v) {
      setState(() => _fidelite = false);
      _toggle(loyaltyEnabled: false);
      return;
    }

    final merchant = ref.read(currentMerchantForOwnerProvider).valueOrNull;
    if (merchant != null && !merchant.isLoyaltyLive) {
      ref.read(pendingLoyaltyConfigurationProvider.notifier).state = true;
      widget.onNavigate?.call('e-fidelite');
      return;
    }

    setState(() => _fidelite = true);
    _toggle(loyaltyEnabled: true);
  }

  void _setNotificationsAuto(bool v) {
    setState(() => _notificationsAuto = v);
    _toggle(notificationsAutoEnabled: v);
  }

  void _setGalerie(bool v) {
    setState(() => _galerie = v);
    _toggle(galerieEnabled: v);
  }

  void _setPassageCooldown(bool v) {
    setState(() => _passageCooldown = v);
    _toggle(passageCooldownEnabled: v);
  }

  /// Whether we've scheduled the one-time control popup for this screen instance.
  bool _controlPopupScheduled = false;

  static String _controlPopupPrefsKey(String merchantId) =>
      'merchant_settings.control_popup_seen.$merchantId';

  Future<void> _maybeShowControlPopupOnce(String merchantId) async {
    if (merchantId.isEmpty) return;
    final prefs = await SharedPreferences.getInstance();
    final key = _controlPopupPrefsKey(merchantId);
    if (prefs.getBool(key) == true) return;
    if (!mounted) return;
    await _showInfoPopup();
    if (!mounted) return;
    await prefs.setBool(key, true);
  }

  void _scheduleControlPopupOnce(String merchantId) {
    if (_controlPopupScheduled) return;
    _controlPopupScheduled = true;
    unawaited(_maybeShowControlPopupOnce(merchantId));
  }

  Future<void> _showInfoPopup() async {
    await showDialog<void>(
      context: context,
      barrierColor: Colors.black.withValues(alpha: 0.65),
      builder: (ctx) => Dialog(
        backgroundColor: Colors.transparent,
        child: Container(
          padding: const EdgeInsets.all(28),
          decoration: BoxDecoration(
            color: MerchantColors.bgHeader,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(
              color: MerchantColors.gold
                  .withValues(alpha: MerchantColors.goldBorderStronger),
              width: 1.5,
            ),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 52,
                height: 52,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: MerchantColors.gold.withValues(alpha: 0.15),
                  border: Border.all(color: MerchantColors.gold, width: 2),
                ),
                child: const Icon(Icons.settings_rounded,
                    color: MerchantColors.gold, size: 26),
              ),
              const SizedBox(height: 16),
              Text(
                'Gardez le contrôle',
                style: GoogleFonts.outfit(
                  fontSize: 17,
                  fontWeight: FontWeight.w700,
                  color: Colors.white,
                ),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 12),
              Text(
                'Gérez vos données et activez ou désactivez vos fonctionnalités à tout moment depuis cette page.',
                style: GoogleFonts.outfit(
                  fontSize: 13,
                  color: MerchantColors.textLightGrey,
                  height: 1.6,
                ),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 20),
              GestureDetector(
                onTap: () => Navigator.of(ctx).pop(),
                child: Container(
                  width: double.infinity,
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(
                      colors: [MerchantColors.gold, Color(0xFFD4AF37)],
                    ),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Center(
                    child: Text(
                      'Compris !',
                      style: GoogleFonts.outfit(
                        fontSize: 15,
                        fontWeight: FontWeight.w700,
                        color: MerchantColors.darkOverlay,
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) => _buildMerchantSettingsBody(context);
}
