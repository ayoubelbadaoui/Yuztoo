// Store profile tabs (Accueil / Horaires / Actualité) and header pills (W08 step 1).
import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../../merchant_associations/application/providers.dart';
import '../../../merchant_associations/presentation/association_group_page.dart';
import '../../../merchant_partners/application/providers.dart'
    as partners_providers;
import '../../../merchant/domain/entities/merchant.dart';
import '../../../merchant/domain/entities/merchant_storefront_link.dart';
import '../../../merchant/domain/entities/mobility_accessibility.dart';
import '../../../promotions/domain/entities/promotion.dart';
import '../../../storefront/application/news_photo_engagement_providers.dart';
import '../../../storefront/domain/entities/news_photo_engagement.dart';
import '../../../storefront/domain/entities/business_hours.dart';
import '../../../storefront/presentation/widgets/storefront_colors.dart';
import '../../../storefront/presentation/widgets/news_section.dart';
import '../../application/providers.dart';

import 'store_profile_status.dart';
import 'store_promotions_list.dart';

/// Accueil tab — contact info + description + promotions + partner recommendations.
class StoreAccueilTab extends ConsumerWidget {
  const StoreAccueilTab({
    super.key,
    required this.merchant,
    required this.promotions,
    required this.onPromoTap,
    required this.onCallPhone,
    required this.onOpenMaps,
    required this.onOpenWebsite,
  });
  final Merchant merchant;
  final List<Promotion> promotions;
  final void Function(Promotion) onPromoTap;

  /// Contact taps — the page wires them to the platform launchers.
  final void Function(String phone) onCallPhone;
  final void Function(String address) onOpenMaps;
  final void Function(String url) onOpenWebsite;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final partnersAsync =
        ref.watch(partners_providers.merchantPartnersProvider(merchant.id));
    final partners = partnersAsync.valueOrNull ?? [];
    final confirmedPartners = partners.where((p) => !p.isPending).toList();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Description
        if (merchant.description != null &&
            merchant.description!.isNotEmpty) ...[
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 24),
            child: Container(
              width: double.infinity,
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: const Color(0xFFEEE8DE)),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.03),
                    blurRadius: 8,
                    offset: const Offset(0, 2),
                  ),
                ],
              ),
              child: Text(
                merchant.description!,
                style: GoogleFonts.outfit(
                  fontSize: 14,
                  height: 1.65,
                  color: StorefrontColors.textSecondary,
                  fontStyle: FontStyle.italic,
                ),
              ),
            ),
          ),
          const SizedBox(height: 16),
        ],

        // Info card (phone + address grouped together)
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 24),
          child: Container(
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: const Color(0xFFEEE8DE)),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.03),
                  blurRadius: 8,
                  offset: const Offset(0, 2),
                ),
              ],
            ),
            child: Column(
              children: [
                _InfoTile(
                  icon: Icons.phone_outlined,
                  label: 'Téléphone',
                  value: merchant.phone,
                  isFirst: true,
                  onTap: () => onCallPhone(merchant.phone),
                ),
                const Divider(
                    height: 1, thickness: 1, color: Color(0xFFEEE8DE)),
                _InfoTile(
                  icon: Icons.place_outlined,
                  label: 'Adresse',
                  value: merchant.address ?? merchant.city,
                  isFirst: false,
                  onTap: () => onOpenMaps(merchant.address ?? merchant.city),
                ),
                if (merchant.websiteUrl != null &&
                    merchant.websiteUrl!.isNotEmpty) ...[
                  const Divider(
                      height: 1, thickness: 1, color: Color(0xFFEEE8DE)),
                  _InfoTile(
                    icon: Icons.language_outlined,
                    label: 'Site web',
                    value:
                        MerchantStorefrontLink.shortUrl(merchant.websiteUrl!),
                    isFirst: false,
                    onTap: () => onOpenWebsite(merchant.websiteUrl!),
                  ),
                ],
                for (final link in merchant.storefrontLinks) ...[
                  const Divider(
                      height: 1, thickness: 1, color: Color(0xFFEEE8DE)),
                  _InfoTile(
                    icon: link.isLaunchableUrl
                        ? Icons.open_in_new_rounded
                        : Icons.info_outline_rounded,
                    label: link.label,
                    value: link.displayValue,
                    isFirst: false,
                    onTap: link.isLaunchableUrl
                        ? () => onOpenWebsite(link.value)
                        : null,
                  ),
                ],
              ],
            ),
          ),
        ),

        // Promotions
        if (promotions.isNotEmpty) ...[
          const StoreProfileSectionLabel('Promotions en cours'),
          const SizedBox(height: 4),
          StorePromotionsList(
            promotions: promotions,
            onPromoTap: onPromoTap,
          ),
        ],

        if (promotions.isEmpty) const SizedBox(height: 8),

        // Recommended partners — only shown when partners exist
        if (confirmedPartners.isNotEmpty) ...[
          const SizedBox(height: 16),
          const StoreProfileSectionLabel('Recommandés par ce commerce'),
          const SizedBox(height: 8),
          SizedBox(
            height: 90,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 24),
              itemCount: confirmedPartners.length,
              separatorBuilder: (_, __) => const SizedBox(width: 12),
              itemBuilder: (_, i) {
                final p = confirmedPartners[i];
                return GestureDetector(
                  onTap: () {
                    ref.read(selectedStoreMerchantIdProvider.notifier).state =
                        p.partnerMerchantId;
                  },
                  child: Column(
                    children: [
                      Container(
                        width: 56,
                        height: 56,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: StorefrontColors.primaryGold
                              .withValues(alpha: 0.08),
                          border: Border.all(
                            color: StorefrontColors.primaryGold
                                .withValues(alpha: 0.3),
                          ),
                        ),
                        child: p.partnerLogoUrl != null
                            ? ClipOval(
                                child: Image.network(
                                  p.partnerLogoUrl!,
                                  fit: BoxFit.cover,
                                  errorBuilder: (_, __, ___) => const Icon(
                                    Icons.store_rounded,
                                    color: StorefrontColors.primaryGold,
                                    size: 24,
                                  ),
                                ),
                              )
                            : const Icon(
                                Icons.store_rounded,
                                color: StorefrontColors.primaryGold,
                                size: 24,
                              ),
                      ),
                      const SizedBox(height: 6),
                      SizedBox(
                        width: 64,
                        child: Text(
                          p.partnerName,
                          textAlign: TextAlign.center,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: GoogleFonts.outfit(
                            fontSize: 10,
                            color: StorefrontColors.textSecondary,
                          ),
                        ),
                      ),
                    ],
                  ),
                );
              },
            ),
          ),
          const SizedBox(height: 8),
        ],

        _ClientAssociationSection(merchantId: merchant.id),
      ],
    );
  }
}

