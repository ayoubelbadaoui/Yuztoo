import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../../core/application/precache_network_images.dart';
import '../../../core/debug/nfc_debug_flags.dart';
import '../../auth/core/application/providers.dart' show authStateProvider;
import '../../auth/core/application/state/auth_state.dart' show Authenticated;
import '../../merchant/domain/entities/merchant.dart';
import '../../merchant/application/providers.dart' as merchant_providers;
import '../../promotions/application/providers.dart'
    show recordPromoViewsProvider;
import '../../promotions/domain/entities/promotion.dart';
import '../../storefront/presentation/widgets/storefront_colors.dart';
import '../application/providers.dart';
import '../application/store_profile_actions.dart';
import '../application/store_safety_actions.dart';

import 'widgets/store_profile_top_bar.dart';
import 'widgets/store_profile_status.dart';
import 'widgets/store_safety_sheet.dart';
import 'widgets/follow_passage_coachmark.dart';
import 'widgets/store_profile_sheets.dart';
import 'widgets/store_promotion_detail.dart';
import 'widgets/store_profile_body.dart';

// ── Skeleton loading screen ────────────────────────────────────────────────────

class _StoreProfileSkeleton extends StatefulWidget {
  const _StoreProfileSkeleton({this.onBack});

  /// Optional so a slow load / hung query never traps the user without Retour.
  final VoidCallback? onBack;

  @override
  State<_StoreProfileSkeleton> createState() => _StoreProfileSkeletonState();
}

class _StoreProfileSkeletonState extends State<_StoreProfileSkeleton>
    with SingleTickerProviderStateMixin {
  late AnimationController _ctrl;
  late Animation<double> _anim;

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 950),
    )..repeat(reverse: true);
    _anim = Tween<double>(begin: 0.4, end: 0.85).animate(
      CurvedAnimation(parent: _ctrl, curve: Curves.easeInOut),
    );
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  Widget _shimmer(double w, double h, {double radius = 8}) {
    return AnimatedBuilder(
      animation: _anim,
      builder: (_, __) => Opacity(
        opacity: _anim.value,
        child: Container(
          width: w,
          height: h,
          decoration: BoxDecoration(
            color: const Color(0xFFE8E0D0),
            borderRadius: BorderRadius.circular(radius),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final top = MediaQuery.of(context).padding.top;
    return Stack(
      children: [
        SingleChildScrollView(
          physics: const NeverScrollableScrollPhysics(),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Banner placeholder
              AnimatedBuilder(
                animation: _anim,
                builder: (_, __) => Opacity(
                  opacity: _anim.value,
                  child: Container(
                    height: 180 + top + StoreProfileTopBar.contentHeight,
                    color: const Color(0xFFE8E0D0),
                  ),
                ),
              ),
              const SizedBox(height: 56),
              // Name + hearts
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 24),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        _shimmer(160, 22, radius: 6),
                        const Spacer(),
                        _shimmer(72, 22, radius: 6),
                      ],
                    ),
                    const SizedBox(height: 10),
                    _shimmer(100, 14, radius: 6),
                    const SizedBox(height: 12),
                    _shimmer(80, 26, radius: 13),
                    const SizedBox(height: 20),
                    _shimmer(double.infinity, 52, radius: 14),
                    const SizedBox(height: 16),
                    _shimmer(double.infinity, 46, radius: 14),
                  ],
                ),
              ),
              const SizedBox(height: 28),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 24),
                child: _shimmer(double.infinity, 14, radius: 6),
              ),
              const SizedBox(height: 20),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 24),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _shimmer(80, 11, radius: 4),
                    const SizedBox(height: 10),
                    _shimmer(180, 16, radius: 6),
                    const SizedBox(height: 16),
                    _shimmer(80, 11, radius: 4),
                    const SizedBox(height: 10),
                    _shimmer(220, 16, radius: 6),
                  ],
                ),
              ),
            ],
          ),
        ),
        if (widget.onBack != null)
          Positioned(
            top: 0,
            left: 0,
            right: 0,
            child: StoreProfileTopBar(
              title: 'Commerce',
              onBack: widget.onBack!,
            ),
          ),
      ],
    );
  }
}

/// Client-facing store profile. Light Vitrine-style (cream background, same banner/logo layout as merchant storefront).
class StoreProfileScreen extends ConsumerStatefulWidget {
  const StoreProfileScreen({
    super.key,
    required this.onBack,
    this.onNotifications,
    this.onMessage,
    this.onReserve,
    this.onRequestLogin,
  });

  static String get path => '/store-profile';

  final VoidCallback onBack;
  final VoidCallback? onNotifications;
  final VoidCallback? onMessage;
  final VoidCallback? onReserve;

