part of 'storefront_screen.dart';

class _StorefrontImagePickerOption extends StatelessWidget {
  const _StorefrontImagePickerOption({
    required this.icon,
    required this.label,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: Container(
          width: 120,
          padding: const EdgeInsets.symmetric(vertical: 20),
          decoration: BoxDecoration(
            color: StorefrontColors.primaryGold.withValues(alpha: 0.1),
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
              color: StorefrontColors.primaryGold.withValues(alpha: 0.2),
              width: 1,
            ),
          ),
          child: Column(
            children: [
              Container(
                width: 56,
                height: 56,
                decoration: const BoxDecoration(
                  color: StorefrontColors.primaryGold,
                  shape: BoxShape.circle,
                ),
                child: Icon(
                  icon,
                  color: StorefrontColors.navyDark,
                  size: 28,
                ),
              ),
              const SizedBox(height: 12),
              Text(
                label,
                style: const TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                  color: StorefrontColors.textPrimary,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _StorefrontScreenHeader extends StatelessWidget {
  const _StorefrontScreenHeader({
    this.isDualProfile = false,
    this.onSwitchRole,
  });

  final bool isDualProfile;
  final VoidCallback? onSwitchRole;

  @override
  Widget build(BuildContext context) {
    return YuztooTabHeader(
      backgroundColor: StorefrontColors.backgroundLight,
      borderColor: StorefrontColors.primaryGold.withValues(alpha: 0.3),
      title: Text(
        'Votre vitrine',
        overflow: TextOverflow.ellipsis,
        style: GoogleFonts.outfit(
          fontSize: YuztooTabHeader.titleFontSize,
          fontWeight: FontWeight.w700,
          color: StorefrontColors.textPrimary,
        ),
      ),
      actions: [
        if (onSwitchRole != null)
          YuztooHeaderAction(
            icon: Icons.switch_account,
            onTap: onSwitchRole,
            color: StorefrontColors.navyDark,
            outlined: true,
          ),
      ],
    );
  }
}

class _StorefrontStateMessage extends StatelessWidget {
  const _StorefrontStateMessage({
    required this.icon,
    required this.title,
    this.subtitle,
    this.onRetry,
  });

  final IconData icon;
  final String title;
  final String? subtitle;

  /// Shows « Réessayer » (a failed read left the merchant on a dead end).
  final VoidCallback? onRetry;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        const _StorefrontScreenHeader(),
        Expanded(
          child: Center(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(
                  icon,
                  size: 64,
                  color: StorefrontColors.textSecondary,
                ),
                const SizedBox(height: 16),
                Text(
                  title,
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w600,
                    color: StorefrontColors.textPrimary,
                  ),
                ),
                if (subtitle != null) ...[
                  const SizedBox(height: 8),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 32),
                    child: Text(
                      subtitle!,
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        fontSize: 14,
                        color: StorefrontColors.textSecondary,
                      ),
                    ),
                  ),
                ],
                if (onRetry != null) ...[
                  const SizedBox(height: 20),
                  TextButton(
                    onPressed: onRetry,
                    child: const Text('Réessayer'),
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

extension _StorefrontScreenUi on _StorefrontScreenState {
  Widget _buildStorefrontBody(
    BuildContext context,
    AsyncValue<Storefront?> storefrontAsync,
    String activeTab,
  ) {
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: const SystemUiOverlayStyle(
        statusBarColor: StorefrontColors.backgroundLight,
        // iOS: light status area → dark clock/battery (statusBarIconBrightness is Android).
        statusBarBrightness: Brightness.light,
        statusBarIconBrightness: Brightness.dark,
        systemNavigationBarColor: StorefrontColors.navyDark,
        systemNavigationBarIconBrightness: Brightness.light,
        systemNavigationBarContrastEnforced: false,
      ),
      child: Scaffold(
        backgroundColor: StorefrontColors.backgroundLight,
        body: storefrontAsync.when(
          data: (storefront) {
            if (storefront == null) {
              // A shop-less account now goes to onboarding instead, so this
              // mostly means the active shop could not be read (audit A10).
              return _StorefrontStateMessage(
                icon: Icons.storefront_outlined,
                title: 'Commerce introuvable.',
                subtitle: 'Vérifiez votre connexion puis réessayez.',
                onRetry: _retryStorefront,
              );
            }

            // Hydrate business hours from Firestore once when storefront has saved hours
            if (storefront.hours != null && !_hoursHydratedFromStorefront) {
              WidgetsBinding.instance.addPostFrameCallback((_) {
                if (!_hoursHydratedFromStorefront && storefront.hours != null) {
                  ref
                      .read(businessHoursProvider.notifier)
                      .loadFromMap(storefront.hours);
                  _hoursHydratedFromStorefront = true;
                  if (mounted) _rebuildAfterHoursHydrate();
                }
              });
            }

            final precacheKey =
                '${storefront.bannerImageUrl}|${storefront.profileImageUrl}|${storefront.newsImageUrls.join(',')}';
            if (_precachedImageKey != precacheKey) {
              _precachedImageKey = precacheKey;
              WidgetsBinding.instance.addPostFrameCallback((_) {
                if (!mounted) return;
                precacheHttpImages(context, [
                  storefront.bannerImageUrl,
                  storefront.profileImageUrl,
                  ...storefront.newsImageUrls,
                ]);
              });
            }

            // Merchant profile exists - show storefront
            return Column(
              children: [
                _StorefrontScreenHeader(
                  isDualProfile: widget.isDualProfile,
                  onSwitchRole: () =>
                      widget.onNavigate?.call('switch-to-client'),
                ),
                Expanded(
                  child: YuztooPullRefresh(
                    onRefresh: _onPullRefresh,
                    backgroundColor: StorefrontColors.backgroundLight,
                    child: SingleChildScrollView(
                      physics: const AlwaysScrollableScrollPhysics(
                        parent: BouncingScrollPhysics(),
                      ),
                      padding: EdgeInsets.only(
                        bottom: MediaQuery.of(context).padding.bottom + 80,
                      ),
                      child: Column(
                        children: [
                          if (!storefront.isPublished &&
                              !_offlineBannerDismissed)
                            OfflineStorefrontBanner(
                              isPublishing: _isPublishingToggle,
                              onPublish: () =>
                                  _setMerchantPublished(storefront, true),
                              onDismiss: _dismissOfflineBanner,
                            ),
                          // Banner with profile picture
                          BannerSection(
                            bannerImageUrl: storefront.bannerImageUrl,
                            profileImageUrl: storefront.profileImageUrl,
                            onBannerEdit: _isUploadingBannerProfile
                                ? null
                                : () {
                                    _showImagePickerDialog(
                                      context,
                                      storefront: storefront,
                                      isBanner: true,
                                    );
                                  },
                            onProfileEdit: _isUploadingBannerProfile
                                ? null
                                : () {
                                    _showImagePickerDialog(
                                      context,
                                      storefront: storefront,
                                      isBanner: false,
                                    );
                                  },
                          ),
                          const SizedBox(
                              height: 56), // More space after profile picture
                          // Merchant info
                          MerchantInfoSection(
                            merchantName: storefront.merchantName,
                            description: storefront.description,
                            city: storefront.city,
                            loyaltyEnabled: storefront.loyaltyEnabled,
                            loyaltyClientSummary:
                                storefront.loyaltyClientSummary,
                            isVerified: storefront.isVerified,
                            onEdit: () async {
                              await ref
                                  .read(storefrontProfileEditProvider.notifier)
                                  .initializeFrom(storefront);
                              if (!context.mounted) return;
                              Navigator.of(context).push(
                                MaterialPageRoute<void>(
                                  builder: (_) =>
                                      const StorefrontEditProfileScreen(),
                                ),
                              );
                            },
                          ),
                          const SizedBox(height: 24),
                          // Stats cards. The "VUES / SEMAINE" KPI is no
                          // longer read from [storefront] (which only ever
                          // exposes a stub `0`); instead we resolve it from
                          // [profileViewWeeklyStatsProvider] which counts
                          // distinct (viewer, UTC day) pairs over a 7-day
                          // sliding window. While the aggregation loads we
                          // show 0 — same UI affordance as "no views yet",
                          // and a refresh of the dashboard re-fetches.
                          Consumer(
                            builder: (context, ref, _) {
                              final stats = ref
                                  .watch(profileViewWeeklyStatsProvider(
                                      storefront.id))
                                  .valueOrNull;
                              return StatsCards(
                                profileCompletionPercentage:
                                    storefront.profileCompletionPercentage,
                                weeklyViews: stats?.weeklyViews ?? 0,
                                weeklyViewsChange:
                                    stats?.weeklyChangePercent ?? 0.0,
                              );
                            },
                          ),
                          const SizedBox(height: 24),
                          // Quick-action row (notifications hub, clients, store preview)
                          _buildQuickActions(context),
                          const SizedBox(height: 24),
                          // Navigation tabs
                          NavigationTabs(
                            activeTab: activeTab,
                            onTabChanged: (tab) {
                              ref.read(storefrontTabProvider.notifier).state =
                                  tab;
                            },
                          ),
                          const SizedBox(height: 20),
                          if (activeTab == 'accueil') ...[
                            Padding(
                              padding:
                                  const EdgeInsets.symmetric(horizontal: 24),
                              child: Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 16,
                                  vertical: 14,
                                ),
                                decoration: BoxDecoration(
                                  color: Colors.white,
                                  borderRadius: BorderRadius.circular(16),
                                  border: Border.all(
                                    color: StorefrontColors.primaryGold
                                        .withValues(alpha: 0.28),
                                  ),
                                  boxShadow: [
                                    BoxShadow(
                                      color:
                                          Colors.black.withValues(alpha: 0.04),
                                      blurRadius: 10,
                                      offset: const Offset(0, 2),
                                    ),
                                  ],
                                ),
                                child: Row(
                                  children: [
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          Text(
                                            'Commerce en ligne',
                                            style: GoogleFonts.outfit(
                                              fontSize: 16,
                                              fontWeight: FontWeight.w700,
                                              color:
                                                  StorefrontColors.textPrimary,
                                            ),
                                          ),
                                          const SizedBox(height: 4),
                                          Text(
                                            _isPublishingToggle
                                                ? 'Enregistrement sur Firebase…'
                                                : storefront.isPublished
                                                    ? 'Votre vitrine est visible par les clients'
                                                    : 'Hors ligne — invisible sur Yuztoo',
                                            style: GoogleFonts.outfit(
                                              fontSize: 13,
                                              color: StorefrontColors
                                                  .textSecondary,
                                              height: 1.35,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                    if (_isPublishingToggle)
                                      const SizedBox(
                                        width: 52,
                                        height: 40,
                                        child: Center(
                                          child: SizedBox(
                                            width: 26,
                                            height: 26,
                                            child: CircularProgressIndicator(
                                              strokeWidth: 2.5,
                                              color:
                                                  StorefrontColors.primaryGold,
                                            ),
                                          ),
                                        ),
                                      )
                                    else
                                      Switch(
                                        value: storefront.isPublished,
                                        onChanged: (v) => _setMerchantPublished(
                                            storefront, v),
                                        activeThumbColor: Colors.white,
                                        activeTrackColor:
                                            StorefrontColors.primaryGold,
                                        inactiveThumbColor: Colors.white,
                                        inactiveTrackColor: StorefrontColors
                                            .textTertiary
                                            .withValues(alpha: 0.4),
                                      ),
                                  ],
                                ),
                              ),
                            ),
                            const SizedBox(height: 16),
                          ],
                          // Content based on active tab
                          if (activeTab == 'horaires')
                            HoursSection(merchantId: storefront.id)
                          else if (activeTab == 'accueil')
                            const SizedBox.shrink()
                          else if (activeTab == 'actualite')
                            NewsSection(
                              content: storefront.newsContent,
                              imageUrls: storefront.newsImageUrls,
                              pendingDeleteUrls: _pendingDeleteUrls,
                              isUploading: _isUploadingNewsImage,
                              isClearingAll: _isClearingAllNews,
                              showMedia: true,
                              showDescription: false,
                              showUploadButton: true,
                              onUploadImage: () => _uploadNewsImage(storefront),
                              onDeleteImage: (url) =>
                                  _deleteNewsImage(storefront, url),
                              onClearAll: () => _clearAllNewsImages(storefront),
                              onSettings: null,
                              // Merchant sees client likes / views, read-only.
                              engagementByUrl: ref
                                      .watch(newsPhotoEngagementMapProvider(
                                        newsPhotoEngagementKey(
                                          merchantId: storefront.id,
                                          imageUrls: storefront.newsImageUrls,
                                        ),
                                      ))
                                      .valueOrNull ??
                                  const {},
                              showEngagementStats: true,
                            ),
                          const SizedBox(
                              height: 100), // Space for main app bottom nav
                        ],
                      ),
                    ),
                  ),
                ),
              ],
            );
          },
          loading: () => const Column(
            children: [
              _StorefrontScreenHeader(),
              Expanded(
                child: Center(
                  child: CircularProgressIndicator(
                    color: StorefrontColors.primaryGold,
                  ),
                ),
              ),
            ],
          ),
          error: (error, stack) => _StorefrontStateMessage(
            icon: Icons.error_outline_rounded,
            title: 'Impossible de charger la boutique.',
            subtitle: 'Vérifiez votre connexion puis réessayez.',
            onRetry: _retryStorefront,
          ),
        ),
      ),
    );
  }

  Widget _buildQuickActions(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20),
      child: Row(
        children: [
          _QuickActionButton(
            icon: Icons.notifications_none_rounded,
            label: 'Notifications',
            onTap: () => widget.onNavigate?.call('notifications-hub'),
          ),
          const SizedBox(width: 10),
          _QuickActionButton(
            icon: Icons.people_outline_rounded,
            label: 'Clients',
            onTap: () => widget.onNavigate?.call('clients'),
          ),
          const SizedBox(width: 10),
          _QuickActionButton(
            icon: Icons.visibility_outlined,
            label: 'Aperçu',
            onTap: () => widget.onNavigate?.call('store-preview'),
          ),
          const SizedBox(width: 10),
          _QuickActionButton(
            icon: Icons.local_offer_outlined,
            label: 'Promos',
            onTap: () => widget.onNavigate?.call('promotions'),
          ),
        ],
      ),
    );
  }

  void _showImagePickerDialog(
    BuildContext context, {
    required Storefront storefront,
    required bool isBanner,
  }) {
    showModalBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (context) => Container(
        padding: EdgeInsets.fromLTRB(
            24, 24, 24, 24 + MediaQuery.paddingOf(context).bottom),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 40,
              height: 4,
              margin: const EdgeInsets.only(bottom: 20),
              decoration: BoxDecoration(
                color: Colors.grey[300],
                borderRadius: BorderRadius.circular(2),
              ),
            ),
            Text(
              isBanner
                  ? 'Modifier la couverture'
                  : 'Modifier la photo de profil',
              style: const TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.w700,
                color: StorefrontColors.textPrimary,
              ),
            ),
            const SizedBox(height: 24),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceEvenly,
              children: [
                _StorefrontImagePickerOption(
                  icon: Icons.photo_library,
                  label: 'Galerie',
                  onTap: () {
                    Navigator.pop(context);
                    _pickAndUploadBannerOrProfile(
                      storefront,
                      isBanner: isBanner,
                      fromCamera: false,
                    );
                  },
                ),
                _StorefrontImagePickerOption(
                  icon: Icons.camera_alt,
                  label: 'Caméra',
                  onTap: () {
                    Navigator.pop(context);
                    _pickAndUploadBannerOrProfile(
                      storefront,
                      isBanner: isBanner,
                      fromCamera: true,
                    );
                  },
                ),
              ],
            ),
            const SizedBox(height: 24),
          ],
        ),
      ),
    );
  }
}

class _QuickActionButton extends StatelessWidget {
  const _QuickActionButton({
    required this.icon,
    required this.label,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: GestureDetector(
        onTap: onTap,
        behavior: HitTestBehavior.opaque,
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 12),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(14),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.05),
                blurRadius: 6,
                offset: const Offset(0, 2),
              ),
            ],
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(icon, size: 22, color: StorefrontColors.navyDark),
              const SizedBox(height: 4),
              Text(
                label,
                style: GoogleFonts.outfit(
                  fontSize: 10,
                  fontWeight: FontWeight.w500,
                  color: StorefrontColors.navyDark,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
