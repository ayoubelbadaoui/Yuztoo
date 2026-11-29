// Promotions list with optimistic likes, keyed by viewer/merchant (W08).
import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../../auth/core/application/providers.dart' as auth_providers;
import '../../../auth/core/application/state/auth_state.dart'
    show Authenticated;
import '../../../promotions/application/providers.dart'
    show
        promotionEngagementKey,
        promotionEngagementMapProvider,
        promotionViewerIdFromAuth,
        togglePromotionLikeProvider;
import '../../../promotions/domain/entities/promotion.dart';
import '../../../promotions/domain/entities/promotion_engagement.dart';
import '../../../storefront/presentation/widgets/storefront_colors.dart';

/// Promotions list shown in the Accueil tab.
class StorePromotionsList extends ConsumerStatefulWidget {
  const StorePromotionsList({
    super.key,
    required this.promotions,
    required this.onPromoTap,
  });
  final List<Promotion> promotions;
  final void Function(Promotion) onPromoTap;

  @override
  ConsumerState<StorePromotionsList> createState() =>
      _StorePromotionsListState();
}

class _StorePromotionsListState extends ConsumerState<StorePromotionsList> {
  /// Optimistic overlay until Firestore confirms (or we revert on failure).
  final Map<String, PromotionEngagement> _optimistic = {};
  final Set<String> _pending = {};

  String get _engagementKey {
    final promotions = widget.promotions;
    if (promotions.isEmpty) return '';
    final merchantId = promotions.first.merchantId;
    final auth = ref.read(auth_providers.authStateProvider);
    final viewerId = promotionViewerIdFromAuth(auth);
    return promotionEngagementKey(
      merchantId: merchantId,
      promotionIds: promotions.map((p) => p.id).toList(),
      viewerId: viewerId,
    );
  }

  PromotionEngagement _resolved(
    String promoId,
    Map<String, PromotionEngagement> live,
  ) =>
      _optimistic[promoId] ??
      live[promoId] ??
      PromotionEngagement(promotionId: promoId);

  Future<void> _onToggleLike({
    required String merchantId,
    required String viewerId,
    required String promotionId,
    required PromotionEngagement current,
  }) async {
    if (_pending.contains(promotionId)) return;
    final nextLiked = !current.likedByMe;
    setState(() {
      _pending.add(promotionId);
      _optimistic[promotionId] = current.copyWith(
        likedByMe: nextLiked,
        likesCount:
            (current.likesCount + (nextLiked ? 1 : -1)).clamp(0, 1 << 30),
      );
    });

    final liked = await ref.read(togglePromotionLikeProvider)(
      merchantId: merchantId,
      viewerId: viewerId,
      promotionId: promotionId,
    );

    if (!mounted) return;
    if (liked == null) {
      setState(() {
        _pending.remove(promotionId);
        _optimistic.remove(promotionId);
      });
      return;
    }

    setState(() {
      _pending.remove(promotionId);
      _optimistic[promotionId] = PromotionEngagement(
        promotionId: promotionId,
        likesCount: _optimistic[promotionId]?.likesCount ?? current.likesCount,
        likedByMe: liked,
      );
    });
    ref.invalidate(promotionEngagementMapProvider(_engagementKey));
  }