/// Association row on the client vitrine: opens the group page listing every
/// shop of the association. Hidden unless the merchant is an approved member.
class _ClientAssociationSection extends ConsumerWidget {
  const _ClientAssociationSection({required this.merchantId});

  final String merchantId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final membership =
        ref.watch(publicAssociationForMerchantProvider(merchantId)).valueOrNull;
    if (membership == null) return const SizedBox.shrink();
    final association = membership.association;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const SizedBox(height: 16),
        const StoreProfileSectionLabel('Association de commerçants'),
        const SizedBox(height: 8),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 24),
          child: Material(
            color: StorefrontColors.primaryGold.withValues(alpha: 0.06),
            borderRadius: BorderRadius.circular(14),
            child: InkWell(
              borderRadius: BorderRadius.circular(14),
              onTap: () => Navigator.of(context).push(
                MaterialPageRoute<void>(
                  builder: (_) => AssociationGroupPage(
                    association: association,
                    onOpenMerchant: (id) {
                      Navigator.of(context).pop();
                      ref.read(selectedStoreMerchantIdProvider.notifier).state =
                          id;
                    },
                  ),
                ),
              ),
              child: Padding(
                padding:
                    const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
                child: Row(
                  children: [
                    Container(
                      width: 42,
                      height: 42,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: StorefrontColors.primaryGold
                            .withValues(alpha: 0.12),
                      ),
                      child: const Icon(
                        Icons.groups_rounded,
                        color: StorefrontColors.primaryGold,
                        size: 20,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            association.name,
                            style: GoogleFonts.outfit(
                              fontSize: 13.5,
                              fontWeight: FontWeight.w600,
                              color: StorefrontColors.textPrimary,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            'Voir les ${association.memberCount} commerces',
                            style: GoogleFonts.outfit(
                              fontSize: 11.5,
                              color: StorefrontColors.textSecondary,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const Icon(
                      Icons.chevron_right_rounded,
                      color: StorefrontColors.primaryGold,
                      size: 20,
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
        const SizedBox(height: 8),
      ],
    );
  }
}

class _InfoTile extends StatelessWidget {
  const _InfoTile({
    required this.icon,
    required this.label,
    required this.value,
    required this.isFirst,
    this.onTap,
  });
  final IconData icon;
  final String label;
  final String value;
  final bool isFirst;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(onTap != null ? 12 : 0),
      child: Padding(
        padding: EdgeInsets.fromLTRB(16, isFirst ? 14 : 12, 16, 14),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              width: 36,
              height: 36,
              decoration: BoxDecoration(
                color: StorefrontColors.primaryGold.withValues(alpha: 0.10),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Icon(icon, color: StorefrontColors.primaryGold, size: 18),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    label,
                    style: GoogleFonts.outfit(
                      fontSize: 11,
                      fontWeight: FontWeight.w600,
                      color: StorefrontColors.textSecondary,
                      letterSpacing: 0.4,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    value,
                    style: GoogleFonts.outfit(
                      fontSize: 14,
                      color: onTap != null
                          ? StorefrontColors.primaryGold
                          : StorefrontColors.textPrimary,
                      height: 1.4,
                      decoration: TextDecoration.none,
                    ),
                  ),
                ],
              ),
            ),
            if (onTap != null)
              const Icon(Icons.chevron_right_rounded,
                  color: StorefrontColors.primaryGold, size: 18),
          ],
        ),
      ),
    );
  }
}

