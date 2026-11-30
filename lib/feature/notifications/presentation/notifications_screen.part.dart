part of 'notifications_screen.dart';

// ─────────────────────────────────────────────────────────────────────────────
// Notifications Screen — UI
// ─────────────────────────────────────────────────────────────────────────────

extension _NotificationsScreenUi on _NotificationsScreenState {
  // ── Scaffold ────────────────────────────────────────────────────────────────

  Widget _buildScaffold(
    BuildContext context,
    AsyncValue<List<ClientNotification>> notificationsAsync,
    bool isGuest,
  ) {
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: const SystemUiOverlayStyle(
        statusBarColor: MerchantColors.bgHeader,
        statusBarIconBrightness: Brightness.light,
        statusBarBrightness: Brightness.dark,
        systemNavigationBarColor: MerchantColors.bgMain,
        systemNavigationBarIconBrightness: Brightness.light,
        systemNavigationBarContrastEnforced: false,
      ),
      child: Scaffold(
        backgroundColor: MerchantColors.bgMain,
        body: Column(
          children: [
            _buildHeader(notificationsAsync),
            // Permanent "Actu YuzToo" slot, driven from the Firebase console.
            // Pinned here rather than inside the list so it survives the
            // empty / loading / error branches and stays visible on scroll.
            if (_activeTab == 'alertes')
              YuztooNewsBanner(onMerchantTap: widget.onMerchantTap),
            Expanded(
              child: YuztooPullRefresh(
                onRefresh: _onPullRefresh,
                child: _activeTab == 'alertes'
                    ? notificationsAsync.when(
                        data: (list) => list.isEmpty
                            ? yuztooRefreshableEmpty(_buildEmpty(context))
                            : _buildList(list),
                        loading: () => _buildShimmer(),
                        error: (_, __) => yuztooRefreshableEmpty(
                            _buildLoadError('Impossible de charger vos alertes')),
                      )
                    : isGuest
                        ? yuztooRefreshableEmpty(_buildGuestLocked(context))
                        : _activeTab == 'ville'
                            ? _buildCityPromosTab(context)
                            : _buildPromosTab(context),
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ── Tab bar ─────────────────────────────────────────────────────────────────

  Widget _buildTabBar() {
    final notificationsAsync = ref.watch(clientNotificationsStreamProvider);
    final promosAsync = ref.watch(clientHomePromotionsProvider);
    final cityPromosAsync = ref.watch(clientCityPromotionsProvider);
    final unreadNotifs =
        notificationsAsync.valueOrNull?.where((n) => !n.isRead).length ?? 0;
    final promoCount = promosAsync.valueOrNull?.length ?? 0;
    final cityPromoCount = cityPromosAsync.valueOrNull?.length ?? 0;

    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 0, 20, 12),
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: Row(
          children: [
            _tabPill(
              'ville',
              'Ma ville',
              Icons.location_city_outlined,
              badge: cityPromoCount > 0 ? cityPromoCount : null,
            ),
            const SizedBox(width: 10),
            _tabPill(
              'alertes',
              'Alertes',
              Icons.notifications_rounded,
              badge: unreadNotifs > 0 ? unreadNotifs : null,
            ),
            const SizedBox(width: 10),
            _tabPill(
              'promos',
              'Promotions',
              Icons.local_offer_rounded,
              badge: promoCount > 0 ? promoCount : null,
            ),
          ],
        ),
      ),
    );
  }

  Widget _tabPill(String id, String label, IconData icon, {int? badge}) {
    final isActive = _activeTab == id;
    return GestureDetector(
      onTap: () => _setTab(id),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
        decoration: BoxDecoration(
          color: isActive ? MerchantColors.gold : Colors.transparent,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: isActive
                ? MerchantColors.gold
                : MerchantColors.gold.withValues(alpha: 0.3),
            width: 1,
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              icon,
              size: 13,
              color: isActive
                  ? MerchantColors.bgHeader
                  : MerchantColors.textLightGrey,
            ),
            const SizedBox(width: 6),
            Text(
              label,
              style: GoogleFonts.outfit(
                fontSize: 12,
                fontWeight: FontWeight.w600,
                color: isActive
                    ? MerchantColors.bgHeader
                    : MerchantColors.textLightGrey,
              ),
            ),
            if (badge != null) ...[
              const SizedBox(width: 6),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 1),
                decoration: BoxDecoration(
                  color:
                      isActive ? MerchantColors.bgHeader : MerchantColors.gold,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Text(
                  '$badge',
                  style: GoogleFonts.outfit(
                    fontSize: 9,
                    fontWeight: FontWeight.w800,
                    color: isActive
                        ? MerchantColors.gold
                        : MerchantColors.bgHeader,
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  // ── Promos tab ──────────────────────────────────────────────────────────────

  Widget _buildCityPromosTab(BuildContext context) {
    final promosAsync = ref.watch(clientCityPromotionsProvider);
    final cityMerchantsAsync = ref.watch(discoveryCityMerchantsProvider);
    final merchantsById = _merchantsById(
      cityMerchantsAsync.valueOrNull ?? const <Merchant>[],
    );
    return promosAsync.when(
      loading: () => _buildShimmer(),
      error: (_, __) => yuztooRefreshableEmpty(
        _buildLoadError('Impossible de charger les promotions'),
      ),
      data: (promos) {
        if (promos.isEmpty) {
          return yuztooRefreshableEmpty(
            _buildPromoEmpty(
              context,
              title: 'Aucune promotion dans votre ville',
              subtitle:
                  'Les offres actives des commerces de votre ville apparaîtront ici.',
            ),
          );
        }
        // Avoid first-frame cards without commerce names while merchants load.
        if (cityMerchantsAsync.isLoading && merchantsById.isEmpty) {
          return _buildShimmer();
        }
        return _buildGroupedPromoList(
          context,
          promos,
          merchantsById: merchantsById,
        );
      },
    );
  }

  Widget _buildPromosTab(BuildContext context) {
    final promosAsync = ref.watch(clientHomePromotionsProvider);
    final homeMerchantsAsync = ref.watch(clientHomeMerchantsProvider);
    final merchantsById = _merchantsById(
      homeMerchantsAsync.valueOrNull ?? const <Merchant>[],
    );
    return promosAsync.when(
      loading: () => _buildShimmer(),
      error: (_, __) => yuztooRefreshableEmpty(
        _buildLoadError('Impossible de charger les promotions'),
      ),
      data: (promos) {
        if (promos.isEmpty) {
          return yuztooRefreshableEmpty(
            _buildPromoEmpty(
              context,
              title: 'Aucune promotion active',
              subtitle:
                  'Les promotions des commerces que vous suivez apparaîtront ici.',
            ),
          );
        }
        if (homeMerchantsAsync.isLoading && merchantsById.isEmpty) {
          return _buildShimmer();
        }
        return _buildGroupedPromoList(
          context,
          promos,
          merchantsById: merchantsById,
        );
      },
    );
  }

  Map<String, Merchant> _merchantsById(List<Merchant> merchants) {
    final map = <String, Merchant>{};
    for (final m in merchants) {
      if (m.id.isEmpty) continue;
      map[m.id] = m;
    }
    return map;
  }

  Widget _buildPromoSearchBar() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 4),
      child: TextField(
        controller: _promoSearchController,
        onChanged: _onPromoSearchChanged,
        style: GoogleFonts.outfit(
          fontSize: 14,
          color: MerchantColors.textWhite,
        ),
        cursorColor: MerchantColors.gold,
        decoration: InputDecoration(
          hintText: 'Boulangerie, taxi, titre…',
          hintStyle: GoogleFonts.outfit(
            fontSize: 14,
            color: MerchantColors.textLightGrey.withValues(alpha: 0.7),
          ),
          prefixIcon: Icon(
            Icons.search_rounded,
            color: MerchantColors.gold.withValues(alpha: 0.8),
            size: 22,
          ),
          suffixIcon: _promoSearchQuery.trim().isEmpty
              ? null
              : IconButton(
                  tooltip: 'Effacer',
                  onPressed: () {
                    _promoSearchController.clear();
                    _onPromoSearchChanged('');
                  },
                  icon: Icon(
                    Icons.close_rounded,
                    color: MerchantColors.textLightGrey.withValues(alpha: 0.8),
                    size: 20,
                  ),
                ),
          filled: true,
          fillColor: MerchantColors.bgHeader,
          contentPadding:
              const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(14),
            borderSide: BorderSide(
              color: MerchantColors.gold
                  .withValues(alpha: MerchantColors.goldBorderStronger),
            ),
          ),
          enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(14),
            borderSide: BorderSide(
              color: MerchantColors.gold
                  .withValues(alpha: MerchantColors.goldBorderStronger),
            ),
          ),
          focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(14),
            borderSide: BorderSide(
              color: MerchantColors.gold.withValues(alpha: 0.7),
              width: 1.2,
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildGroupedPromoList(
    BuildContext context,
    List<Promotion> promos, {
    required Map<String, Merchant> merchantsById,
  }) {
    final bottomPadding = MediaQuery.viewPaddingOf(context).bottom + 88;
    final groups = filterPromotionEnseigneGroups(
      groups: groupPromotionsByEnseigne(
        promotions: promos,
        merchantsById: merchantsById,
      ),
      merchantsById: merchantsById,
      query: _promoSearchQuery,
    );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _buildPromoSearchBar(),
        Expanded(
          child: groups.isEmpty
              ? yuztooRefreshableEmpty(
                  _buildPromoEmpty(
                    context,
                    title: 'Aucun résultat',
                    subtitle:
                        'Aucune promotion ne correspond à votre recherche.',
                  ),
                )
              : ListView.builder(
                  physics: const AlwaysScrollableScrollPhysics(
                    parent: BouncingScrollPhysics(),
                  ),
                  padding: EdgeInsets.fromLTRB(16, 8, 16, bottomPadding),
                  itemCount: groups.length,
                  itemBuilder: (context, index) {
                    final group = groups[index];
                    return Padding(
                      padding: EdgeInsets.only(top: index == 0 ? 0 : 16),
                      child: _EnseignePromoSection(
                        group: group,
                        merchantsById: merchantsById,
                        onHeaderTap: () {
                          widget.onMerchantTap?.call(group.primaryMerchantId);
                        },
                        onPromotionTap: (promo) {
                          ref.read(recordPromoViewsProvider).call(
                            merchantId: promo.merchantId,
                            promotionIds: [promo.id],
                          );
                          if (widget.onPromotionTap != null) {
                            widget.onPromotionTap!(promo.merchantId, promo.id);
                          } else {
                            widget.onMerchantTap?.call(promo.merchantId);
                          }
                        },
                      ),
                    );
                  },
                ),
        ),
      ],
    );
  }

  Widget _buildPromoEmpty(
    BuildContext context, {
    required String title,
    required String subtitle,
  }) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 40),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 80,
              height: 80,
              decoration: BoxDecoration(
                color: MerchantColors.gold.withValues(alpha: 0.10),
                shape: BoxShape.circle,
                border: Border.all(
                  color: MerchantColors.gold
                      .withValues(alpha: MerchantColors.goldBorderStronger),
                ),
              ),
              child: const Icon(
                Icons.local_offer_rounded,
                color: MerchantColors.gold,
                size: 38,
              ),
            ),
            const SizedBox(height: 20),
            Text(
              title,
              textAlign: TextAlign.center,
              style: GoogleFonts.outfit(
                fontSize: 18,
                fontWeight: FontWeight.w700,
                color: MerchantColors.textWhite,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              subtitle,
              textAlign: TextAlign.center,
              style: GoogleFonts.outfit(
                fontSize: 13,
                color: MerchantColors.textLightGrey,
                height: 1.5,
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ── Guest locked ────────────────────────────────────────────────────────────

  Widget _buildGuestLocked(BuildContext context) {
    return Stack(
      children: [
        // Blurred placeholder cards suggesting real content
        IgnorePointer(
          child: ListView.builder(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
            itemCount: 4,
            itemBuilder: (_, i) {
              final opacity = 1.0 - (i * 0.18);
              return Padding(
                padding: EdgeInsets.only(top: i == 0 ? 0 : 10),
                child: Opacity(
                  opacity: opacity.clamp(0.0, 1.0),
                  child: Container(
                    height: 90,
                    decoration: BoxDecoration(
                      color: MerchantColors.bgHeader,
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(
                        color: MerchantColors.gold
                            .withValues(alpha: MerchantColors.goldBorderAlpha),
                      ),
                    ),
                    padding: const EdgeInsets.all(14),
                    child: Row(
                      children: [
                        Container(
                          width: 46,
                          height: 46,
                          decoration: BoxDecoration(
                            color: MerchantColors.gold.withValues(alpha: 0.12),
                            shape: BoxShape.circle,
                          ),
                          child: Icon(
                            Icons.local_offer_rounded,
                            color: MerchantColors.gold.withValues(alpha: 0.4),
                            size: 20,
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Container(
                                height: 11,
                                width: [130.0, 100.0, 150.0, 80.0][i],
                                decoration: BoxDecoration(
                                  color: MerchantColors.textGrey
                                      .withValues(alpha: 0.2),
                                  borderRadius: BorderRadius.circular(6),
                                ),
                              ),
                              const SizedBox(height: 6),
                              Container(
                                height: 9,
                                width: [80.0, 60.0, 90.0, 50.0][i],
                                decoration: BoxDecoration(
                                  color: MerchantColors.textGrey
                                      .withValues(alpha: 0.12),
                                  borderRadius: BorderRadius.circular(6),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              );
            },
          ),
        ),
        // Frosted overlay
        Positioned.fill(
          child: Container(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [
                  MerchantColors.bgMain.withValues(alpha: 0.0),
                  MerchantColors.bgMain.withValues(alpha: 0.85),
                  MerchantColors.bgMain,
                ],
                stops: const [0.0, 0.4, 0.7],
              ),
            ),
          ),
        ),
        // Lock message
        Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 64,
                height: 64,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: MerchantColors.gold.withValues(alpha: 0.1),
                  border: Border.all(
                    color: MerchantColors.gold
                        .withValues(alpha: MerchantColors.goldBorderStronger),
                    width: 1.5,
                  ),
                ),
                child: const Icon(
                  Icons.lock_outline_rounded,
                  color: MerchantColors.gold,
                  size: 28,
                ),
              ),
              const SizedBox(height: 14),
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                decoration: BoxDecoration(
                  color: MerchantColors.gold,
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text(
                  'INVITÉ',
                  style: GoogleFonts.outfit(
                    fontSize: 10,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 1.4,
                    color: MerchantColors.bgHeader,
                  ),
                ),
              ),
              const SizedBox(height: 12),
              Text(
                'Connectez-vous pour voir\nles promotions en cours',
                textAlign: TextAlign.center,
                style: GoogleFonts.outfit(
                  fontSize: 15,
                  fontWeight: FontWeight.w700,
                  color: MerchantColors.textWhite,
                  height: 1.4,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                'Accédez aux offres des commerces que vous suivez.',
                textAlign: TextAlign.center,
                style: GoogleFonts.outfit(
                  fontSize: 12,
                  color: MerchantColors.textLightGrey,
                  height: 1.4,
                ),
              ),
              const SizedBox(height: 22),
              GestureDetector(
                onTap: () => widget.onMerchantTap?.call(''),
                child: Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 32, vertical: 14),
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(
                      colors: [MerchantColors.gold, Color(0xFFD4AF37)],
                    ),
                    borderRadius: BorderRadius.circular(12),
                    boxShadow: [
                      BoxShadow(
                        color: MerchantColors.gold.withValues(alpha: 0.3),
                        blurRadius: 16,
                        offset: const Offset(0, 4),
                      ),
                    ],
                  ),
                  child: Text(
                    'Se connecter',
                    style: GoogleFonts.outfit(
                      fontSize: 14,
                      fontWeight: FontWeight.w700,
                      color: MerchantColors.bgHeader,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  // ── Header ─────────────────────────────────────────────────────────────────

  Widget _buildHeader(AsyncValue<List<ClientNotification>> async) {
    final list = async.valueOrNull ?? [];
    final unreadCount = list.where((n) => !n.isRead).length;
    final hasAny = list.isNotEmpty;
    final isAlertes = _activeTab == 'alertes';

    return YuztooTabHeader(
      title: YuztooTabHeader.gradientTitle('Alertes'),
      onBack: widget.onBack,
      bottom: _buildTabBar(),
      titleTrailing: (unreadCount > 0 && isAlertes)
          ? Container(
              padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
              decoration: BoxDecoration(
                color: MerchantColors.gold,
                borderRadius: BorderRadius.circular(20),
              ),
              child: Text(
                '$unreadCount',
                style: GoogleFonts.outfit(
                  fontSize: 11,
                  fontWeight: FontWeight.w700,
                  color: MerchantColors.bgHeader,
                  height: 1.2,
                ),
              ),
            )
          : null,
      actions: [
        if (unreadCount > 0 && isAlertes)
          YuztooHeaderAction(
            icon: Icons.done_all_rounded,
            onTap: _markAllRead,
            tooltip: 'Tout marquer comme lu',
          ),
        if (isAlertes && hasAny)
          YuztooHeaderAction(
            icon: Icons.delete_outline_rounded,
            onTap: _deleteAll,
            color: MerchantColors.textGrey,
          ),
      ],
    );
  }

  // ── Grouped notifications list ──────────────────────────────────────────────

  Widget _buildList(List<ClientNotification> notifications) {
    final groups = _groupByDate(notifications);
    final bottomPadding = MediaQuery.viewPaddingOf(context).bottom + 88;

    return ListView.builder(
      physics: const AlwaysScrollableScrollPhysics(
        parent: BouncingScrollPhysics(),
      ),
      padding: EdgeInsets.only(top: 8, bottom: bottomPadding),
      itemCount: groups.length,
      itemBuilder: (context, index) {
        final entry = groups[index];
        if (entry is _DateHeader) {
          return _buildDateLabel(entry.label);
        }
        final n = entry as ClientNotification;
        final rowKey = _notificationRowKeys.putIfAbsent(n.id, GlobalKey.new);
        return KeyedSubtree(
          key: rowKey,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 5),
            child: Dismissible(
              key: ValueKey(n.id),
              direction: DismissDirection.endToStart,
              confirmDismiss: (_) => _deleteOne(n),
              background: Container(
                alignment: Alignment.centerRight,
                padding: const EdgeInsets.only(right: 20),
                decoration: BoxDecoration(
                  color: Colors.red[700],
                  borderRadius: BorderRadius.circular(14),
                ),
                child: const Icon(Icons.delete_outline_rounded,
                    color: Colors.white, size: 24),
              ),
              child: GestureDetector(
                onLongPress: () => _showActionSheet(context, n),
                child: _NotificationCard(
                  notification: n,
                  onTap: () => _handleTap(n),
                ),
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _buildDateLabel(String label) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 4),
      child: Text(
        label.toUpperCase(),
        style: GoogleFonts.outfit(
          fontSize: 10,
          fontWeight: FontWeight.w700,
          color: MerchantColors.textGrey,
          letterSpacing: 0.8,
        ),
      ),
    );
  }

  Future<void> _showActionSheet(
      BuildContext context, ClientNotification notification) async {
    final authState = ref.read(authStateProvider);
    if (authState is! Authenticated) return;
    final userId = authState.user.id;
    final setMute = ref.read(setMuteStateProvider);
    await showModalBottomSheet<void>(
      context: context,
      backgroundColor: MerchantColors.navyCard,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) {
        return SafeArea(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const SizedBox(height: 12),
              Container(
                width: 36,
                height: 4,
                decoration: BoxDecoration(
                  color: MerchantColors.textGrey.withValues(alpha: 0.4),
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
              const SizedBox(height: 16),
              ListTile(
                leading: const Icon(Icons.delete_outline_rounded,
                    color: Colors.redAccent),
                title: Text(
                  'Supprimer cette alerte',
                  style: GoogleFonts.outfit(
                    color: Colors.white,
                    fontWeight: FontWeight.w500,
                  ),
                ),
                onTap: () async {
                  Navigator.of(ctx).pop();
                  await _deleteOne(notification);
                },
              ),
              if (notification.merchantId.isNotEmpty)
                ListTile(
                  leading: const Icon(Icons.notifications_off_outlined,
                      color: MerchantColors.textGrey),
                  title: Text(
                    'Mettre en sourdine ce commerce',
                    style: GoogleFonts.outfit(
                      color: Colors.white,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                  onTap: () async {
                    Navigator.of(ctx).pop();
                    await setMute(userId, notification.merchantId, muted: true);
                    if (context.mounted) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                          content: Text(
                            'Notifications désactivées',
                            style: merchantSnackBarTextOnDark(),
                          ),
                          behavior: SnackBarBehavior.floating,
                          backgroundColor: MerchantColors.bgHeader,
                        ),
                      );
                    }
                  },
                ),
              const SizedBox(height: 8),
            ],
          ),
        );
      },
    );
  }

  List<Object> _groupByDate(List<ClientNotification> list) {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final yesterday = today.subtract(const Duration(days: 1));
    final weekAgo = today.subtract(const Duration(days: 7));

    final result = <Object>[];
    String? lastLabel;

    for (final n in list) {
      final d = DateTime(n.createdAt.year, n.createdAt.month, n.createdAt.day);
      final String label;
      if (!d.isBefore(today)) {
        label = "Aujourd'hui";
      } else if (!d.isBefore(yesterday)) {
        label = 'Hier';
      } else if (!d.isBefore(weekAgo)) {
        label = 'Cette semaine';
      } else {
        label = 'Plus ancien';
      }

      if (label != lastLabel) {
        result.add(_DateHeader(label));
        lastLabel = label;
      }
      result.add(n);
    }
    return result;
  }

  // ── Empty state ─────────────────────────────────────────────────────────────

  Widget _buildEmpty(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 40),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 80,
              height: 80,
              decoration: BoxDecoration(
                color: MerchantColors.gold.withValues(alpha: 0.10),
                shape: BoxShape.circle,
                border: Border.all(
                  color: MerchantColors.gold
                      .withValues(alpha: MerchantColors.goldBorderStronger),
                ),
              ),
              child: const Icon(
                Icons.notifications_none_rounded,
                color: MerchantColors.gold,
                size: 38,
              ),
            ),
            const SizedBox(height: 20),
            Text(
              "Pas encore d'alertes",
              style: GoogleFonts.outfit(
                fontSize: 18,
                fontWeight: FontWeight.w700,
                color: MerchantColors.textWhite,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              'Suivez des commerces pour recevoir leurs promotions et offres exclusives.',
              textAlign: TextAlign.center,
              style: GoogleFonts.outfit(
                fontSize: 13,
                color: MerchantColors.textLightGrey,
                height: 1.5,
              ),
            ),
            const SizedBox(height: 28),
            GestureDetector(
              onTap: () => widget.onMerchantTap?.call(''),
              child: Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 28, vertical: 14),
                decoration: BoxDecoration(
                  color: MerchantColors.gold,
                  borderRadius: BorderRadius.circular(12),
                  boxShadow: [
                    BoxShadow(
                      color: MerchantColors.gold.withValues(alpha: 0.3),
                      blurRadius: 16,
                      offset: const Offset(0, 4),
                    ),
                  ],
                ),
                child: Text(
                  'Découvrir des commerces',
                  style: GoogleFonts.outfit(
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                    color: MerchantColors.bgHeader,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ── Shimmer loading ─────────────────────────────────────────────────────────

  /// A failed read, said as such — never shown as « nothing here ».
  Widget _buildLoadError(String title) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              Icons.cloud_off_rounded,
              color: MerchantColors.gold.withValues(alpha: 0.5),
              size: 36,
            ),
            const SizedBox(height: 12),
            Text(
              title,
              textAlign: TextAlign.center,
              style: GoogleFonts.outfit(
                fontSize: 15,
                fontWeight: FontWeight.w600,
                color: MerchantColors.textWhite,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              'Vérifiez votre connexion puis réessayez.',
              textAlign: TextAlign.center,
              style: GoogleFonts.outfit(
                fontSize: 13,
                color: MerchantColors.textGrey,
              ),
            ),
            const SizedBox(height: 16),
            TextButton(
              onPressed: () => unawaited(_onPullRefresh()),
              child: Text(
                'Réessayer',
                style: GoogleFonts.outfit(
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                  color: MerchantColors.gold,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  // Scrollable on its own (pull-to-refresh works while loading): a list
  // cannot sit in [yuztooRefreshableEmpty], which measures its child.
  Widget _buildShimmer() {
    return ListView.builder(
      physics: const AlwaysScrollableScrollPhysics(
        parent: BouncingScrollPhysics(),
      ),
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
      itemCount: 5,
      itemBuilder: (_, i) => Padding(
        padding: EdgeInsets.only(top: i == 0 ? 0 : 8),
        child: const _ShimmerCard(),
      ),
    );
  }
}

// ── Enseigne section (grouped promotions) ─────────────────────────────────────

class _EnseignePromoSection extends StatelessWidget {
  const _EnseignePromoSection({
    required this.group,
    required this.merchantsById,
    required this.onHeaderTap,
    required this.onPromotionTap,
  });

  final PromotionEnseigneGroup group;
  final Map<String, Merchant> merchantsById;
  final VoidCallback onHeaderTap;
  final void Function(Promotion promo) onPromotionTap;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Material(
          color: Colors.transparent,
          child: InkWell(
            onTap: onHeaderTap,
            borderRadius: BorderRadius.circular(12),
            splashColor: MerchantColors.gold.withValues(alpha: 0.06),
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 6, horizontal: 2),
              child: Row(
                children: [
                  Container(
                    width: 36,
                    height: 36,
                    decoration: BoxDecoration(
                      color: MerchantColors.gold.withValues(alpha: 0.12),
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(
                        color: MerchantColors.gold.withValues(alpha: 0.28),
                      ),
                    ),
                    clipBehavior: Clip.antiAlias,
                    child: group.logoUrl != null && group.logoUrl!.isNotEmpty
                        ? Image.network(
                            group.logoUrl!,
                            fit: BoxFit.cover,
                            errorBuilder: (_, __, ___) => Icon(
                              Icons.storefront_rounded,
                              size: 18,
                              color: MerchantColors.gold.withValues(alpha: 0.9),
                            ),
                          )
                        : Icon(
                            Icons.storefront_rounded,
                            size: 18,
                            color: MerchantColors.gold.withValues(alpha: 0.9),
                          ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          group.title,
                          style: GoogleFonts.outfit(
                            fontSize: 15,
                            fontWeight: FontWeight.w700,
                            color: MerchantColors.textWhite,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                        if (group.subtitle != null &&
                            group.subtitle!.trim().isNotEmpty) ...[
                          const SizedBox(height: 2),
                          Text(
                            group.subtitle!,
                            style: GoogleFonts.outfit(
                              fontSize: 12,
                              color: MerchantColors.textLightGrey,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ],
                      ],
                    ),
                  ),
                  Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                    decoration: BoxDecoration(
                      color: MerchantColors.gold.withValues(alpha: 0.14),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Text(
                      '${group.promoCount}',
                      style: GoogleFonts.outfit(
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                        color: MerchantColors.gold,
                      ),
                    ),
                  ),
                  const SizedBox(width: 4),
                  Icon(
                    Icons.chevron_right_rounded,
                    color: MerchantColors.textLightGrey.withValues(alpha: 0.8),
                    size: 20,
                  ),
                ],
              ),
            ),
          ),
        ),
        const SizedBox(height: 8),
        ...group.promotions.map((promo) {
          final merchant = merchantsById[promo.merchantId];
          final merchantName = enseigneTitleForMerchant(
            merchant,
            promo.merchantId,
          );
          // For multi-PDV groups, prefer storeLabel under the promo when set.
          final storeLabel = merchant?.storeLabel?.trim() ?? '';
          final nameLine = storeLabel.isNotEmpty &&
                  group.merchantIds.length > 1
              ? storeLabel
              : merchantName;
          return Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: _PromoCard(
              promo: promo,
              merchantName: nameLine,
              onTap: () => onPromotionTap(promo),
            ),
          );
        }),
      ],
    );
  }
}

// ── Promo card (Promotions tab) ───────────────────────────────────────────────

class _PromoCard extends StatelessWidget {
  const _PromoCard({
    required this.promo,
    required this.merchantName,
    required this.onTap,
  });

  final Promotion promo;

  /// Public commerce name — same gold line as alertes cards.
  final String merchantName;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final now = DateTime.now();
    final daysLeft = promo.dateTo.difference(now).inDays + 1;
    final validText = daysLeft == 1 ? 'Expire demain' : 'Valide $daysLeft j';
    final name = merchantName.trim();

    return Container(
      decoration: BoxDecoration(
        color: MerchantColors.bgHeader,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: MerchantColors.gold
              .withValues(alpha: MerchantColors.goldBorderStronger),
          width: 1,
        ),
      ),
      child: Material(
        color: Colors.transparent,
        borderRadius: BorderRadius.circular(14),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(14),
          splashColor: MerchantColors.gold.withValues(alpha: 0.06),
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Row(
              children: [
                // Promo photo when available, generic offer icon otherwise.
                if (promo.imageUrl != null && promo.imageUrl!.isNotEmpty)
                  ClipRRect(
                    borderRadius: BorderRadius.circular(10),
                    child: Image.network(
                      promo.imageUrl!,
                      width: 54,
                      height: 54,
                      fit: BoxFit.cover,
                      errorBuilder: (_, __, ___) => const _PromoFallbackIcon(),
                    ),
                  )
                else
                  const _PromoFallbackIcon(),
                const SizedBox(width: 12),
                // Content
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        promo.title,
                        style: GoogleFonts.outfit(
                          fontSize: 14,
                          fontWeight: FontWeight.w700,
                          color: MerchantColors.textWhite,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                      if (name.isNotEmpty) ...[
                        const SizedBox(height: 3),
                        Text(
                          name,
                          style: GoogleFonts.outfit(
                            fontSize: 12,
                            fontWeight: FontWeight.w500,
                            color: MerchantColors.gold.withValues(alpha: 0.8),
                            height: 1.2,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ],
                      if (promo.subtitle.trim().isNotEmpty) ...[
                        const SizedBox(height: 3),
                        Text(
                          promo.subtitle,
                          style: GoogleFonts.outfit(
                            fontSize: 12,
                            color: MerchantColors.textLightGrey,
                            height: 1.3,
                          ),
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ],
                      const SizedBox(height: 6),
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 8, vertical: 3),
                        decoration: BoxDecoration(
                          color: MerchantColors.gold.withValues(alpha: 0.12),
                          borderRadius: BorderRadius.circular(6),
                          border: Border.all(
                            color: MerchantColors.gold.withValues(alpha: 0.25),
                          ),
                        ),
                        child: Text(
                          validText,
                          style: GoogleFonts.outfit(
                            fontSize: 10,
                            fontWeight: FontWeight.w600,
                            color: MerchantColors.gold,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 6),
                Icon(
                  Icons.chevron_right_rounded,
                  color: MerchantColors.textGrey.withValues(alpha: 0.4),
                  size: 20,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _PromoFallbackIcon extends StatelessWidget {
  const _PromoFallbackIcon();

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 46,
      height: 46,
      decoration: BoxDecoration(
        color: MerchantColors.gold.withValues(alpha: 0.15),
        shape: BoxShape.circle,
      ),
      child: const Icon(
        Icons.local_offer_rounded,
        color: MerchantColors.gold,
        size: 22,
      ),
    );
  }
}

// ── Notification card ──────────────────────────────────────────────────────────

class _NotificationCard extends StatelessWidget {
  const _NotificationCard({
    required this.notification,
    required this.onTap,
  });

  final ClientNotification notification;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final style = _styleFor(notification.type);
    final isUnread = !notification.isRead;

    return Container(
      decoration: BoxDecoration(
        // Unread: slightly brighter card; read: dimmed
        color: isUnread ? MerchantColors.bgHeader : const Color(0xFF0D2438),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: isUnread
              ? MerchantColors.gold.withValues(alpha: 0.4)
              : MerchantColors.gold.withValues(alpha: 0.08),
          width: 1,
        ),
        boxShadow: isUnread
            ? [
                BoxShadow(
                  color: MerchantColors.gold.withValues(alpha: 0.07),
                  blurRadius: 10,
                  offset: const Offset(0, 2),
                ),
              ]
            : null,
      ),
      child: Material(
        color: Colors.transparent,
        borderRadius: BorderRadius.circular(14),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(14),
          splashColor: MerchantColors.gold.withValues(alpha: 0.06),
          highlightColor: MerchantColors.gold.withValues(alpha: 0.04),
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                // ── Type icon bubble ───────────────────────────────────────
                Container(
                  width: 46,
                  height: 46,
                  decoration: BoxDecoration(
                    color: style.bgColor,
                    shape: BoxShape.circle,
                  ),
                  child: Icon(style.icon, color: style.fgColor, size: 22),
                ),
                const SizedBox(width: 12),

                // ── Text content ───────────────────────────────────────────
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // Row 1: notification title + unread dot
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.center,
                        children: [
                          Expanded(
                            child: Text(
                              notification.title,
                              style: GoogleFonts.outfit(
                                fontSize: 14,
                                fontWeight: FontWeight.w700,
                                color: MerchantColors.textWhite,
                                height: 1.3,
                              ),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                          if (isUnread) ...[
                            const SizedBox(width: 8),
                            Container(
                              width: 8,
                              height: 8,
                              decoration: const BoxDecoration(
                                color: MerchantColors.gold,
                                shape: BoxShape.circle,
                              ),
                            ),
                          ],
                        ],
                      ),

                      // Row 2: merchant name
                      const SizedBox(height: 3),
                      Text(
                        notification.merchantName,
                        style: GoogleFonts.outfit(
                          fontSize: 12,
                          fontWeight: FontWeight.w500,
                          color: MerchantColors.gold.withValues(alpha: 0.8),
                          height: 1.2,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),

                      // Row 3: body text
                      const SizedBox(height: 5),
                      Text(
                        notification.body,
                        style: GoogleFonts.outfit(
                          fontSize: 13,
                          color: MerchantColors.textLightGrey,
                          height: 1.45,
                        ),
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                      ),

                      // Row 4: timestamp + type chip
                      const SizedBox(height: 8),
                      Row(
                        children: [
                          Text(
                            _relativeTime(notification.createdAt),
                            style: GoogleFonts.outfit(
                              fontSize: 11,
                              color: MerchantColors.textGrey,
                            ),
                          ),
                          if (notification.type ==
                              ClientNotificationType.promotion) ...[
                            const SizedBox(width: 8),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 7, vertical: 2),
                              decoration: BoxDecoration(
                                color:
                                    MerchantColors.gold.withValues(alpha: 0.12),
                                borderRadius: BorderRadius.circular(6),
                                border: Border.all(
                                  color: MerchantColors.gold
                                      .withValues(alpha: 0.25),
                                ),
                              ),
                              child: Text(
                                'Promotion',
                                style: GoogleFonts.outfit(
                                  fontSize: 10,
                                  fontWeight: FontWeight.w600,
                                  color: MerchantColors.gold,
                                ),
                              ),
                            ),
                          ],
                        ],
                      ),
                    ],
                  ),
                ),

                // ── Chevron ────────────────────────────────────────────────
                const SizedBox(width: 6),
                Icon(
                  Icons.chevron_right_rounded,
                  color: MerchantColors.textGrey.withValues(alpha: 0.4),
                  size: 20,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  _CardStyle _styleFor(ClientNotificationType type) {
    switch (type) {
      case ClientNotificationType.promotion:
        return _CardStyle(
          bgColor: MerchantColors.gold.withValues(alpha: 0.15),
          fgColor: MerchantColors.gold,
          icon: Icons.local_offer_rounded,
        );
      case ClientNotificationType.loyalty:
        return _CardStyle(
          bgColor: const Color(0xFF3B82F6).withValues(alpha: 0.15),
          fgColor: const Color(0xFF60A5FA),
          icon: Icons.star_rounded,
        );
      case ClientNotificationType.auto:
        return _CardStyle(
          bgColor: const Color(0xFF22C55E).withValues(alpha: 0.15),
          fgColor: const Color(0xFF4ADE80),
          icon: Icons.notifications_active_rounded,
        );
      case ClientNotificationType.bonExpiring:
        // Amber matches the in-app "expire bientôt" badge on the
        // reward card so the visual language is consistent across
        // surfaces (loyalty card → push → notifications list).
        return _CardStyle(
          bgColor: const Color(0xFFE8A93C).withValues(alpha: 0.15),
          fgColor: const Color(0xFFE8A93C),
          icon: Icons.warning_amber_rounded,
        );
      case ClientNotificationType.bonExpired:
        return _CardStyle(
          bgColor: Colors.redAccent.withValues(alpha: 0.12),
          fgColor: Colors.redAccent,
          icon: Icons.timer_off_rounded,
        );
    }
  }

  String _relativeTime(DateTime dt) {
    final diff = DateTime.now().difference(dt);
    if (diff.inMinutes < 1) return "À l'instant";
    if (diff.inMinutes < 60) return 'Il y a ${diff.inMinutes} min';
    if (diff.inHours < 24) return 'Il y a ${diff.inHours} h';
    if (diff.inDays == 1) return 'Hier';
    if (diff.inDays < 7) return 'Il y a ${diff.inDays} j';
    return 'Il y a ${(diff.inDays / 7).floor()} sem.';
  }
}

// ── Shimmer skeleton ──────────────────────────────────────────────────────────

class _ShimmerCard extends StatefulWidget {
  const _ShimmerCard();

  @override
  State<_ShimmerCard> createState() => _ShimmerCardState();
}

class _ShimmerCardState extends State<_ShimmerCard>
    with SingleTickerProviderStateMixin {
  late AnimationController _ctrl;
  late Animation<double> _anim;

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 900),
    )..repeat(reverse: true);
    _anim = Tween<double>(begin: 0.3, end: 0.65).animate(
      CurvedAnimation(parent: _ctrl, curve: Curves.easeInOut),
    );
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _anim,
      builder: (_, __) => Opacity(
        opacity: _anim.value,
        child: Container(
          height: 96,
          decoration: BoxDecoration(
            color: MerchantColors.bgHeader,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(
              color: MerchantColors.gold
                  .withValues(alpha: MerchantColors.goldBorderAlpha),
            ),
          ),
          padding: const EdgeInsets.all(14),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              // Circle avatar
              Container(
                width: 46,
                height: 46,
                decoration: const BoxDecoration(
                  color: MerchantColors.bgMain,
                  shape: BoxShape.circle,
                ),
              ),
              const SizedBox(width: 12),
              // Text lines
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    // Title line
                    Container(
                      height: 13,
                      width: 140,
                      decoration: BoxDecoration(
                        color: MerchantColors.bgMain,
                        borderRadius: BorderRadius.circular(6),
                      ),
                    ),
                    const SizedBox(height: 6),
                    // Merchant line
                    Container(
                      height: 10,
                      width: 80,
                      decoration: BoxDecoration(
                        color: MerchantColors.bgMain,
                        borderRadius: BorderRadius.circular(6),
                      ),
                    ),
                    const SizedBox(height: 6),
                    // Body line
                    Container(
                      height: 10,
                      decoration: BoxDecoration(
                        color: MerchantColors.bgMain,
                        borderRadius: BorderRadius.circular(6),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// ── Helpers ───────────────────────────────────────────────────────────────────

class _DateHeader {
  const _DateHeader(this.label);
  final String label;
}

class _CardStyle {
  const _CardStyle({
    required this.bgColor,
    required this.fgColor,
    required this.icon,
  });
  final Color bgColor;
  final Color fgColor;
  final IconData icon;
}
