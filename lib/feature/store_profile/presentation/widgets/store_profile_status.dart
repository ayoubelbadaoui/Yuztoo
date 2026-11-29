// Store profile status states: error, offline preview, section label (W08 step 1).

import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../../storefront/presentation/widgets/storefront_colors.dart';



import 'store_profile_top_bar.dart';

class StoreProfileErrorBack extends StatelessWidget {
  const StoreProfileErrorBack({super.key, required this.onBack, this.onRetry});

  final VoidCallback onBack;

  /// Re-fetches the page. Without it a transient network failure stayed
  /// "Commerce introuvable" until the app restarted (provider is cached).
  final VoidCallback? onRetry;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        StoreProfileTopBar(title: 'Commerce', onBack: onBack),
        Expanded(
          child: Center(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const Icon(Icons.store_outlined,
                    size: 48, color: StorefrontColors.primaryGold),
                const SizedBox(height: 16),
                Text(
                  'Commerce introuvable',
                  style: GoogleFonts.outfit(
                    fontSize: 16,
                    fontWeight: FontWeight.w600,
                    color: StorefrontColors.textSecondary,
                  ),
                ),
                if (onRetry != null) ...[
                  const SizedBox(height: 6),
                  Text(
                    'Vérifiez votre connexion puis réessayez.',
                    style: GoogleFonts.outfit(
                      fontSize: 13,
                      color: StorefrontColors.textSecondary,
                    ),
                  ),
                  const SizedBox(height: 16),
                  TextButton.icon(
                    onPressed: onRetry,
                    icon: const Icon(Icons.refresh_rounded,
                        color: StorefrontColors.primaryGold),
                    label: Text(
                      'Réessayer',
                      style: GoogleFonts.outfit(
                        fontSize: 15,
                        fontWeight: FontWeight.w600,
                        color: StorefrontColors.primaryGold,
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
      ],
    );
  }
}

/// Shown when a merchant's status is not 'active' (offline / draft).
/// Clients who reach the page via QR code or deep link see this instead of
/// the full storefront so they are never misled by stale content.
///
/// When the client already follows this offline shop, they must still be able
/// to unfollow (production: stuck vignettes in Mon Carnet).
class StoreProfileOffline extends StatelessWidget {
  const StoreProfileOffline({
    super.key,
    required this.merchantName,
    required this.onBack,
    this.isFollowing = false,
    this.isUnfollowBusy = false,
    this.onUnfollow,
  });

  final String merchantName;
  final VoidCallback onBack;
  final bool isFollowing;
  final bool isUnfollowBusy;
  final VoidCallback? onUnfollow;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        StoreProfileTopBar(title: merchantName, onBack: onBack),
        Expanded(
          child: SafeArea(
            top: false,
            child: Column(
              children: [
                Expanded(
                  child: Center(
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 40),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Container(
                            width: 72,
                            height: 72,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              color: StorefrontColors.primaryGold
                                  .withValues(alpha: 0.1),
                            ),
                            child: const Icon(
                              Icons.storefront_outlined,
                              size: 36,
                              color: StorefrontColors.primaryGold,
                            ),
                          ),
                          const SizedBox(height: 20),
                          Text(
                            merchantName,
                            style: GoogleFonts.outfit(
                              fontSize: 18,
                              fontWeight: FontWeight.w700,
                              color: StorefrontColors.navyDark,
                            ),
                            textAlign: TextAlign.center,
                          ),
                          const SizedBox(height: 10),
                          Text(
                            'Ce commerce est actuellement hors ligne.',
                            style: GoogleFonts.outfit(
                              fontSize: 14,
                              color: StorefrontColors.textSecondary,
                              height: 1.5,
                            ),
                            textAlign: TextAlign.center,
                          ),
                          const SizedBox(height: 6),
                          Text(
                            isFollowing
                                ? 'Vous pouvez le retirer de votre carnet Yuztoo.'
                                : 'Revenez plus tard ou contactez-le directement.',
                            style: GoogleFonts.outfit(
                              fontSize: 13,
                              color: StorefrontColors.textSecondary,
                              height: 1.5,
                            ),
                            textAlign: TextAlign.center,
                          ),
                          if (isFollowing && onUnfollow != null) ...[
                            const SizedBox(height: 24),
                            SizedBox(
                              width: double.infinity,
                              child: OutlinedButton(
                                onPressed: isUnfollowBusy ? null : onUnfollow,
                                style: OutlinedButton.styleFrom(
                                  foregroundColor: StorefrontColors.navyDark,
                                  side: const BorderSide(
                                    color: StorefrontColors.primaryGold,
                                  ),
                                  padding:
                                      const EdgeInsets.symmetric(vertical: 14),
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(14),
                                  ),
                                ),
                                child: isUnfollowBusy
                                    ? const SizedBox(
                                        width: 18,
                                        height: 18,
                                        child: CircularProgressIndicator(
                                          strokeWidth: 2,
                                          color: StorefrontColors.primaryGold,
                                        ),
                                      )
                                    : Text(
                                        'Ne plus suivre',
                                        style: GoogleFonts.outfit(
                                          fontSize: 14,
                                          fontWeight: FontWeight.w700,
                                        ),
                                      ),
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

/// Section header label (e.g. "Téléphone", "Adresse")
class StoreProfileSectionLabel extends StatelessWidget {
  const StoreProfileSectionLabel(this.text, {super.key});
  final String text;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(24, 24, 24, 8),
      child: Text(
        text.toUpperCase(),
        style: GoogleFonts.outfit(
          fontSize: 11,
          fontWeight: FontWeight.w700,
          color: StorefrontColors.textSecondary,
          letterSpacing: 0.8,
        ),
      ),
    );
  }
}