  /// Called when a guest tries a loyalty or follow action that requires sign-in.
  final VoidCallback? onRequestLogin;

  @override
  ConsumerState<StoreProfileScreen> createState() => _StoreProfileScreenState();
}

class _StoreProfileScreenState extends ConsumerState<StoreProfileScreen> {
  String _activeTab = 'accueil';
  bool _isFollowToggling = false;
  String? _optimisticHeartMerchantId;
  int? _optimisticHeartLevel;
  int _heartSaveToken = 0;
  String? _lastViewedKey;

  /// Prevents re-firing the QR/NFC arrival funnel on rebuild within one visit.
  bool _scanArrivalHandled = false;

  /// Prevents re-opening the promotion detail sheet on rebuild after a
  /// notification-tap deep-link is consumed.
  bool _promotionDeepLinkHandled = false;

  /// Avoids showing the welcome-gift modal twice (follow-then-passage).
  String? _welcomeShownForMerchantId;

  /// Local ±1 adjustment to [publicFollowersCount] right after follow/unfollow
  /// so the pill updates before Cloud Functions / provider refresh settle.
  int _followersCountDelta = 0;

  /// Anchors the "Suivre ce commerce" CTA so the scan coachmark can spotlight
  /// the real button instead of a duplicate (see [_showFollowPassageCoachmark]).
  final GlobalKey _followCtaKey = GlobalKey();

  /// Live coachmark overlay; removed on dismiss / follow / dispose.
  OverlayEntry? _followCoachmarkEntry;

  /// "viewerUid::merchantId" of the last (viewer, merchant) pair for which
  /// we have already fired a profile-view record. Prevents re-firing on
  /// every rebuild of the same screen instance — the repo is also
  /// idempotent server-side (1 doc per viewer/UTC day), but this avoids
  /// even the no-op network round-trip on each frame.
  String? _profileViewRecordedFor;

  final ScrollController _scrollController = ScrollController();

  /// The shell keys this screen by ScreenId, so one State is reused when a
  /// notification / scan / link opens another merchant. Everything tied to
  /// the previous merchant visit is reset here (W08: deep links and scans for
  /// the next merchant were ignored, and its local follower ±1 leaked).
  void _resetForMerchantChange() {
    _removeFollowCoachmark();
    setState(() {
      _activeTab = 'accueil';
      _scanArrivalHandled = false;
      _promotionDeepLinkHandled = false;
      _followersCountDelta = 0;
      _optimisticHeartMerchantId = null;
      _optimisticHeartLevel = null;
      _heartSaveToken++; // in-flight heart saves now belong to another visit
    });
    if (_scrollController.hasClients) _scrollController.jumpTo(0);
  }