  @override
  Widget build(BuildContext context) {
    final promotions = widget.promotions;
    if (promotions.isEmpty) {
      return Padding(
        padding: const EdgeInsets.symmetric(horizontal: 24),
        child: Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: StorefrontColors.cardLight,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: const Color(0xFFE8E0D0)),
          ),
          child: Row(
            children: [
              const Icon(Icons.local_offer_outlined,
                  color: StorefrontColors.textSecondary, size: 20),
              const SizedBox(width: 10),
              Text(
                'Aucune promotion pour le moment',
                style: GoogleFonts.outfit(
                  fontSize: 13,
                  color: StorefrontColors.textSecondary,
                ),
              ),
            ],
          ),
        ),
      );
    }

    final merchantId = promotions.first.merchantId;
    final auth = ref.watch(auth_providers.authStateProvider);
    final viewerId = promotionViewerIdFromAuth(auth);
    final canLike = auth is Authenticated &&
        viewerId != null &&
        viewerId.isNotEmpty &&
        viewerId != merchantId;
    final engagementAsync = ref.watch(
      promotionEngagementMapProvider(
        promotionEngagementKey(
          merchantId: merchantId,
          promotionIds: promotions.map((p) => p.id).toList(),
          viewerId: viewerId,
        ),
      ),
    );
    final live = engagementAsync.valueOrNull ?? const {};

    // Drop optimistic rows once live data matches (server confirmed).
    if (_optimistic.isNotEmpty) {
      final stale = <String>[];
      for (final e in _optimistic.entries) {
        final server = live[e.key];
        if (server != null &&
            server.likedByMe == e.value.likedByMe &&
            !_pending.contains(e.key)) {
          stale.add(e.key);
        }
      }
      if (stale.isNotEmpty) {
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (!mounted) return;
          setState(() {
            for (final id in stale) {
              _optimistic.remove(id);
            }
          });
        });
      }
    }

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 24),
      child: Column(
        children: promotions.map((promo) {
          final now = DateTime.now();
          final isExpired = !promo.dateTo.isAfter(now);
          final daysLeft =
              isExpired ? 0 : promo.dateTo.difference(now).inDays + 1;

          final validText = isExpired
              ? 'Expirée'
              : daysLeft == 1
                  ? 'Expire demain'
                  : 'Valide $daysLeft jours';
          final eng = _resolved(promo.id, live);
          final likes = eng.likesCount;
          final likedByMe = eng.likedByMe;

          return Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: Container(
              decoration: BoxDecoration(
                color: StorefrontColors.cardLight,
                border: Border.all(
                  color: isExpired
                      ? const Color(0xFFE8E0D0)
                      : StorefrontColors.primaryGold.withValues(alpha: 0.35),
                ),
                borderRadius: BorderRadius.circular(14),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.04),
                    blurRadius: 8,
                    offset: const Offset(0, 2),
                  ),
                ],
              ),
              child: Material(
                color: Colors.transparent,
                borderRadius: BorderRadius.circular(14),
                child: InkWell(
                  borderRadius: BorderRadius.circular(14),
                  onTap: isExpired ? null : () => widget.onPromoTap(promo),
                  child: Padding(
                    padding: const EdgeInsets.all(14),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Container(
                          width: 44,
                          height: 44,
                          decoration: BoxDecoration(
                            color: isExpired
                                ? const Color(0xFFEEEEEE)
                                : StorefrontColors.primaryGold
                                    .withValues(alpha: 0.12),
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Icon(
                            Icons.local_offer_rounded,
                            color: isExpired
                                ? StorefrontColors.textSecondary
                                : StorefrontColors.primaryGold,
                            size: 22,
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                promo.title,
                                style: GoogleFonts.outfit(
                                  fontSize: 14,
                                  fontWeight: FontWeight.w700,
                                  color: isExpired
                                      ? StorefrontColors.textSecondary
                                      : StorefrontColors.textPrimary,
                                ),
                              ),
                              const SizedBox(height: 3),
                              Text(
                                promo.subtitle,
                                style: GoogleFonts.outfit(
                                  fontSize: 13,
                                  color: StorefrontColors.textSecondary,
                                  height: 1.4,
                                ),
                                maxLines: 3,
                                overflow: TextOverflow.ellipsis,
                              ),
                              const SizedBox(height: 8),
                              Row(
                                children: [
                                  Container(
                                    padding: const EdgeInsets.symmetric(
                                        horizontal: 8, vertical: 3),
                                    decoration: BoxDecoration(
                                      color: isExpired
                                          ? const Color(0xFFEEEEEE)
                                          : StorefrontColors.primaryGold
                                              .withValues(alpha: 0.12),
                                      borderRadius: BorderRadius.circular(6),
                                    ),
                                    child: Text(
                                      validText,
                                      style: GoogleFonts.outfit(
                                        fontSize: 11,
                                        fontWeight: FontWeight.w600,
                                        color: isExpired
                                            ? StorefrontColors.textSecondary
                                            : StorefrontColors.primaryGold,
                                      ),
                                    ),
                                  ),
                                  const SizedBox(width: 10),
                                  Icon(
                                    likedByMe
                                        ? Icons.favorite_rounded
                                        : Icons.favorite_border_rounded,
                                    size: 14,
                                    color: likedByMe
                                        ? const Color(0xFFFF5A7A)
                                        : StorefrontColors.textSecondary,
                                  ),
                                  const SizedBox(width: 4),
                                  Text(
                                    '$likes',
                                    style: GoogleFonts.outfit(
                                      fontSize: 11,
                                      fontWeight: FontWeight.w600,
                                      color: StorefrontColors.textSecondary,
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                        if (!isExpired && canLike)
                          IconButton(
                            tooltip: likedByMe ? 'Retirer le like' : 'Liker',
                            onPressed: _pending.contains(promo.id)
                                ? null
                                : () => _onToggleLike(
                                      merchantId: merchantId,
                                      viewerId: viewerId,
                                      promotionId: promo.id,
                                      current: eng,
                                    ),
                            icon: Icon(
                              likedByMe
                                  ? Icons.favorite_rounded
                                  : Icons.favorite_border_rounded,
                              color: likedByMe
                                  ? const Color(0xFFFF5A7A)
                                  : StorefrontColors.primaryGold,
                            ),
                          )
                        else if (!isExpired)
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
          );
        }).toList(),
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// Bottom sheet — record a loyalty passage
// ─────────────────────────────────────────────────────────────────────────────
