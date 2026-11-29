// Storefront body (W08 step 5): pure rendering with explicit inputs.
import 'dart:async';

import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../../merchant/domain/entities/merchant.dart';
import '../../../promotions/domain/entities/promotion.dart';
import '../../../storefront/domain/entities/business_hours.dart';
import '../../../storefront/presentation/widgets/storefront_colors.dart';
import '../../../storefront/presentation/widgets/navigation_tabs.dart';
import 'store_profile_banner_section.dart';

import 'store_profile_top_bar.dart';
import 'store_profile_launchers.dart';
import 'store_profile_tabs.dart';
import 'store_mute_bell_button.dart';

/// Storefront content (header, hero, tabs) for one merchant — pure
/// rendering from immutable inputs; every action is a named callback.
/// The page (`StoreProfileScreen`) owns the state and the providers.
class StoreProfileBody extends StatelessWidget {
  const StoreProfileBody({
    super.key,
    required this.merchant,
    required this.promotions,
    required this.userId,
    required this.isFollowing,
    required this.heartLevel,
    required this.followersCount,
    required this.welcomeBonClaimed,
    required this.activeTab,
    required this.isFollowToggling,
    required this.followCtaKey,
    required this.scrollController,
    required this.onBack,
    required this.onMore,
    required this.onRefresh,
    required this.onTabChanged,
    required this.onHeartLevel,
    required this.onFollowToggle,
    required this.onPromoTap,
    this.showOfflinePreviewBanner = false,
  });

  final Merchant merchant;
  final List<Promotion> promotions;
  final String? userId;
  final bool isFollowing;
  final int heartLevel;
  final int followersCount;
  final bool welcomeBonClaimed;
  final String activeTab;
  final bool isFollowToggling;

  /// Anchors the « Suivre » CTA for the scan coachmark spotlight.
  final GlobalKey followCtaKey;
  final ScrollController scrollController;
  final bool showOfflinePreviewBanner;

  final VoidCallback onBack;

  /// Safety menu (block / report); null hides the button.
  final VoidCallback? onMore;
  final Future<void> Function() onRefresh;
  final ValueChanged<String> onTabChanged;
  final ValueChanged<int> onHeartLevel;

  /// Called with the follow state *before* the toggle.
  final ValueChanged<bool> onFollowToggle;
  final ValueChanged<Promotion> onPromoTap;

