// Storefront safety menu (block / report) and report sheet, W08 step 2.
import 'dart:async';

import 'package:flutter/material.dart';

import '../../../../core/domain/core/result.dart';
import '../../../profile/domain/repositories/user_safety_repository.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../../storefront/presentation/widgets/storefront_colors.dart';


import '../../application/providers.dart';

/// Round dark button mirroring the back-arrow button on the opposite
/// banner edge. The vertical 3-dot icon signals "more actions" without
/// committing visual real-estate to either action label.
/// Bottom sheet listing the safety actions for a storefront. The labels
/// adapt to whether the user has already blocked the merchant —
/// "Bloquer" / "Débloquer" — so the sheet is always actionable.
class StoreSafetyMenuSheet extends StatelessWidget {
  const StoreSafetyMenuSheet({
    super.key,
    required this.merchantName,
    required this.isBlocked,
    required this.onToggleBlock,
    required this.onReport,
  });

  final String merchantName;
  final bool isBlocked;
  final VoidCallback onToggleBlock;
  final VoidCallback onReport;

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 14, 20, 24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Center(
              child: Container(
                width: 36,
                height: 4,
                margin: const EdgeInsets.only(bottom: 14),
                decoration: BoxDecoration(
                  color: StorefrontColors.textSecondary.withValues(alpha: 0.3),
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ),
            Text(
              merchantName,
              textAlign: TextAlign.center,
              style: GoogleFonts.outfit(
                fontSize: 14,
                fontWeight: FontWeight.w700,
                color: StorefrontColors.textPrimary,
              ),
            ),
            const SizedBox(height: 14),
            _SafetyMenuRow(
              icon: isBlocked
                  ? Icons.notifications_active_outlined
                  : Icons.block_rounded,
              label:
                  isBlocked ? 'Débloquer ce commerce' : 'Bloquer ce commerce',
              destructive: !isBlocked,
              onTap: onToggleBlock,
            ),
            const SizedBox(height: 8),
            _SafetyMenuRow(
              icon: Icons.flag_outlined,
              label: 'Signaler',
              destructive: false,
              onTap: onReport,
            ),
            const SizedBox(height: 12),
            TextButton(
              onPressed: () => Navigator.of(context).pop(),
              child: Text(
                'Annuler',
                style: GoogleFonts.outfit(
                  color: StorefrontColors.textSecondary,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _SafetyMenuRow extends StatelessWidget {
  const _SafetyMenuRow({
    required this.icon,
    required this.label,
    required this.destructive,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final bool destructive;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final color = destructive ? Colors.redAccent : StorefrontColors.textPrimary;
    return InkWell(
      borderRadius: BorderRadius.circular(12),
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: StorefrontColors.textSecondary.withValues(alpha: 0.18),
          ),
        ),
        child: Row(
          children: [
            Icon(icon, color: color, size: 20),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                label,
                style: GoogleFonts.outfit(
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                  color: color,
                ),
              ),
            ),
            const Icon(
              Icons.chevron_right_rounded,
              color: StorefrontColors.textSecondary,
              size: 20,
            ),
          ],
        ),
      ),
    );
  }
}

/// Full report flow rendered as an inline sheet rather than a separate
/// screen so the user never loses the storefront context. Reasons match
/// the Firestore-rules allowlist (snake_case wire form via
/// [ReportReason.wire]); the optional message is capped at 500 chars
/// client-side AND server-side.
class StoreReportSheet extends StatefulWidget {
  const StoreReportSheet({
    super.key,
    required this.onSubmit,
    this.reasons = ReportReason.values,
  });

  /// Sends the report; a Left keeps the sheet open with its message.
  final Future<Result<Unit>> Function(ReportReason reason, String message)
      onSubmit;
  final List<ReportReason> reasons;

  @override
  State<StoreReportSheet> createState() => _StoreReportSheetState();
}

class _StoreReportSheetState extends State<StoreReportSheet> {
  ReportReason? _reason;
  final TextEditingController _msg = TextEditingController();
  bool _busy = false;

  @override
  void dispose() {
    _msg.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (_busy) return;
    final reason = _reason;
    if (reason == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Choisissez un motif.')),
      );
      return;
    }
    setState(() => _busy = true);
    final result = await widget.onSubmit(reason, _msg.text);
    if (!mounted) return;
    setState(() => _busy = false);
    result.fold(
      (failure) => ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(failure.message)),
      ),
      (_) {
        Navigator.of(context).pop();
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Signalement envoyé. Notre équipe va l\'examiner.'),
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(24, 16, 24, 24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Center(
              child: Container(
                width: 36,
                height: 4,
                margin: const EdgeInsets.only(bottom: 16),
                decoration: BoxDecoration(
                  color: StorefrontColors.textSecondary.withValues(alpha: 0.3),
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ),
            Text(
              'Signaler ce commerce',
              textAlign: TextAlign.center,
              style: GoogleFonts.outfit(
                fontSize: 17,
                fontWeight: FontWeight.w700,
                color: StorefrontColors.textPrimary,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              'Votre signalement est confidentiel. L\'équipe Yuztoo le '
              'traite sous 48h.',
              textAlign: TextAlign.center,
              style: GoogleFonts.outfit(
                fontSize: 12,
                color: StorefrontColors.textSecondary,
                height: 1.4,
              ),
            ),
            const SizedBox(height: 18),
            for (final r in widget.reasons)
              _ReportReasonTile(
                label: r.label,
                selected: _reason == r,
                onTap: () => setState(() => _reason = r),
              ),
            const SizedBox(height: 14),
            TextField(
              controller: _msg,
              maxLines: 3,
              maxLength: 500,
              decoration: InputDecoration(
                hintText: 'Détails (facultatif — 500 caractères max)',
                hintStyle: GoogleFonts.outfit(
                  color: StorefrontColors.textSecondary,
                  fontSize: 13,
                ),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
                focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: const BorderSide(
                    color: StorefrontColors.primaryGold,
                    width: 1.4,
                  ),
                ),
              ),
            ),
            const SizedBox(height: 12),
            FilledButton(
              onPressed: _busy ? null : _submit,
              style: FilledButton.styleFrom(
                backgroundColor: StorefrontColors.primaryGold,
                foregroundColor: StorefrontColors.navyDark,
                padding: const EdgeInsets.symmetric(vertical: 14),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
              ),
              child: _busy
                  ? const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: StorefrontColors.navyDark,
                      ),
                    )
                  : Text(
                      'Envoyer le signalement',
                      style: GoogleFonts.outfit(
                        fontSize: 14,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ReportReasonTile extends StatelessWidget {
  const _ReportReasonTile({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(12),
            color: selected
                ? StorefrontColors.primaryGold.withValues(alpha: 0.12)
                : Colors.transparent,
            border: Border.all(
              color: selected
                  ? StorefrontColors.primaryGold
                  : StorefrontColors.textSecondary.withValues(alpha: 0.25),
              width: selected ? 1.4 : 1,
            ),
          ),
          child: Row(
            children: [
              Icon(
                selected
                    ? Icons.radio_button_checked_rounded
                    : Icons.radio_button_unchecked_rounded,
                color: selected
                    ? StorefrontColors.primaryGold
                    : StorefrontColors.textSecondary,
                size: 18,
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  label,
                  style: GoogleFonts.outfit(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    color: StorefrontColors.textPrimary,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