  @override
  void dispose() {
    _removeFollowCoachmark();
    _scrollController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    ref.listen<String?>(selectedStoreMerchantIdProvider, (prev, next) {
      if (prev != next) _resetForMerchantChange();
    });
    final pageAsync = ref.watch(storeProfilePageDataProvider);

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: storeProfileOverlayStyle,
      child: Scaffold(
        backgroundColor: StorefrontColors.backgroundLight,
        body: pageAsync.when(
          data: (data) {
            final merchant = data.merchant;
            if (merchant == null) {
              return StoreProfileErrorBack(
                onBack: widget.onBack,
                onRetry: () => ref.invalidate(storeProfilePageDataProvider),
              );
            }
            final ownerAsync =
                ref.watch(merchant_providers.currentMerchantForOwnerProvider);
            final isOwnerPreview = ownerAsync.valueOrNull?.id == merchant.id;
            // Guard: inactive merchants must not show a full storefront to
            // clients who arrive via QR / deep link / saved follows.
            // Discovery already hides them; this closes the direct-ID path.
            // Merchants previewing their own vitrine (Aperçu) always see it.
            if (merchant.status != 'active') {
              if (ownerAsync.isLoading) {
                return _StoreProfileSkeleton(onBack: widget.onBack);
              }
              if (!isOwnerPreview) {
                final followedIds = ref
                        .watch(followedMerchantIdsForCurrentUserProvider)
                        .valueOrNull ??
                    const <String>[];
                final isFollowing = followedIds.contains(merchant.id);
                return StoreProfileOffline(
                  onBack: widget.onBack,
                  merchantName: merchant.displayName?.isNotEmpty == true
                      ? merchant.displayName!
                      : merchant.name,
                  isFollowing: isFollowing,
                  isUnfollowBusy: _isFollowToggling,
                  onUnfollow: isFollowing
                      ? () => _handleFollowToggle(
                            context: context,
                            merchant: merchant,
                            currentlyFollowing: true,
                          )
                      : null,
                );
              }
            }
            WidgetsBinding.instance.addPostFrameCallback((_) {
              if (!context.mounted) return;
              precacheHttpImages(context, [
                merchant.bannerUrl,
                merchant.logoUrl,
                ...?merchant.newsImageUrls,
              ]);
              _recordProfileViewIfNeeded(merchant.id);
            });
            return _buildContent(
              context,
              merchant,
              data.promotions,
              showOfflinePreviewBanner:
                  merchant.status != 'active' && isOwnerPreview,
            );
          },
          loading: () => _StoreProfileSkeleton(onBack: widget.onBack),
          error: (_, __) => StoreProfileErrorBack(
            onBack: widget.onBack,
            onRetry: () => ref.invalidate(storeProfilePageDataProvider),
          ),
        ),
      ),
    );
  }

  void _onTabChanged(String tab) {
    setState(() => _activeTab = tab);
  }

  void _setFollowToggling(bool value) {
    setState(() => _isFollowToggling = value);
  }

  /// Fire-and-forget profile-view recording. Called from the post-frame
  /// callback of [build] so it runs once per frame after the storefront
  /// is actually painted. Multiple guards keep the write footprint
  /// minimal and align with the user's expectation that "vues de profil"
  /// counts genuine inbound traffic:
  ///
  /// * skip when [merchantId] is empty,
  /// * skip anonymous / guest visitors (no Firestore auth → no rule
  ///   match anyway),
  /// * skip the merchant viewing their own preview (would inflate),
  /// * skip if we've already recorded this (viewer, merchant) pair for
  ///   the current screen instance — the repo is also day-idempotent,
  ///   but this avoids even the no-op round-trip on every rebuild.
  void _recordProfileViewIfNeeded(String merchantId) {
    if (merchantId.isEmpty) return;
    final viewerId = ref.read(currentUserIdProvider);
    if (viewerId == null || viewerId.isEmpty) return;
    if (viewerId == merchantId) return;
    final key = '$viewerId::$merchantId';
    if (_profileViewRecordedFor == key) return;
    _profileViewRecordedFor = key;
    unawaited(ref
        .read(storeProfileActionsProvider)
        .recordView(viewerId: viewerId, merchantId: merchantId));
  }

  /// Single source of truth for the follow / unfollow toggle. Used by both
  /// the top "Suivre" CTA AND the discreet bottom "Ne plus suivre" link, so
  /// the auth-gate, snackbar, and undo flow stay identical regardless of
  /// which entry point the user tapped.
  Future<void> _handleFollowToggle({
    required BuildContext context,
    required Merchant merchant,
    required bool currentlyFollowing,
  }) async {
    final userId = ref.read(currentUserIdProvider);
    final merchantId = merchant.id;
    if (userId == null) {
      final merchantName = merchant.displayName?.isNotEmpty == true
          ? merchant.displayName!
          : merchant.name;
      _showAuthGateSheet(
        context,
        merchant,
        message:
            'Connectez-vous pour suivre $merchantName et rester informé de ses actualités et promotions.',
      );
      return;
    }
    _setFollowToggling(true);
    final actions = ref.read(storeProfileActionsProvider);
    final result = await actions.follow(
      viewerId: userId,
      merchantId: merchantId,
      currentlyFollowing: currentlyFollowing,
    );
    if (!context.mounted) return;
    _setFollowToggling(false);
    if (result is FollowFailed) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Échec de la sauvegarde'),
          behavior: SnackBarBehavior.floating,
        ),
      );
      return;
    }
    setState(() {
      _followersCountDelta += currentlyFollowing ? -1 : 1;
    });
    if (!context.mounted) return;

    // Fresh follow → welcome gift only. Following must NEVER validate a
    // loyalty passage (that is a separate action: scan / NFC / BLE / request).
    // The scan funnel uses [_afterScanFollowSuccess] for the same welcome
    // sheet without auto-passage either.
    if (!currentlyFollowing) {
      unawaited(_showWelcomeGiftAfterFollow(context, merchant));
    }
    // `currentlyFollowing` is the state BEFORE the toggle, so when it was
    // true we just unfollowed. Offer a 5-second undo on the unfollow path —
    // fat-finger taps are the most common support ticket on this button
    // and a re-follow round-trip is otherwise friction-heavy (it also
    // re-fires the welcome bon flow on some merchants).
    final messenger = ScaffoldMessenger.of(context);
    messenger.hideCurrentSnackBar();
    messenger.showSnackBar(
      SnackBar(
        duration: currentlyFollowing
            ? const Duration(seconds: 5)
            : const Duration(seconds: 2),
        content: Text(
          currentlyFollowing
              ? 'Commerce retiré de votre carnet'
              : 'Commerce ajouté à votre carnet ✓',
        ),
        behavior: SnackBarBehavior.floating,
        backgroundColor: StorefrontColors.primaryGold,
        action: currentlyFollowing
            ? SnackBarAction(
                label: 'Annuler',
                textColor: StorefrontColors.navyDark,
                onPressed: () async {
                  if (!context.mounted) return;
                  _setFollowToggling(true);
                  final undo = await actions.follow(
                    viewerId: userId,
                    merchantId: merchantId,
                    // Currently NOT following (we just unfollowed), so re-follow.
                    currentlyFollowing: false,
                  );
                  if (!context.mounted) return;
                  _setFollowToggling(false);
                  if (undo is FollowChanged) {
                    setState(() => _followersCountDelta += 1);
                  }
                },
              )
            : null,
      ),
    );
  }

  Future<void> _setHeartLevel(
    BuildContext context, {
    required String? userId,
    required String merchantId,
    required int level,
  }) async {
    if (userId == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: const Text('Connectez-vous pour enregistrer vos favoris'),
          behavior: SnackBarBehavior.floating,
          action: SnackBarAction(
            label: 'Se connecter',
            textColor: StorefrontColors.primaryGold,
            onPressed: () => widget.onRequestLogin?.call(),
          ),
        ),
      );
      return;
    }
    HapticFeedback.selectionClick();
    final token = ++_heartSaveToken;
    setState(() {
      _optimisticHeartMerchantId = merchantId;
      _optimisticHeartLevel = level.clamp(0, 3);
    });
    final actions = ref.read(storeProfileActionsProvider);
    final heartResult = await actions.setHeart(
      viewerId: userId,
      merchantId: merchantId,
      level: level,
    );
    // Latest heart save wins: an older completion never touches the UI.
    if (token != _heartSaveToken) return;
    if (!context.mounted) return;
    if (heartResult is HeartFailed) {
      setState(() {
        _optimisticHeartMerchantId = null;
        _optimisticHeartLevel = null;
      });
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Échec de la sauvegarde du favori'),
          behavior: SnackBarBehavior.floating,
        ),
      );
      return;
    }
    // A heart save may also create the follow: refresh lists and the
    // "X abonnés" pill. Keep UI instant and quiet (no success snackbar).
    actions.refreshAfterHeartSave(merchantId);
  }

  Widget _buildContent(
    BuildContext context,
    Merchant merchant,
    List<Promotion> promotions, {
    bool showOfflinePreviewBanner = false,
  }) {
    final userId = ref.watch(currentUserIdProvider);
    final followedIdsAsync =
        ref.watch(followedMerchantIdsForCurrentUserProvider);
    final heartLevelsAsync =
        ref.watch(followedMerchantHeartLevelsForCurrentUserProvider);
    final followersCountAsync =
        ref.watch(storeFollowersCountProvider(merchant.id));
    final viewedIdsAsync = ref.watch(viewedMerchantIdsForCurrentUserProvider);

    final isFollowListReady = followedIdsAsync.hasValue;
    final isFollowing =
        followedIdsAsync.valueOrNull?.contains(merchant.id) ?? false;
    final hasViewed =
        viewedIdsAsync.valueOrNull?.contains(merchant.id) ?? false;

    _markMerchantAsViewed(userId, merchant.id);
    _handleVitrineScanArrival(
      context: context,
      merchant: merchant,
      userId: userId,
      isFollowing: isFollowing,
      isFollowListReady: isFollowListReady,
    );
    _handlePromotionDeepLink(
      context: context,
      merchantId: merchant.id,
      promotions: promotions,
    );

    final baseHeartLevel = isFollowing
        ? (heartLevelsAsync.valueOrNull?[merchant.id] ?? 1)
        : (hasViewed ? 1 : 0);
    final heartLevel = _optimisticHeartMerchantId == merchant.id &&
            _optimisticHeartLevel != null
        ? _optimisticHeartLevel!
        : baseHeartLevel;

    final fetchedFollowersCount =
        followersCountAsync.valueOrNull ?? merchant.publicFollowersCount;
    // Optimistic ±1 while CF / provider catch up after a local toggle.
    // Never invent a floor of 1 merely because the viewer follows — that
    // made multi-follower counters look stuck at "1 abonné".
    final followersCount =
        (fetchedFollowersCount + _followersCountDelta).clamp(0, 1 << 30);

    return StoreProfileBody(
      merchant: merchant,
      promotions: promotions,
      userId: userId,
      isFollowing: isFollowing,
      heartLevel: heartLevel,
      followersCount: followersCount,
      welcomeBonClaimed: ref
              .watch(clientLoyaltyProgressForMerchantProvider(merchant.id))
              .valueOrNull
              ?.welcomeBonClaimed ??
          false,
      activeTab: _activeTab,
      isFollowToggling: _isFollowToggling,
      followCtaKey: _followCtaKey,
      scrollController: _scrollController,
      showOfflinePreviewBanner: showOfflinePreviewBanner,
      onBack: widget.onBack,
      onMore: userId != null && userId.isNotEmpty && userId != merchant.id
          ? () => _openSafetyMenu(context, merchant: merchant, userId: userId)
          : null,
      onRefresh: () => _refreshStoreProfile(merchant.id),
      onTabChanged: _onTabChanged,
      onHeartLevel: (level) => _setHeartLevel(
        context,
        userId: userId,
        merchantId: merchant.id,
        level: level,
      ),
      onFollowToggle: (currentlyFollowing) => _handleFollowToggle(
        context: context,
        merchant: merchant,
        currentlyFollowing: currentlyFollowing,
      ),
      onPromoTap: (promo) => _showPromoDetail(context, promo),
    );
  }

  /// Pull-to-refresh: reload page data and everything the storefront shows.
  Future<void> _refreshStoreProfile(String merchantId) async {
    HapticFeedback.mediumImpact();
    ref.invalidate(storeProfilePageDataProvider);
    ref.invalidate(followedMerchantIdsForCurrentUserProvider);
    ref.invalidate(followedMerchantHeartLevelsForCurrentUserProvider);
    ref.invalidate(storeFollowersCountProvider(merchantId));
    ref.invalidate(viewedMerchantIdsForCurrentUserProvider);
    ref.invalidate(clientLoyaltyProgressForMerchantProvider(merchantId));
    try {
      await ref.read(storeProfilePageDataProvider.future);
    } catch (_) {
      // Even if the refresh fails, we still hide the spinner.
      // Riverpod's error state will surface in the body.
    }
  }

  /// Bottom-sheet entry point for the per-storefront safety actions
  /// (block / report). Renders the actions live: if the user has already
  /// blocked this merchant, the first action becomes "Débloquer".
  void _openSafetyMenu(
    BuildContext context, {
    required Merchant merchant,
    required String userId,
  }) {
    final isBlockedAsync = ref.read(blockedMerchantIdsProvider).valueOrNull;
    final isBlocked =
        isBlockedAsync != null && isBlockedAsync.contains(merchant.id);
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: StorefrontColors.backgroundLight,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (sheetCtx) => StoreSafetyMenuSheet(
        merchantName: merchant.displayName?.isNotEmpty == true
            ? merchant.displayName!
            : merchant.name,
        isBlocked: isBlocked,
        onToggleBlock: () async {
          Navigator.of(sheetCtx).pop();
          if (isBlocked) {
            await _confirmAndUnblock(merchant: merchant, userId: userId);
          } else {
            await _confirmAndBlock(merchant: merchant, userId: userId);
          }
        },
        onReport: () {
          Navigator.of(sheetCtx).pop();
          _openReportSheet(merchant: merchant, userId: userId);
        },
      ),
    );
  }

  Future<void> _confirmAndBlock({
    required Merchant merchant,
    required String userId,
  }) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: StorefrontColors.backgroundLight,
        title: Text(
          'Bloquer ce commerce ?',
          style: GoogleFonts.outfit(
            fontWeight: FontWeight.w700,
            color: StorefrontColors.textPrimary,
          ),
        ),
        content: Text(
          'Vous ne recevrez plus aucune notification de ${merchant.displayName ?? merchant.name}, '
          'et il ne sera plus suggéré dans vos recommandations. '
          'Vous pouvez débloquer à tout moment depuis cette fiche.',
          style: GoogleFonts.outfit(
            color: StorefrontColors.textSecondary,
            height: 1.5,
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: Text(
              'Annuler',
              style: GoogleFonts.outfit(color: StorefrontColors.textSecondary),
            ),
          ),
          FilledButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            style: FilledButton.styleFrom(
              backgroundColor: Colors.redAccent,
              foregroundColor: Colors.white,
            ),
            child: Text(
              'Bloquer',
              style: GoogleFonts.outfit(fontWeight: FontWeight.w700),
            ),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;
    final result = await ref
        .read(storeSafetyActionsProvider)
        .block(viewerId: userId, merchantId: merchant.id);
    if (!mounted) return;
    result.fold(
      (failure) => ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(failure.message)),
      ),
      (_) {
        // Dropping the merchant from carnet & recommendations is the
        // strongest signal the user can give — pop back to the
        // previous shell rather than leaving them on a screen they
        // explicitly chose to silence.
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Commerce bloqué — vous ne recevrez plus rien.'),
          ),
        );
        widget.onBack();
      },
    );
  }

  Future<void> _confirmAndUnblock({
    required Merchant merchant,
    required String userId,
  }) async {
    final result = await ref
        .read(storeSafetyActionsProvider)
        .unblock(viewerId: userId, merchantId: merchant.id);
    if (!mounted) return;
    result.fold(
      (failure) => ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(failure.message)),
      ),
      (_) => ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Commerce débloqué.')),
      ),
    );
  }

  void _openReportSheet({
    required Merchant merchant,
    required String userId,
  }) {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: StorefrontColors.backgroundLight,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (sheetCtx) => Padding(
        padding:
            EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(sheetCtx).bottom),
        child: StoreReportSheet(
          onSubmit: (reason, message) =>
              ref.read(storeSafetyActionsProvider).report(
                    reporterUid: userId,
                    merchantId: merchant.id,
                    reason: reason,
                    message: message,
                  ),
        ),
      ),
    );
  }

  // ── Hearts row ─────────────────────────────────────────────────────────────

  // ── Welcome gift card (shown only to non-followers) ──────────────────────

  // ── Follow / Unfollow button ───────────────────────────────────────────────
  //
  // Top-of-vitrine action row. Two distinct visual states by design:
  //
  //   * Not following → big gold primary CTA "Suivre ce commerce". This is
  //     the single most important action on the storefront for visitors,
  //     so it stays full-width and prominent.
  //
  //   * Already following → NO unfollow button here. Only the mute bell.
  //     Unfollow has been demoted to a small text link rendered at the very
  //     bottom of the scroll content (see [_buildBottomUnfollowLink]) so
  //     it does not compete with the primary content nor scare the user
  //     into accidental taps. Direct response to the feedback "Le bouton
  //     ne plus suivre est trop gros et doit être tout en bas".

  // ── Bottom unfollow link ───────────────────────────────────────────────────
  //
  // Discreet text-only link rendered at the very bottom of the storefront
  // scroll. Only visible when the user is currently following AND signed in.
  //
  // Intentionally low-key (small font, secondary colour, no background or
  // border) so it cannot be tapped by accident and does not pull attention
  // away from the merchant's actualités, promos, and loyalty content. Keeps
  // the same toggle + 5s undo flow as before via [_handleFollowToggle].

  // ── Helpers ────────────────────────────────────────────────────────────────

  // (loyalty block removed — fidelité shown in dedicated Fidelité tab only)

  void _clearVitrineScanIntent() {
    ref.read(pendingVitrineScanIntentProvider.notifier).state =
        VitrineScanIntent.none;
  }

  bool _merchantLoyaltyActive(Merchant merchant) {
    if (!merchant.loyaltyEnabled) return false;
    final program = merchant.loyaltyProgram;
    if (program != null && !program.programEnabled) return false;
    return true;
  }

  void _showAuthGateSheet(
    BuildContext context,
    Merchant merchant, {
    String? message,
  }) =>
      showStoreAuthGateSheet(
        context,
        merchant,
        message: message,
        onRequestLogin: widget.onRequestLogin,
      );

  void _showScanGuestConnectSheet(BuildContext context, Merchant merchant) =>
      showStoreScanGuestConnectSheet(
        context,
        merchant,
        onRequestLogin: widget.onRequestLogin,
        onContinueWithoutAccount: _clearVitrineScanIntent,
      );

  void _removeFollowCoachmark() {
    _followCoachmarkEntry?.remove();
    _followCoachmarkEntry = null;
  }

  /// Spotlights the real "Suivre ce commerce" CTA for a logged-in non-follower
  /// after a scan. Following only adds the shop to the carnet; passage
  /// validation stays a separate scan/NFC/BLE action once they follow.
  ///
  /// Falls back to [_showScanFollowFirstSheet] when the CTA isn't laid out
  /// (e.g. scrolled off-screen) so the funnel never dead-ends.
  void _showFollowPassageCoachmark(
    BuildContext context,
    Merchant merchant,
    String userId,
  ) {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || !context.mounted) return;
      final anchorCtx = _followCtaKey.currentContext;
      final overlay = Overlay.maybeOf(context);
      final box = anchorCtx?.findRenderObject() as RenderBox?;
      if (anchorCtx == null || overlay == null || box == null || !box.hasSize) {
        _showScanFollowFirstSheet(context, merchant, userId);
        return;
      }
      final target = box.localToGlobal(Offset.zero) & box.size;
      final screen = MediaQuery.of(context).size;
      if (target.bottom < 0 || target.top > screen.height) {
        _showScanFollowFirstSheet(context, merchant, userId);
        return;
      }

      final loyaltyActive = _merchantLoyaltyActive(merchant);
      final name = merchant.displayName?.isNotEmpty == true
          ? merchant.displayName!
          : merchant.name;

      _removeFollowCoachmark();
      final entry = OverlayEntry(
        builder: (_) => FollowPassageCoachmark(
          targetRect: target,
          resolveTargetRect: () {
            final ctx = _followCtaKey.currentContext;
            final rb = ctx?.findRenderObject();
            if (rb is! RenderBox || !rb.attached || !rb.hasSize) return null;
            return rb.localToGlobal(Offset.zero) & rb.size;
          },
          title: loyaltyActive ? 'Suivez ce commerce' : 'Suivez $name',
          message: loyaltyActive
              ? 'Ajoutez $name à votre carnet. Ensuite, scannez à nouveau pour valider votre passage.'
              : 'Ajoutez $name à votre carnet pour suivre ses actualités et ses avantages.',
          ctaHint: 'Touchez « Suivre ce commerce »',
          onTargetTap: () {
            _removeFollowCoachmark();
            _handleFollowToggle(
              context: context,
              merchant: merchant,
              currentlyFollowing: false,
            );
          },
          onDismiss: _removeFollowCoachmark,
        ),
      );
      _followCoachmarkEntry = entry;
      overlay.insert(entry);
    });
  }

  Future<void> _showScanFollowFirstSheet(
    BuildContext context,
    Merchant merchant,
    String userId,
  ) =>
      showStoreScanFollowFirstSheet(
        context,
        merchant,
        loyaltyActive: _merchantLoyaltyActive(merchant),
        onFollow: () async =>
            await ref.read(storeProfileActionsProvider).follow(
                  viewerId: userId,
                  merchantId: merchant.id,
                  currentlyFollowing: false,
                ) is FollowChanged,
        onFollowed: () => _afterScanFollowSuccess(context, merchant, userId),
      );

  /// Welcome gift only — shared by the regular Suivre CTA and the scan
  /// follow sheet. Must not record a loyalty passage.
  Future<void> _showWelcomeGiftAfterFollow(
    BuildContext context,
    Merchant merchant,
  ) async {
    final welcomeGift = merchant.welcomeGiftDescription?.trim() ?? '';
    if (welcomeGift.isEmpty) return;
    if (_welcomeShownForMerchantId == merchant.id) return;

    final merchantName = merchant.displayName?.isNotEmpty == true
        ? merchant.displayName!
        : merchant.name;

    _welcomeShownForMerchantId = merchant.id;
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => StoreWelcomeGiftSheet(
        merchantName: merchantName,
        welcomeGift: welcomeGift,
        subtitle: 'Merci de nous suivre ! Le commerçant vous offre :',
      ),
    );
  }

  /// After follow from the scan sheet: welcome gift only. Passage validation
  /// stays a separate action (scan again while already following).
  Future<void> _afterScanFollowSuccess(
    BuildContext context,
    Merchant merchant,
    String userId,
  ) async {
    await _showWelcomeGiftAfterFollow(context, merchant);
    if (!mounted || !context.mounted) return;

    if (_merchantLoyaltyActive(merchant)) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Commerce suivi. Scannez à nouveau pour valider votre passage.',
          ),
          behavior: SnackBarBehavior.floating,
        ),
      );
    }
  }

  void _markMerchantAsViewed(String? userId, String merchantId) {
    if (userId == null || userId.isEmpty || merchantId.isEmpty) return;
    final key = '$userId::$merchantId';
    if (_lastViewedKey == key) return;
    _lastViewedKey = key;
    // Defer: [ref.invalidate] must not run while this screen is building.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      unawaited(
        ref
            .read(viewedMerchantsLocalServiceProvider)
            .markViewed(userId, merchantId),
      );
      ref.invalidate(viewedMerchantIdsForCurrentUserProvider);
    });
  }

  /// Consumes [pendingVitrineScanIntentProvider] once per screen visit.
  ///
  /// MVP funnel (post-NFC re-architecture):
  ///   * Guest → connect sheet ("Se connecter pour suivre", dismissible).
  ///   * Non-follower → follow coachmark / sheet. Follow ≠ passage: welcome
  ///     gift only; scan again while following to validate.
  ///   * Follower + automatic loyalty → silent visit + celebration overlay.
  ///   * Follower + manual loyalty → `active_validations` session (live banner).
  ///   * Cooldown blocked → friendly info snackbar.
  ///
  /// All branching is delegated to [ProcessVitrineScanVisit] so the in-app
  /// QR scanner, the deep link path, and the OS NFC tap behave identically.
  void _handleVitrineScanArrival({
    required BuildContext context,
    required Merchant merchant,
    required String? userId,
    required bool isFollowing,
    required bool isFollowListReady,
  }) {
    if (_scanArrivalHandled) return;
    if (ref.read(pendingVitrineScanIntentProvider) !=
        VitrineScanIntent.fromQrOrNfc) {
      return;
    }

    final loggedIn = userId != null && userId.isNotEmpty;
    // Wait until follow state is loaded so existing followers skip the
    // "not following" branch on a stale snapshot.
    if (loggedIn && !isFollowListReady) return;

    _scanArrivalHandled = true;

    // Called from build — clear intent + run funnel after the frame so we
    // never mutate providers while the widget tree is building.
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      if (!mounted) return;
      _clearVitrineScanIntent();

      final auth = ref.read(authStateProvider);
      final client = auth is Authenticated ? auth.user : null;

      ScanVisitResult result;
      final forced = kNfcDebugEnabled
          ? ref.read(nfcDebugForcedScanVisitResultProvider)
          : null;
      if (forced != null) {
        ref.read(nfcDebugForcedScanVisitResultProvider.notifier).state = null;
        result = forced;
      } else {
        final useCase = ref.read(processVitrineScanVisitProvider);
        result = await useCase(
          client: client,
          merchant: merchant,
          isFollowing: isFollowing,
          isFollowListReady: isFollowListReady,
        );
      }

      if (!mounted || !context.mounted) return;

      _applyScanVisitResult(
        context: context,
        merchant: merchant,
        userId: userId,
        result: result,
      );
    });
  }

  void _applyScanVisitResult({
    required BuildContext context,
    required Merchant merchant,
    required String? userId,
    required ScanVisitResult result,
  }) {
    switch (result) {
      case ScanVisitGuest():
        // "au premier scan ... on doit proposer de suivre la boutique":
        // guests get a dismissible connect sheet — they can still browse
        // the storefront via "Continuer sans compte".
        _showScanGuestConnectSheet(context, merchant);
      case ScanVisitNotFollowing():
        // Logged-in non-follower → spotlight Suivre. Following does not
        // validate a passage; a later scan while following does.
        // Falls back to the bottom sheet if the button isn't laid out yet.
        _showFollowPassageCoachmark(context, merchant, userId!);
      case ScanVisitFollowListNotReady():
      case ScanVisitLoyaltyInactive():
        // Profile only — nothing actionable to propose.
        break;
      case ScanVisitVisitRecorded():
        ref.invalidate(clientLoyaltyProgressForMerchantProvider(merchant.id));
        ref.read(pendingDirectVisitCelebrationProvider.notifier).state =
            merchant.id;
        break;
      case ScanVisitAwaitingMerchant():
        // The session listener (clientActiveValidationSessionProvider)
        // surfaces the live banner — no extra UI needed here.
        break;
      case ScanVisitCooldownBlocked(:final userMessage):
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              userMessage,
              style: GoogleFonts.outfit(color: Colors.white),
            ),
            backgroundColor: StorefrontColors.primaryGold,
            behavior: SnackBarBehavior.floating,
            duration: const Duration(seconds: 4),
          ),
        );
      case ScanVisitError(:final userMessage):
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              userMessage,
              style: GoogleFonts.outfit(color: Colors.white),
            ),
            backgroundColor: Colors.red.shade700,
            behavior: SnackBarBehavior.floating,
          ),
        );
    }
  }

  /// Consumes [pendingStorePromotionIdProvider] once per screen visit.
  ///
  /// Fired when the user taps a notification that references a specific
  /// promotion. We need the page data (promotions list) to be loaded
  /// before we can open the detail sheet — otherwise the promo doesn't
  /// exist in memory yet. The handler is idempotent across rebuilds.
  ///
  /// The pending id is consumed (cleared) on the first content build that
  /// has promotions, whether or not it matches — a deleted promotion or one
  /// of another merchant simply shows nothing. Opening another merchant
  /// resets the one-shot ([_resetForMerchantChange]), so the shell setting
  /// a new merchant + promotion id together always works.
  void _handlePromotionDeepLink({
    required BuildContext context,
    required String merchantId,
    required List<Promotion> promotions,
  }) {
    if (_promotionDeepLinkHandled) return;
    final pendingId = ref.read(pendingStorePromotionIdProvider);
    if (pendingId == null || pendingId.isEmpty) return;
    if (promotions.isEmpty) return; // wait for the page data to resolve

    Promotion? match;
    for (final p in promotions) {
      if (p.id == pendingId && p.merchantId == merchantId) {
        match = p;
        break;
      }
    }

    _promotionDeepLinkHandled = true;
    // Always clear the one-shot — whether or not we found a match,
    // the next storefront visit must start fresh.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      ref.read(pendingStorePromotionIdProvider.notifier).state = null;
      final m = match;
      if (m != null) {
        _showPromoDetail(context, m);
      }
    });
  }

  void _showPromoDetail(BuildContext context, Promotion promo) {
    // Record a view when the client actually opens a promotion detail.
    // Best-effort: uses the same FieldValue.increment(1) batch under the hood.
    ref.read(recordPromoViewsProvider).call(
      merchantId: promo.merchantId,
      promotionIds: [promo.id],
    );
    showStorePromotionDetail(context, promo);
  }
}
