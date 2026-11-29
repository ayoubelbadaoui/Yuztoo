// Storefront bottom sheets with explicit inputs (W08 step 5).

import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../../storefront/presentation/widgets/storefront_colors.dart';


import '../../../merchant/domain/entities/merchant.dart';

class StoreWelcomeGiftSheet extends StatelessWidget {
  const StoreWelcomeGiftSheet({
    super.key,
    required this.merchantName,
    required this.welcomeGift,
    this.subtitle,
  });

  final String merchantName;
  final String welcomeGift;
  final String? subtitle;

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 24),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(24),
      ),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(24, 28, 24, 28),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            // Handle bar
            Container(
              width: 36,
              height: 4,
              margin: const EdgeInsets.only(bottom: 20),
              decoration: BoxDecoration(
                color: StorefrontColors.textSecondary.withValues(alpha: 0.3),
                borderRadius: BorderRadius.circular(2),
              ),
            ),
            const Text(
              '🎉',
              style: TextStyle(fontSize: 48),
            ),
            const SizedBox(height: 12),
            Text(
              'Bienvenue chez $merchantName !',
              textAlign: TextAlign.center,
              style: GoogleFonts.outfit(
                fontSize: 20,
                fontWeight: FontWeight.w700,
                color: StorefrontColors.textPrimary,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              subtitle ??
                  'C\'est votre première visite. Le commerçant vous offre :',
              textAlign: TextAlign.center,
              style: GoogleFonts.outfit(
                fontSize: 14,
                color: StorefrontColors.textSecondary,
                height: 1.5,
              ),
            ),
            const SizedBox(height: 16),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  colors: [Color(0xFFF9A825), Color(0xFFE65100)],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
                borderRadius: BorderRadius.circular(16),
              ),
              child: Text(
                welcomeGift,
                textAlign: TextAlign.center,
                style: GoogleFonts.outfit(
                  fontSize: 16,
                  fontWeight: FontWeight.w700,
                  color: Colors.white,
                  height: 1.4,
                ),
              ),
            ),
            const SizedBox(height: 20),
            Text(
              'Montrez cette page au commerçant pour en bénéficier.',
              textAlign: TextAlign.center,
              style: GoogleFonts.outfit(
                fontSize: 12,
                color: StorefrontColors.textSecondary,
              ),
            ),
            const SizedBox(height: 20),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: () => Navigator.of(context).pop(),
                style: ElevatedButton.styleFrom(
                  backgroundColor: StorefrontColors.primaryGold,
                  foregroundColor: StorefrontColors.navyDark,
                  minimumSize: const Size.fromHeight(52),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16),
                  ),
                ),
                child: Text(
                  'Merci !',
                  style: GoogleFonts.outfit(
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// Main UI extension
// ─────────────────────────────────────────────────────────────────────────────

/// Sign-in prompt shown when a guest tries a follow / loyalty action.
void showStoreAuthGateSheet(
  BuildContext context,
  Merchant merchant, {
  String? message,
  VoidCallback? onRequestLogin,
}) {
  final name = merchant.displayName ?? merchant.name;
  showModalBottomSheet<void>(
    context: context,
    backgroundColor: StorefrontColors.backgroundLight,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
    ),
    builder: (ctx) => SafeArea(
      top: false,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(24, 20, 24, 28),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Center(
              child: Container(
                width: 36,
                height: 4,
                decoration: BoxDecoration(
                  color: StorefrontColors.primaryGold.withValues(alpha: 0.35),
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ),
            const SizedBox(height: 24),
            Container(
              width: 64,
              height: 64,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: LinearGradient(
                  colors: [
                    StorefrontColors.primaryGold.withValues(alpha: 0.15),
                    StorefrontColors.primaryGold.withValues(alpha: 0.25),
                  ],
                ),
                border: Border.all(
                  color: StorefrontColors.primaryGold.withValues(alpha: 0.5),
                  width: 1.5,
                ),
              ),
              child: const Icon(
                Icons.loyalty_rounded,
                color: StorefrontColors.primaryGold,
                size: 30,
              ),
            ),
            const SizedBox(height: 20),
            Text(
              'Connexion requise',
              style: GoogleFonts.outfit(
                fontSize: 20,
                fontWeight: FontWeight.w700,
                color: StorefrontColors.textPrimary,
              ),
            ),
            const SizedBox(height: 10),
            Text(
              message ??
                  'Pour enregistrer votre passage chez $name et accumuler des points fidélité, veuillez vous connecter.',
              textAlign: TextAlign.center,
              style: GoogleFonts.outfit(
                fontSize: 14,
                color: StorefrontColors.textSecondary,
                height: 1.5,
              ),
            ),
            const SizedBox(height: 28),
            SizedBox(
              width: double.infinity,
              child: GestureDetector(
                onTap: () {
                  Navigator.of(ctx).pop();
                  onRequestLogin?.call();
                },
                child: Container(
                  height: 52,
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(
                      colors: [
                        StorefrontColors.primaryGold,
                        Color(0xFFB8860B),
                      ],
                    ),
                    borderRadius: BorderRadius.circular(14),
                    boxShadow: [
                      BoxShadow(
                        color:
                            StorefrontColors.primaryGold.withValues(alpha: 0.3),
                        blurRadius: 12,
                        offset: const Offset(0, 4),
                      ),
                    ],
                  ),
                  alignment: Alignment.center,
                  child: Text(
                    'Se connecter / Créer un compte',
                    style: GoogleFonts.outfit(
                      fontSize: 15,
                      fontWeight: FontWeight.w700,
                      color: Colors.white,
                    ),
                  ),
                ),
              ),
            ),
            const SizedBox(height: 12),
            GestureDetector(
              onTap: () => Navigator.of(ctx).pop(),
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 8),
                child: Text(
                  'Continuer sans se connecter',
                  style: GoogleFonts.outfit(
                    fontSize: 14,
                    color: StorefrontColors.textSecondary,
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

/// QR/NFC scan while logged out — follow-the-store framing, not passage-first.
///
/// Opened by [_handleVitrineScanArrival] on [ScanVisitGuest]: proposes
/// login-to-follow with a "Continuer sans compte" escape hatch so the
/// storefront stays browsable.
/// Guest arrived by QR/NFC: connect to follow, or continue browsing.
void showStoreScanGuestConnectSheet(
  BuildContext context,
  Merchant merchant, {
  VoidCallback? onRequestLogin,
  required VoidCallback onContinueWithoutAccount,
}) {
  final name = merchant.displayName ?? merchant.name;
  showModalBottomSheet<void>(
    context: context,
    backgroundColor: StorefrontColors.backgroundLight,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
    ),
    builder: (ctx) => SafeArea(
      top: false,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(24, 20, 24, 28),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Center(
              child: Container(
                width: 36,
                height: 4,
                decoration: BoxDecoration(
                  color: StorefrontColors.primaryGold.withValues(alpha: 0.35),
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ),
            const SizedBox(height: 24),
            const Icon(
              Icons.storefront_rounded,
              size: 48,
              color: StorefrontColors.primaryGold,
            ),
            const SizedBox(height: 16),
            Text(
              'Rejoignez $name',
              textAlign: TextAlign.center,
              style: GoogleFonts.outfit(
                fontSize: 20,
                fontWeight: FontWeight.w700,
                color: StorefrontColors.textPrimary,
              ),
            ),
            const SizedBox(height: 10),
            Text(
              'Connectez-vous pour suivre ce magasin, recevoir ses actualités et utiliser la fidélité.',
              textAlign: TextAlign.center,
              style: GoogleFonts.outfit(
                fontSize: 14,
                color: StorefrontColors.textSecondary,
                height: 1.5,
              ),
            ),
            const SizedBox(height: 28),
            SizedBox(
              width: double.infinity,
              child: GestureDetector(
                onTap: () {
                  Navigator.of(ctx).pop();
                  onRequestLogin?.call();
                },
                child: Container(
                  height: 52,
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(
                      colors: [
                        StorefrontColors.primaryGold,
                        Color(0xFFB8860B),
                      ],
                    ),
                    borderRadius: BorderRadius.circular(14),
                  ),
                  alignment: Alignment.center,
                  child: Text(
                    'Se connecter pour suivre',
                    style: GoogleFonts.outfit(
                      fontSize: 15,
                      fontWeight: FontWeight.w700,
                      color: Colors.white,
                    ),
                  ),
                ),
              ),
            ),
            const SizedBox(height: 12),
            GestureDetector(
              onTap: () {
                Navigator.of(ctx).pop();
                onContinueWithoutAccount();
              },
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 8),
                child: Text(
                  'Continuer sans compte',
                  style: GoogleFonts.outfit(
                    fontSize: 14,
                    color: StorefrontColors.textSecondary,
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

/// Logged-in client scanned but does not follow yet.
///
/// Opened by [_handleVitrineScanArrival] on [ScanVisitNotFollowing]:
/// following only adds the shop to the carnet (+ welcome gift). Passage
/// validation requires a later scan while already following.
/// Logged-in non-follower arrived by scan and the CTA is not laid out:
/// explain follow-then-scan and offer « Suivre ce commerce ».
/// [onFollow] returns true when the follow was saved.
Future<void> showStoreScanFollowFirstSheet(
  BuildContext context,
  Merchant merchant, {
  required bool loyaltyActive,
  required Future<bool> Function() onFollow,
  required Future<void> Function() onFollowed,
}) async {
  final name = merchant.displayName ?? merchant.name;
  await showModalBottomSheet<void>(
    context: context,
    backgroundColor: StorefrontColors.backgroundLight,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
    ),
    builder: (ctx) => SafeArea(
      top: false,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(24, 20, 24, 28),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Center(
              child: Container(
                width: 36,
                height: 4,
                decoration: BoxDecoration(
                  color: StorefrontColors.primaryGold.withValues(alpha: 0.35),
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ),
            const SizedBox(height: 20),
            const Icon(
              Icons.favorite_rounded,
              size: 44,
              color: StorefrontColors.primaryGold,
            ),
            const SizedBox(height: 16),
            Text(
              'Suivez $name',
              textAlign: TextAlign.center,
              style: GoogleFonts.outfit(
                fontSize: 20,
                fontWeight: FontWeight.w700,
                color: StorefrontColors.textPrimary,
              ),
            ),
            const SizedBox(height: 10),
            Text(
              loyaltyActive
                  ? 'Ajoutez ce commerce à votre carnet Yuztoo. Vous validerez ensuite votre passage et profiterez de son programme de fidélité.'
                  : 'Ajoutez ce commerce à votre carnet Yuztoo pour suivre ses actualités et recevoir ses avantages.',
              textAlign: TextAlign.center,
              style: GoogleFonts.outfit(
                fontSize: 14,
                color: StorefrontColors.textSecondary,
                height: 1.5,
              ),
            ),
            const SizedBox(height: 22),
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: StorefrontColors.primaryGold.withValues(alpha: 0.06),
                borderRadius: BorderRadius.circular(16),
                border: Border.all(
                  color: StorefrontColors.primaryGold.withValues(alpha: 0.18),
                ),
              ),
              child: Column(
                children: [
                  _scanFollowHelpStep(
                    Icons.favorite_rounded,
                    '1. Suivez ce commerce',
                    'Il rejoint votre carnet Yuztoo.',
                  ),
                  if (loyaltyActive) ...[
                    const SizedBox(height: 14),
                    _scanFollowHelpStep(
                      Icons.contactless_rounded,
                      '2. Validez votre passage',
                      'Scannez une 2ᵉ fois une fois abonné pour enregistrer la visite.',
                    ),
                    const SizedBox(height: 14),
                    _scanFollowHelpStep(
                      Icons.card_giftcard_rounded,
                      '3. Gagnez des récompenses',
                      'Profitez de son programme de fidélité.',
                    ),
                  ] else ...[
                    const SizedBox(height: 14),
                    _scanFollowHelpStep(
                      Icons.notifications_active_rounded,
                      '2. Restez au courant',
                      'Recevez ses promos et nouveautés.',
                    ),
                  ],
                ],
              ),
            ),
            const SizedBox(height: 24),
            SizedBox(
              width: double.infinity,
              child: GestureDetector(
                onTap: () async {
                  final saved = await onFollow();
                  if (!ctx.mounted) return;
                  if (!saved) {
                    ScaffoldMessenger.of(ctx).showSnackBar(
                      const SnackBar(
                        content: Text('Échec de la sauvegarde'),
                        behavior: SnackBarBehavior.floating,
                      ),
                    );
                    return;
                  }
                  Navigator.of(ctx).pop();
                  if (!context.mounted) return;
                  await onFollowed();
                },
                child: Container(
                  height: 52,
                  decoration: BoxDecoration(
                    color: StorefrontColors.primaryGold,
                    borderRadius: BorderRadius.circular(14),
                  ),
                  alignment: Alignment.center,
                  child: Text(
                    'Suivre ce commerce',
                    style: GoogleFonts.outfit(
                      fontSize: 15,
                      fontWeight: FontWeight.w700,
                      color: StorefrontColors.navyDark,
                    ),
                  ),
                ),
              ),
            ),
            const SizedBox(height: 12),
            GestureDetector(
              onTap: () => Navigator.of(ctx).pop(),
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 8),
                child: Text(
                  'Plus tard',
                  style: GoogleFonts.outfit(
                    fontSize: 14,
                    color: StorefrontColors.textSecondary,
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

/// A single row of the "how it works" helper shown in the follow sheet.
Widget _scanFollowHelpStep(
  IconData icon,
  String title,
  String subtitle,
) {
  return Row(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Container(
        width: 34,
        height: 34,
        decoration: BoxDecoration(
          color: StorefrontColors.primaryGold.withValues(alpha: 0.12),
          borderRadius: BorderRadius.circular(10),
        ),
        alignment: Alignment.center,
        child: Icon(icon, size: 18, color: StorefrontColors.primaryGold),
      ),
      const SizedBox(width: 12),
      Expanded(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              title,
              style: GoogleFonts.outfit(
                fontSize: 14,
                fontWeight: FontWeight.w600,
                color: StorefrontColors.textPrimary,
              ),
            ),
            const SizedBox(height: 2),
            Text(
              subtitle,
              style: GoogleFonts.outfit(
                fontSize: 12.5,
                color: StorefrontColors.textSecondary,
                height: 1.4,
              ),
            ),
          ],
        ),
      ),
    ],
  );
}
