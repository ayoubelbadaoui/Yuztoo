import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:share_plus/share_plus.dart';

import '../../../core/shared/constants/merchant_colors.dart';
import '../../../core/shared/widgets/back_button.dart';
import '../../auth/core/application/providers.dart' show authStateProvider;
import '../../auth/core/application/state/auth_state.dart';
import '../../auth/signup/application/delete_account_exception.dart';
import '../../auth/signup/application/providers.dart'
    show deleteCurrentUserProvider;
import '../application/analytics_consent_controller.dart';
import '../application/providers.dart'
    show
        portableExportFileWriterProvider,
        portableUserDataExportProvider,
        privacyRepositoryProvider;

/// "Confidentialité des données" screen.
class DataPrivacyScreen extends ConsumerStatefulWidget {
  const DataPrivacyScreen({super.key, this.onBack, this.onAccountDeleted});

  final VoidCallback? onBack;
  final VoidCallback? onAccountDeleted;

  @override
  ConsumerState<DataPrivacyScreen> createState() => _DataPrivacyScreenState();
}

class _DataPrivacyScreenState extends ConsumerState<DataPrivacyScreen> {
  bool _requestingExport = false;
  bool _downloadingPortable = false;
  bool _isDeletingAccount = false;

  /// Signed-in user id, or null.
  String? get _uid {
    final auth = ref.read(authStateProvider);
    return auth is Authenticated ? auth.user.id : null;
  }

  Future<void> _toggleConsent(bool value) async {
    final uid = _uid;
    if (uid == null) return;
    await ref
        .read(analyticsConsentControllerProvider(uid).notifier)
        .setConsent(value);
  }