/// Horaires tab — business hours with today highlighted.
class StoreHoraireTab extends StatelessWidget {
  const StoreHoraireTab({super.key, this.hours});
  final BusinessHours? hours;

  @override
  Widget build(BuildContext context) {
    if (hours == null) {
      return Padding(
        padding: const EdgeInsets.symmetric(horizontal: 24),
        child: Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: const Color(0xFFEEE8DE)),
          ),
          child: Row(
            children: [
              const Icon(Icons.schedule_outlined,
                  color: StorefrontColors.textSecondary, size: 20),
              const SizedBox(width: 12),
              Text(
                'Horaires non renseignés',
                style: GoogleFonts.outfit(
                  fontSize: 14,
                  color: StorefrontColors.textSecondary,
                ),
              ),
            ],
          ),
        ),
      );
    }

    final todayName = _todayDayName();
    final h = hours!;

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Exceptional closure banner — shown above the regular hours.
          if (h.hasExceptionalClosure) ...[
            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
              decoration: BoxDecoration(
                color: Colors.orange.shade50,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: Colors.orange.shade300, width: 1),
              ),
              child: Row(
                children: [
                  Icon(Icons.warning_amber_rounded,
                      color: Colors.orange.shade700, size: 20),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Fermeture exceptionnelle',
                          style: GoogleFonts.outfit(
                            fontSize: 13,
                            fontWeight: FontWeight.w700,
                            color: Colors.orange.shade800,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          'Ce commerce est temporairement fermé. Les horaires habituels ne s\'appliquent pas.',
                          style: GoogleFonts.outfit(
                            fontSize: 12,
                            color: Colors.orange.shade700,
                            height: 1.4,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),
          ],
          Opacity(
            opacity: h.hasExceptionalClosure ? 0.45 : 1.0,
            child: Container(
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: const Color(0xFFEEE8DE)),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.03),
                    blurRadius: 8,
                    offset: const Offset(0, 2),
                  ),
                ],
              ),
              child: Column(
                children: h.allDays.asMap().entries.map((entry) {
                  final i = entry.key;
                  final day = entry.value;
                  final isToday =
                      day.dayName.toLowerCase() == todayName.toLowerCase();
                  return Column(
                    children: [
                      if (i > 0)
                        const Divider(
                            height: 1,
                            thickness: 1,
                            color: Color(0xFFF5F0E8),
                            indent: 16,
                            endIndent: 16),
                      Container(
                        color: isToday
                            ? StorefrontColors.primaryGold
                                .withValues(alpha: 0.06)
                            : Colors.transparent,
                        child: Padding(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 16, vertical: 13),
                          child: Row(
                            children: [
                              if (isToday)
                                Container(
                                  width: 6,
                                  height: 6,
                                  margin: const EdgeInsets.only(right: 8),
                                  decoration: const BoxDecoration(
                                    color: StorefrontColors.primaryGold,
                                    shape: BoxShape.circle,
                                  ),
                                )
                              else
                                const SizedBox(width: 14),
                              Text(
                                day.dayName,
                                style: GoogleFonts.outfit(
                                  fontSize: 14,
                                  fontWeight: isToday
                                      ? FontWeight.w700
                                      : FontWeight.w400,
                                  color: isToday
                                      ? StorefrontColors.primaryGold
                                      : StorefrontColors.textPrimary,
                                ),
                              ),
                              const Spacer(),
                              Text(
                                day.displayText,
                                style: GoogleFonts.outfit(
                                  fontSize: 14,
                                  fontWeight: isToday
                                      ? FontWeight.w600
                                      : FontWeight.w400,
                                  color: isToday
                                      ? StorefrontColors.primaryGold
                                      : StorefrontColors.textSecondary,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],
                  );
                }).toList(),
              ),
            ),
          ),
        ],
      ),
    );
  }

  String _todayDayName() {
    const days = [
      'Lundi',
      'Mardi',
      'Mercredi',
      'Jeudi',
      'Vendredi',
      'Samedi',
      'Dimanche',
    ];
    return days[DateTime.now().weekday - 1];
  }
}

