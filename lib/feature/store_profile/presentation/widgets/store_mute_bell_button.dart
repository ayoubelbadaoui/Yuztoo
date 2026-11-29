// Storefront mute bell (follower notification mute), W08 step 2.

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../storefront/presentation/widgets/storefront_colors.dart';


import '../../application/providers.dart';

class StoreMuteBellButton extends ConsumerWidget {
  const StoreMuteBellButton(
      {super.key, required this.userId, required this.merchantId});

  final String userId;
  final String merchantId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final muteAsync = ref.watch(
        merchantMuteStateProvider((userId: userId, merchantId: merchantId)));
    final isMuted = muteAsync.valueOrNull ?? false;

    return InkWell(
      onTap: () async {
        final setMute = ref.read(setMuteStateProvider);
        await setMute(userId, merchantId, muted: !isMuted);
        ref.invalidate(merchantMuteStateProvider(
            (userId: userId, merchantId: merchantId)));
        if (context.mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(isMuted
                  ? 'Notifications réactivées'
                  : 'Notifications désactivées pour ce commerce'),
              behavior: SnackBarBehavior.floating,
              backgroundColor: isMuted
                  ? StorefrontColors.primaryGold
                  : StorefrontColors.navyDark,
            ),
          );
        }
      },
      borderRadius: BorderRadius.circular(14),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        width: 48,
        height: 48,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: StorefrontColors.primaryGold, width: 1.5),
          color: isMuted
              ? StorefrontColors.primaryGold.withValues(alpha: 0.12)
              : Colors.transparent,
        ),
        child: Icon(
          isMuted
              ? Icons.notifications_off_outlined
              : Icons.notifications_outlined,
          color: StorefrontColors.primaryGold,
          size: 20,
        ),
      ),
    );
  }
}

// ─── URL launch helpers ────────────────────────────────────────────────────