  Future<void> _downloadPortableData() async {
    final authState = ref.read(authStateProvider);
    if (authState is! Authenticated) return;
    setState(() => _downloadingPortable = true);
    try {
      final exporter = ref.read(portableUserDataExportProvider);
      final payload = await exporter.buildExport(
        uid: authState.user.id,
        authEmail: authState.user.email,
      );
      const encoder = JsonEncoder.withIndent('  ');
      final json = encoder.convert(payload);

      if (kIsWeb) {
        await SharePlus.instance.share(
          ShareParams(
            text: json,
            subject: 'Export de données Yuztoo (RGPD)',
          ),
        );
      } else {
        final safeName = 'yuztoo_donnees_${authState.user.id}.json';
        final path = await ref
            .read(portableExportFileWriterProvider)
            .writeJson(fileName: safeName, json: json);
        await SharePlus.instance.share(
          ShareParams(
            files: [
              XFile(
                path,
                mimeType: 'application/json',
                name: safeName,
              ),
            ],
            subject: 'Export de données Yuztoo (RGPD)',
            text:
                'Copie structurée de vos données personnelles (portabilité, art. 20 RGPD).',
          ),
        );
      }
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Export prêt — enregistrez ou partagez le fichier.',
            style: GoogleFonts.outfit(color: Colors.white),
          ),
          backgroundColor: MerchantColors.bgHeader,
          behavior: SnackBarBehavior.floating,
        ),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Impossible de générer l’export. ${kDebugMode ? e.toString() : 'Réessayez.'}',
            style: GoogleFonts.outfit(color: Colors.white),
          ),
          backgroundColor: Colors.red[700],
          behavior: SnackBarBehavior.floating,
        ),
      );
    } finally {
      if (mounted) setState(() => _downloadingPortable = false);
    }
  }

  Future<void> _requestExport() async {
    final authState = ref.read(authStateProvider);
    if (authState is! Authenticated) return;
    setState(() => _requestingExport = true);
    try {
      await ref.read(privacyRepositoryProvider).requestDataExport(
            uid: authState.user.id,
            email: authState.user.email,
          );
      if (!mounted) return;
      await showDialog<void>(
        context: context,
        builder: (_) => AlertDialog(
          backgroundColor: MerchantColors.navyCard,
          shape:
              RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.check_circle_outline,
                  color: MerchantColors.gold, size: 48),
              const SizedBox(height: 16),
              Text(
                'Votre demande a été enregistrée.',
                textAlign: TextAlign.center,
                style: GoogleFonts.outfit(
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                    color: Colors.white),
              ),
              const SizedBox(height: 8),
              Text(
                'Vous recevrez un email sous 48h.',
                textAlign: TextAlign.center,
                style: GoogleFonts.outfit(
                    fontSize: 13, color: MerchantColors.textGrey),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: Text('D\'accord',
                  style: GoogleFonts.outfit(color: MerchantColors.gold)),
            ),
          ],
        ),
      );
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Erreur lors de la demande',
              style: GoogleFonts.outfit(color: Colors.white)),
          backgroundColor: Colors.red[700],
          behavior: SnackBarBehavior.floating,
        ),
      );
    } finally {
      if (mounted) setState(() => _requestingExport = false);
    }
  }

  Future<void> _confirmDeleteAccount() async {
    FocusScope.of(context).unfocus();
    final confirmed = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => _DeleteConfirmSheet(
        onConfirm: () => Navigator.of(ctx).pop(true),
        onCancel: () => Navigator.of(ctx).pop(false),
      ),
    );
    if (confirmed != true || !mounted) return;
    setState(() => _isDeletingAccount = true);
    try {
      await ref.read(deleteCurrentUserProvider).call();
      if (!mounted) return;
      widget.onAccountDeleted?.call();
    } on DeleteAccountException catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            e.message,
            style: GoogleFonts.outfit(color: Colors.white),
          ),
          backgroundColor: Colors.red[700],
          behavior: SnackBarBehavior.floating,
          shape:
              RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        ),
      );
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Suppression impossible. Réessayez ou contactez le support.',
            style: GoogleFonts.outfit(color: Colors.white),
          ),
          backgroundColor: Colors.red[700],
          behavior: SnackBarBehavior.floating,
          shape:
              RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        ),
      );
    } finally {
      if (mounted) setState(() => _isDeletingAccount = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final uid = ref.watch(authStateProvider) is Authenticated ? _uid : null;
    if (uid != null) {
      ref.listen(analyticsConsentControllerProvider(uid), (prev, next) {
        final failedNow = next is ConsentReady && next.lastSaveFailed;
        final failedBefore = prev is ConsentReady && prev.lastSaveFailed;
        if (failedNow && !failedBefore && mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(
                'Impossible d\'enregistrer votre choix. Réessayez.',
                style: GoogleFonts.outfit(color: Colors.white),
              ),
              backgroundColor: Colors.red[700],
              behavior: SnackBarBehavior.floating,
            ),
          );
        }
      });
    }
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: const SystemUiOverlayStyle(
        statusBarColor: MerchantColors.bgHeader,
        statusBarBrightness: Brightness.dark,
        statusBarIconBrightness: Brightness.light,
        systemNavigationBarColor: MerchantColors.bgMain,
        systemNavigationBarIconBrightness: Brightness.light,
      ),
      child: Scaffold(
        backgroundColor: MerchantColors.bgMain,
        body: PopScope(
          canPop: false,
          onPopInvokedWithResult: (didPop, _) {
            if (!didPop) widget.onBack?.call();
          },
          child: Column(
            children: [
              _buildHeader(context),
              Expanded(
                child: SingleChildScrollView(
                  padding: EdgeInsets.fromLTRB(
                    24,
                    24,
                    24,
                    MediaQuery.of(context).padding.bottom + 40,
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _sectionLabel('Consentements'),
                      const SizedBox(height: 10),
                      _buildConsentCard(),
                      const SizedBox(height: 28),
                      _sectionLabel('Vos données'),
                      const SizedBox(height: 10),
                      _buildInfoItems(),
                      const SizedBox(height: 28),
                      _sectionLabel('Export'),
                      const SizedBox(height: 10),
                      _buildExportCard(),
                      const SizedBox(height: 28),
                      // User feedback: "Zone dangereuse" reads as a scary
                      // warning label and scares users away from a totally
                      // normal "delete account" action. Renamed to a plain
                      // descriptive header.
                      _sectionLabel('Suppression du compte'),
                      const SizedBox(height: 10),
                      _buildDeleteCard(),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildHeader(BuildContext context) {
    return Container(
      color: MerchantColors.bgHeader,
      child: SafeArea(
        bottom: false,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
          decoration: BoxDecoration(
            color: MerchantColors.bgHeader,
            border: Border(
              bottom: BorderSide(
                color: MerchantColors.gold
                    .withValues(alpha: MerchantColors.goldBorderAlpha),
                width: 1,
              ),
            ),
          ),
          child: Row(
            children: [
              if (widget.onBack != null)
                YBackButton(onPressed: widget.onBack!)
              else
                const SizedBox(width: 44),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  'Confidentialité des données',
                  overflow: TextOverflow.ellipsis,
                  style: GoogleFonts.outfit(
                    fontSize: 17,
                    fontWeight: FontWeight.w600,
                    color: Colors.white,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _sectionLabel(String title) => Text(
        title.toUpperCase(),
        style: GoogleFonts.outfit(
          fontSize: 11,
          fontWeight: FontWeight.w700,
          color: MerchantColors.textGrey,
          letterSpacing: 0.8,
        ),
      );

  Widget _buildConsentCard() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
      decoration: BoxDecoration(
        color: MerchantColors.navyCard,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
            color: MerchantColors.gold.withValues(alpha: 0.2)),
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Statistiques anonymisées',
                  style: GoogleFonts.outfit(
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                    color: Colors.white,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  'Partager mes stats anonymisées avec Yuztoo pour améliorer le service.',
                  style: GoogleFonts.outfit(
                    fontSize: 12,
                    color: MerchantColors.textGrey,
                    height: 1.4,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 12),
          _buildConsentControl(),
        ],
      ),
    );
  }

  /// Loading spinner, "unknown" + Réessayer after a failed read (never a
  /// fake "off"), or the switch (disabled while a save is in flight).
  Widget _buildConsentControl() {
    final uid = ref.watch(authStateProvider) is Authenticated ? _uid : null;
    final state = uid == null
        ? const ConsentReady(confirmed: false)
        : ref.watch(analyticsConsentControllerProvider(uid));
    return switch (state) {
      ConsentLoading() => const SizedBox(
          width: 24,
          height: 24,
          child: CircularProgressIndicator(
              color: MerchantColors.gold, strokeWidth: 2),
        ),
      ConsentUnavailable() => TextButton(
          onPressed: () => ref
              .read(analyticsConsentControllerProvider(uid!).notifier)
              .retry(),
          child: Text(
            'Réessayer',
            style: GoogleFonts.outfit(
                color: MerchantColors.gold, fontWeight: FontWeight.w600),
          ),
        ),
      ConsentReady(:final value, :final saving) => Switch(
                  value: value,
                  onChanged: saving ? null : _toggleConsent,
                  activeThumbColor: MerchantColors.gold,
                  trackColor: WidgetStateProperty.resolveWith(
                    (states) => states.contains(WidgetState.selected)
                        ? MerchantColors.gold.withValues(alpha: 0.3)
                        : Colors.white.withValues(alpha: 0.1),
                  ),
                ),
    };
  }

  Widget _buildInfoItems() {
    const items = [
      (Icons.lock_outline, 'Données chiffrées',
          'Stockées de manière sécurisée sur les serveurs de Firebase.'),
      (Icons.person_off_outlined, 'Aucune revente',
          'Jamais partagées ou revendues à des tiers.'),
      (Icons.delete_outline, 'Droit à l\'effacement',
          'Supprimer votre compte depuis "Suppression du compte" ci-dessous.'),
    ];
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: MerchantColors.navyCard,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
            color: MerchantColors.gold.withValues(alpha: 0.2)),
      ),
      child: Column(
        children: items
            .map(
              (item) => Padding(
                padding: const EdgeInsets.only(bottom: 14),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Icon(item.$1,
                        color: MerchantColors.gold, size: 18),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            item.$2,
                            style: GoogleFonts.outfit(
                              fontSize: 14,
                              fontWeight: FontWeight.w600,
                              color: Colors.white,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            item.$3,
                            style: GoogleFonts.outfit(
                              fontSize: 12,
                              color: MerchantColors.textGrey,
                              height: 1.4,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            )
            .toList(),
      ),
    );
  }

  Widget _buildExportCard() {
    final busy = _downloadingPortable || _requestingExport;
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: MerchantColors.navyCard,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
            color: MerchantColors.gold.withValues(alpha: 0.2)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 42,
                height: 42,
                decoration: BoxDecoration(
                  color: MerchantColors.gold.withValues(alpha: 0.12),
                  shape: BoxShape.circle,
                ),
                child: const Icon(Icons.download_outlined,
                    color: MerchantColors.gold, size: 20),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Télécharger mes données',
                      style: GoogleFonts.outfit(
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                        color: Colors.white,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      'Droit à la portabilité (art. 20 RGPD) : recevez une copie '
                      'structurée (fichier JSON) de vos données accessibles dans '
                      'l’application. Vous pouvez aussi demander une copie traitée '
                      'par email sous 48 h.',
                      style: GoogleFonts.outfit(
                        fontSize: 12,
                        color: MerchantColors.textGrey,
                        height: 1.45,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              Expanded(
                child: GestureDetector(
                  onTap: busy ? null : _downloadPortableData,
                  child: Container(
                    height: 40,
                    decoration: BoxDecoration(
                      gradient: const LinearGradient(
                        colors: [
                          MerchantColors.gold,
                          Color(0xFFD4AF37),
                        ],
                      ),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Center(
                      child: _downloadingPortable
                          ? const SizedBox(
                              width: 18,
                              height: 18,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                color: MerchantColors.darkOverlay,
                              ),
                            )
                          : Text(
                              'Télécharger (JSON)',
                              style: GoogleFonts.outfit(
                                fontSize: 13,
                                fontWeight: FontWeight.w700,
                                color: MerchantColors.darkOverlay,
                              ),
                            ),
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: GestureDetector(
                  onTap: busy ? null : _requestExport,
                  child: Container(
                    height: 40,
                    padding: const EdgeInsets.symmetric(horizontal: 8),
                    decoration: BoxDecoration(
                      border: Border.all(color: MerchantColors.gold),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Center(
                      child: _requestingExport
                          ? const SizedBox(
                              width: 16,
                              height: 16,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                color: MerchantColors.gold,
                              ),
                            )
                          : Text(
                              'Demander par email',
                              textAlign: TextAlign.center,
                              style: GoogleFonts.outfit(
                                fontSize: 12,
                                fontWeight: FontWeight.w600,
                                color: MerchantColors.gold,
                              ),
                            ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  // Calm entry-point. The actual destructive treatment (red icon, red
  // confirm button, "irréversible" copy) lives in [_DeleteConfirmSheet] —
  // exactly at the moment the user commits to it, never before. Earlier
  // versions painted the whole row red which scared users away from a
  // legitimate, GDPR-mandated action.
  Widget _buildDeleteCard() {
    return GestureDetector(
      onTap: _isDeletingAccount ? null : _confirmDeleteAccount,
      behavior: HitTestBehavior.opaque,
      child: Container(
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          color: MerchantColors.navyCard,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: MerchantColors.gold.withValues(alpha: 0.2),
          ),
        ),
        child: Row(
          children: [
            Container(
              width: 42,
              height: 42,
              decoration: BoxDecoration(
                color: MerchantColors.gold.withValues(alpha: 0.10),
                shape: BoxShape.circle,
              ),
              child: const Icon(
                Icons.no_accounts_outlined,
                color: MerchantColors.textGrey,
                size: 20,
              ),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Supprimer mon compte',
                    style: GoogleFonts.outfit(
                      fontSize: 14,
                      fontWeight: FontWeight.w500,
                      color: Colors.white,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'Effacer mes données et fermer mon compte.',
                    style: GoogleFonts.outfit(
                      fontSize: 11,
                      color: MerchantColors.textGrey,
                      height: 1.4,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            if (_isDeletingAccount)
              const SizedBox(
                width: 20,
                height: 20,
                child: CircularProgressIndicator(
                  strokeWidth: 2,
                  color: MerchantColors.gold,
                ),
              )
            else
              const Icon(
                Icons.chevron_right_rounded,
                color: MerchantColors.textGrey,
                size: 22,
              ),
          ],
        ),
      ),
    );
  }
}

class _DeleteConfirmSheet extends StatelessWidget {
  const _DeleteConfirmSheet({
    required this.onConfirm,
    required this.onCancel,
  });

  final VoidCallback onConfirm;
  final VoidCallback onCancel;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: const BoxDecoration(
        color: MerchantColors.navyCard,
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      padding: EdgeInsets.fromLTRB(
          24, 16, 24, MediaQuery.of(context).padding.bottom + 24),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 40,
            height: 4,
            margin: const EdgeInsets.only(bottom: 24),
            decoration: BoxDecoration(
              color: MerchantColors.textGrey.withValues(alpha: 0.4),
              borderRadius: BorderRadius.circular(2),
            ),
          ),
          Container(
            width: 60,
            height: 60,
            decoration: BoxDecoration(
              color: Colors.red.withValues(alpha: 0.12),
              shape: BoxShape.circle,
            ),
            child:
                Icon(Icons.delete_forever_rounded, color: Colors.red.shade400, size: 28),
          ),
          const SizedBox(height: 16),
          Text(
            'Supprimer le compte ?',
            style: GoogleFonts.outfit(
              fontSize: 20,
              fontWeight: FontWeight.w700,
              color: Colors.white,
            ),
          ),
          const SizedBox(height: 10),
          // Reached from BOTH the client profile (Sécurité &
          // Confidentialité) and the merchant settings, so the copy stays
          // generic — mentioning "vos clients, promotions" here would be
          // wrong for a client-only account.
          Text(
            'Cette action est irréversible. Votre compte et toutes vos données seront définitivement supprimés.',
            textAlign: TextAlign.center,
            style: GoogleFonts.outfit(
              fontSize: 13,
              color: MerchantColors.textGrey,
              height: 1.5,
            ),
          ),
          const SizedBox(height: 28),
          SizedBox(
            width: double.infinity,
            height: 50,
            child: GestureDetector(
              onTap: onConfirm,
              child: Container(
                decoration: BoxDecoration(
                  color: Colors.red.shade700,
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Center(
                  child: Text(
                    'Oui, supprimer définitivement',
                    style: GoogleFonts.outfit(
                      fontSize: 15,
                      fontWeight: FontWeight.w600,
                      color: Colors.white,
                    ),
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(height: 12),
          SizedBox(
            width: double.infinity,
            height: 50,
            child: GestureDetector(
              onTap: onCancel,
              child: Container(
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(
                      color: MerchantColors.gold.withValues(alpha: 0.3)),
                ),
                child: Center(
                  child: Text(
                    'Annuler',
                    style: GoogleFonts.outfit(
                      fontSize: 15,
                      color: MerchantColors.textGrey,
                    ),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