  @override
  Widget build(BuildContext context) {
    final name = merchant.displayName ?? merchant.name;
    final activity = merchant.displayCategory ??
        (merchant.city.isNotEmpty ? merchant.city : 'Commerçant');
    final hours = merchant.hours != null && merchant.hours!.isNotEmpty
        ? BusinessHours.fromMap(merchant.hours)
        : null;

    return Column(
      children: [
        // Safety menu (block / report) is hidden on the merchant's OWN
        // storefront (preview) and for guests: blocking is a per-account
        // preference and signalements need a verified reporter.
        StoreProfileTopBar(
          title: name,
          onBack: onBack,
          onMore: onMore,
        ),
        // ── Scrollable body ──────────────────────────────────────────────────
        Expanded(
          child: RefreshIndicator(
            color: StorefrontColors.primaryGold,
            backgroundColor: Colors.white,
            displacement: 80,
            // Real refresh: invalidate every provider this screen reads from
            // and await the storefront page-data future before completing —
            // so the spinner stays up until the new data has actually
            // landed (not just been requested). Without awaiting `.future`
            // the spinner snaps back instantly and users assume "nothing
            // happened" because the new merchant/promotions paint a few
            // hundred ms later.
            onRefresh: onRefresh,
            child: SingleChildScrollView(
              controller: scrollController,
              physics: const AlwaysScrollableScrollPhysics(
                  parent: BouncingScrollPhysics()),
              padding: EdgeInsets.only(
                bottom: MediaQuery.of(context).padding.bottom + 24,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Banner (full-bleed, below the white top bar)
                  StoreProfileBannerSection(
                    bannerImageUrl: merchant.bannerUrl ?? merchant.logoUrl,
                    profileImageUrl: merchant.logoUrl ?? merchant.bannerUrl,
                  ),
                  const SizedBox(height: 56), // room for the overlapping logo

                  if (showOfflinePreviewBanner) ...[
                    Padding(
                      padding: const EdgeInsets.fromLTRB(24, 0, 24, 16),
                      child: Container(
                        width: double.infinity,
                        padding: const EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 12,
                        ),
                        decoration: BoxDecoration(
                          color: StorefrontColors.primaryGold
                              .withValues(alpha: 0.12),
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(
                            color: StorefrontColors.primaryGold
                                .withValues(alpha: 0.35),
                          ),
                        ),
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Icon(
                              Icons.visibility_outlined,
                              size: 18,
                              color: StorefrontColors.primaryGold,
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Text(
                                'Aperçu — votre commerce est hors ligne. '
                                'Les clients ne voient pas cette vitrine '
                                'tant qu\'il n\'est pas en ligne.',
                                style: GoogleFonts.outfit(
                                  fontSize: 12,
                                  height: 1.45,
                                  color: StorefrontColors.textSecondary,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],

                  // ── Profile info ─────────────────────────────────────────────
                  Padding(
                    padding: const EdgeInsets.fromLTRB(24, 0, 24, 0),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        // Name + hearts
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.center,
                          children: [
                            Expanded(
                              child: Text(
                                name,
                                style: GoogleFonts.outfit(
                                  fontSize: 22,
                                  fontWeight: FontWeight.w700,
                                  color: StorefrontColors.textPrimary,
                                  height: 1.2,
                                ),
                              ),
                            ),
                            _buildHearts(),
                          ],
                        ),
                        const SizedBox(height: 4),

                        // Category / city
                        Text(
                          activity,
                          style: GoogleFonts.outfit(
                            fontSize: 14,
                            color: StorefrontColors.textSecondary,
                            height: 1.4,
                          ),
                        ),
                        const SizedBox(height: 8),

                        // Followers pill
                        StoreFollowersPill(count: followersCount),
                        const SizedBox(height: 8),
                        StoreMobilityAccessibilityPill(
                          level: merchant.mobilityAccessibility,
                        ),
                        const SizedBox(height: 16),

                        const SizedBox(height: 0),

                        // Welcome-gift card.
                        //
                        // Previously this hid the card the moment the client
                        // followed the merchant, which buried the welcome bon
                        // between "follow" and "claim" — users complained they
                        // could not find the bon ("premier cadeau de bienvenu
                        // est difficile à trouver"). The card now stays visible
                        // until the bon is actually claimed (or never offered),
                        // and is suppressed on the merchant's own preview
                        // because welcoming yourself makes no sense.
                        if ((merchant.welcomeGiftDescription
                                    ?.trim()
                                    .isNotEmpty ??
                                false) &&
                            !welcomeBonClaimed &&
                            userId != merchant.id)
                          _buildWelcomeGiftCard(
                              merchant.welcomeGiftDescription!.trim()),
                        const SizedBox(height: 12),
                        _buildActionRow(),
                      ],
                    ),
                  ),

                  const SizedBox(height: 24),

                  // ── Tabs ─────────────────────────────────────────────────────
                  NavigationTabs(
                    activeTab: activeTab,
                    onTabChanged: onTabChanged,
                  ),
                  const SizedBox(height: 16),

                  // ── Tab content ──────────────────────────────────────────────
                  if (activeTab == 'accueil') ...[
                    StoreAccueilTab(
                      merchant: merchant,
                      promotions: promotions,
                      onPromoTap: (promo) => onPromoTap(promo),
                      onCallPhone: (phone) => launchStorePhone(context, phone),
                      onOpenMaps: (address) =>
                          launchStoreMaps(context, address),
                      onOpenWebsite: (url) => launchStoreWebsite(context, url),
                    ),
                  ] else if (activeTab == 'horaires') ...[
                    StoreHoraireTab(hours: hours),
                  ] else if (activeTab == 'actualite') ...[
                    StoreActualiteTab(
                      merchantId: merchant.id,
                      imageUrls: merchant.newsImageUrls ?? const [],
                      description: merchant.description,
                    ),
                  ],

                  // Discreet unfollow link sits at the absolute bottom of
                  // the storefront, after every tab content block. Only
                  // visible to signed-in followers — see
                  // [_buildBottomUnfollowLink] for design rationale.
                  _buildBottomUnfollowLink(),

                  const SizedBox(height: 32),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildHearts() {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: List.generate(3, (index) {
        final target = index + 1;
        final isActive = heartLevel >= target;
        return Padding(
          padding: EdgeInsets.only(left: index == 0 ? 8 : 4),
          child: InkWell(
            borderRadius: BorderRadius.circular(16),
            onTap: isFollowToggling
                ? null
                : () {
                    final next = heartLevel == target ? target - 1 : target;
                    onHeartLevel(next);
                  },
            child: Padding(
              padding: const EdgeInsets.all(3),
              child: Icon(
                Icons.favorite_rounded,
                color: isActive
                    ? StorefrontColors.primaryGold
                    : StorefrontColors.textSecondary.withValues(alpha: 0.3),
                size: 22,
              ),
            ),
          ),
        );
      }),
    );
  }

  Widget _buildWelcomeGiftCard(String description) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      decoration: BoxDecoration(
        color: StorefrontColors.primaryGold.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: StorefrontColors.primaryGold.withValues(alpha: 0.55),
          width: 1.2,
        ),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('🎁', style: TextStyle(fontSize: 22)),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Cadeau de bienvenue',
                  style: GoogleFonts.outfit(
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                    color: StorefrontColors.primaryGold,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  description,
                  style: GoogleFonts.outfit(
                    fontSize: 13,
                    color: StorefrontColors.textPrimary,
                    height: 1.45,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildActionRow() {
    final merchantId = merchant.id;

    if (isFollowing) {
      // Followed: hide the big "Ne plus suivre" button entirely. Surface
      // only the mute bell here — the unfollow lives at the bottom now.
      final uid = userId;
      if (uid == null) return const SizedBox.shrink();
      return Align(
        alignment: Alignment.centerRight,
        child: StoreMuteBellButton(userId: uid, merchantId: merchantId),
      );
    }

    // Not following → primary "Suivre ce commerce" CTA, full-width gold.
    final Widget buttonChild = isFollowToggling
        ? const SizedBox(
            width: 18,
            height: 18,
            child: CircularProgressIndicator(
              strokeWidth: 2,
              color: StorefrontColors.navyDark,
            ),
          )
        : Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Icon(Icons.add_rounded,
                  size: 18, color: StorefrontColors.navyDark),
              const SizedBox(width: 6),
              Text(
                'Suivre ce commerce',
                style: GoogleFonts.outfit(
                  fontSize: 14,
                  fontWeight: FontWeight.w700,
                  color: StorefrontColors.navyDark,
                ),
              ),
            ],
          );

    return SizedBox(
      key: followCtaKey,
      width: double.infinity,
      child: InkWell(
        onTap: isFollowToggling ? null : () => onFollowToggle(false),
        borderRadius: BorderRadius.circular(14),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 250),
          curve: Curves.easeOutCubic,
          padding: const EdgeInsets.symmetric(vertical: 14),
          decoration: BoxDecoration(
            color: StorefrontColors.primaryGold,
            borderRadius: BorderRadius.circular(14),
          ),
          alignment: Alignment.center,
          child: buttonChild,
        ),
      ),
    );
  }

  Widget _buildBottomUnfollowLink() {
    if (!isFollowing || userId == null) return const SizedBox.shrink();

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 8),
      child: Center(
        child: TextButton(
          onPressed: isFollowToggling ? null : () => onFollowToggle(true),
          style: TextButton.styleFrom(
            foregroundColor: StorefrontColors.textSecondary,
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            minimumSize: const Size(0, 0),
            tapTargetSize: MaterialTapTargetSize.shrinkWrap,
          ),
          child: isFollowToggling
              ? const SizedBox(
                  width: 14,
                  height: 14,
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                    color: StorefrontColors.textSecondary,
                  ),
                )
              : Text(
                  'Ne plus suivre',
                  style: GoogleFonts.outfit(
                    fontSize: 13,
                    fontWeight: FontWeight.w500,
                    color: StorefrontColors.textSecondary,
                    decoration: TextDecoration.none,
                  ),
                ),
        ),
      ),
    );
  }
}
