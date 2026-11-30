// Promotion detail sheet (W08 step 5).

import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../../../core/shared/widgets/adaptive_image.dart';
import '../../../promotions/domain/entities/promotion.dart';
import '../../../storefront/presentation/widgets/storefront_colors.dart';

/// Opens the read-only promotion detail sheet. Recording the view is the
/// caller's job (the page does it before calling).
void showStorePromotionDetail(BuildContext context, Promotion promo) {
  String fmt(DateTime d) =>
      '${d.day.toString().padLeft(2, '0')}/${d.month.toString().padLeft(2, '0')}/${d.year}';

  showModalBottomSheet(
    context: context,
    backgroundColor: Colors.transparent,
    isScrollControlled: true,
    builder: (sheetCtx) => Container(
      margin: const EdgeInsets.only(top: 80),
      decoration: const BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      child: SingleChildScrollView(
        // Keep the last action above Android's navigation bar.
        padding: EdgeInsets.only(bottom: MediaQuery.paddingOf(sheetCtx).bottom),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            // Handle
            Padding(
              padding: const EdgeInsets.only(top: 12),
              child: Container(
                width: 36,
                height: 4,
                decoration: BoxDecoration(
                  color: const Color(0xFFE0D8CC),
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ),

            // Promo image (if available)
            if (promo.imageUrl != null && promo.imageUrl!.isNotEmpty)
              ClipRRect(
                borderRadius: const BorderRadius.only(
                  topLeft: Radius.circular(20),
                  topRight: Radius.circular(20),
                ),
                child: AdaptiveImage(
                  image: NetworkImage(promo.imageUrl!),
                  maxHeight: MediaQuery.sizeOf(context).height * 0.4,
                  backgroundColor: StorefrontColors.creamLight,
                  errorBuilder: (_, __, ___) => const SizedBox(height: 8),
                ),
              )
            else
              const SizedBox(height: 8),

            const SizedBox(height: 16),

            // Icon + title
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 24),
              child: Row(
                children: [
                  Container(
                    width: 48,
                    height: 48,
                    decoration: BoxDecoration(
                      color:
                          StorefrontColors.primaryGold.withValues(alpha: 0.12),
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: const Icon(
                      Icons.local_offer_rounded,
                      color: StorefrontColors.primaryGold,
                      size: 24,
                    ),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          promo.title,
                          style: GoogleFonts.outfit(
                            fontSize: 17,
                            fontWeight: FontWeight.w700,
                            color: StorefrontColors.textPrimary,
                          ),
                        ),
                        const SizedBox(height: 3),
                        Text(
                          promo.subtitle,
                          style: GoogleFonts.outfit(
                            fontSize: 13,
                            color: StorefrontColors.textSecondary,
                            height: 1.3,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),
            const Divider(height: 1, color: StorefrontColors.creamLight),
            const SizedBox(height: 14),

            // Validity dates
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 24),
              child: Row(
                children: [
                  const Icon(Icons.calendar_today_outlined,
                      size: 14, color: StorefrontColors.primaryGold),
                  const SizedBox(width: 8),
                  Text(
                    'Du ${fmt(promo.dateFrom)} au ${fmt(promo.dateTo)}',
                    style: GoogleFonts.outfit(
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                      color: StorefrontColors.textPrimary,
                    ),
                  ),
                ],
              ),
            ),

            // View count
            if (promo.viewCount > 0) ...[
              const SizedBox(height: 10),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 24),
                child: Row(
                  children: [
                    Icon(Icons.visibility_outlined,
                        size: 14,
                        color: StorefrontColors.primaryGold
                            .withValues(alpha: 0.7)),
                    const SizedBox(width: 8),
                    Text(
                      '${promo.viewCount} vue${promo.viewCount > 1 ? 's' : ''}',
                      style: GoogleFonts.outfit(
                        fontSize: 13,
                        color: StorefrontColors.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
            ],

            const SizedBox(height: 22),
            // Close CTA
            Padding(
              padding: EdgeInsets.fromLTRB(
                  24, 0, 24, MediaQuery.of(context).padding.bottom + 20),
              child: GestureDetector(
                onTap: () => Navigator.of(context).pop(),
                child: Container(
                  width: double.infinity,
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  decoration: BoxDecoration(
                    color: StorefrontColors.navyDark,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Center(
                    child: Text(
                      'Fermer',
                      style: GoogleFonts.outfit(
                        fontSize: 14,
                        fontWeight: FontWeight.w700,
                        color: Colors.white,
                      ),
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