/// Actualité tab — merchant's photos + merchant's description text.
/// Photos are read-only; the client can like them and each open counts a view.
class StoreActualiteTab extends ConsumerWidget {
  const StoreActualiteTab({
    super.key,
    required this.merchantId,
    required this.imageUrls,
    this.description,
  });
  final String merchantId;
  final List<String> imageUrls;
  final String? description;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final viewerId = ref.watch(currentUserIdProvider);
    final engagementKey = newsPhotoEngagementKey(
      merchantId: merchantId,
      imageUrls: imageUrls,
      viewerId: viewerId,
    );
    // Watch cache version so optimistic likes rebuild tiles immediately.
    ref.watch(newsPhotoEngagementCacheProvider);
    final remote =
        ref.watch(newsPhotoEngagementMapProvider(engagementKey)).valueOrNull ??
            const <String, NewsPhotoEngagement>{};
    final engagement =
        ref.read(newsPhotoEngagementCacheProvider.notifier).overlay(
              merchantId: merchantId,
              viewerId: viewerId,
              server: remote,
            );

    // Only signed-in clients (never the owner previewing) can like / be counted.
    final canEngage = viewerId != null && viewerId != merchantId;

    return NewsSection(
      // Photos only — description lives in the Accueil tab
      content: null,
      imageUrls: imageUrls,
      showMedia: true,
      showDescription: false,
      showUploadButton: false,
      engagementByUrl: engagement,
      showEngagementStats: true,
      engagementInteractive: canEngage,
      onPhotoViewed: canEngage
          ? (url) {
              // Background only — do not await or invalidate (keeps likes snappy).
              unawaited(ref.read(recordNewsPhotoViewProvider)(
                merchantId: merchantId,
                viewerId: viewerId,
                imageUrl: url,
              ));
            }
          : null,
      onToggleLike: canEngage
          ? (url) async {
              // Instant cache + UI; Firestore write runs in the background.
              return toggleNewsPhotoLikeOptimistic(
                ref: ref,
                merchantId: merchantId,
                viewerId: viewerId,
                imageUrl: url,
                current: engagement[url],
              );
            }
          : null,
    );
  }
}

/// Compact follower count pill.
class StoreFollowersPill extends StatelessWidget {
  const StoreFollowersPill({super.key, required this.count});
  final int count;

  @override
  Widget build(BuildContext context) {
    final label = count <= 1 ? '$count abonné' : '$count abonnés';
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: StorefrontColors.primaryGold.withValues(alpha: 0.10),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: StorefrontColors.primaryGold.withValues(alpha: 0.25),
        ),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(Icons.people_outline_rounded,
              size: 13, color: StorefrontColors.primaryGold),
          const SizedBox(width: 4),
          Text(
            label,
            style: GoogleFonts.outfit(
              fontSize: 12,
              fontWeight: FontWeight.w600,
              color: StorefrontColors.primaryGold,
            ),
          ),
        ],
      ),
    );
  }
}

/// PMR accessibility pill under the follower count on the vitrine.
class StoreMobilityAccessibilityPill extends StatelessWidget {
  const StoreMobilityAccessibilityPill({super.key, required this.level});

  final MobilityAccessibility level;

  Color get _accent => switch (level) {
        MobilityAccessibility.wheelchairAccessible => const Color(0xFF2E7D32),
        MobilityAccessibility.assisted => const Color(0xFFE65100),
        MobilityAccessibility.unspecified => const Color(0xFF757575),
      };

  @override
  Widget build(BuildContext context) {
    final color = _accent;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.10),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: color.withValues(alpha: 0.28)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(Icons.accessible_rounded, size: 14, color: color),
          const SizedBox(width: 5),
          Flexible(
            child: Text(
              level.shortLabel,
              style: GoogleFonts.outfit(
                fontSize: 12,
                fontWeight: FontWeight.w600,
                color: color,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// Storefront safety widgets — shared across the block + report flows.
// ─────────────────────────────────────────────────────────────────────────────
