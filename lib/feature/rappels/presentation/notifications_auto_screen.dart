import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../../core/infrastructure/firebase_providers.dart';
import '../../../core/shared/constants/merchant_colors.dart';
import '../../../core/shared/widgets/snackbar.dart';
import '../../client_notification/domain/entities/client_notification.dart';
import '../../client_notification/infrastructure/client_notification_repository_provider.dart';
import '../../storefront/application/providers.dart' as storefront_providers;
import '../application/providers.dart' as rappels_providers;
import '../domain/auto_notification_triggers.dart';
import '../domain/entities/active_notification.dart';
import 'widgets/active_notifications_list.dart';
import 'widgets/audience_section.dart';
import 'widgets/edit_notification_help_card.dart';
import 'widgets/auto_notification_health_panel.dart';
import 'widgets/compose_section.dart';
import 'widgets/step_header.dart';
import 'widgets/trigger_grid.dart';
import '../../../core/shared/widgets/back_button.dart';
import '../../../core/shared/widgets/coachmark_tour.dart';
import '../../../core/shared/widgets/yuztoo_gradient_title.dart';

part 'notifications_auto_screen.part.dart';

/// Notifications automatiques screen – all data saved to Firestore.
class NotificationsAutoScreen extends ConsumerStatefulWidget {
  final VoidCallback? onBack;

  const NotificationsAutoScreen({super.key, this.onBack});

  @override
  ConsumerState<NotificationsAutoScreen> createState() =>
      _NotificationsAutoScreenState();
}

class _NotificationsAutoScreenState
    extends ConsumerState<NotificationsAutoScreen> {
  final TextEditingController _textCtrl = TextEditingController();
  final ScrollController _scrollCtrl = ScrollController();

  int _clientSelection = 0;
  int _selectedTrigger = 0;
  List<String> _targetSegments = const [];
  int? _editingIndex;
  ActiveNotification? _editingNotification;

  // Coachmark targets (page guide + edit guide).
  final GlobalKey _listKey = GlobalKey();
  final GlobalKey _formKey = GlobalKey();
  final GlobalKey _healthKey = GlobalKey();
  final GlobalKey _composeKey = GlobalKey();
  final GlobalKey _audienceKey = GlobalKey();
  final GlobalKey _triggerKey = GlobalKey();
  final GlobalKey _saveKey = GlobalKey();
  CoachmarkTourHandle? _editTour;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      unawaited(_maybeAutoShowPageGuide());
    });
  }

  @override
  void dispose() {
    _editTour?.dismiss();
    _textCtrl.dispose();
    _scrollCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final storefrontAsync = ref.watch(storefront_providers.storefrontProvider);
    // `.value` rethrows a failed load: the whole screen became an error box.
    final merchantId = storefrontAsync.valueOrNull?.id;
    final notificationsAsync = merchantId != null
        ? ref.watch(rappels_providers.autoNotificationsProvider(merchantId))
        : const AsyncValue<List<ActiveNotification>>.data([]);

    return _buildNotificationsAutoRoot(merchantId, notificationsAsync);
  }

  void _withSetState(VoidCallback fn) {
    if (!mounted) return;
    setState(fn);
  }

  void _onClientSelectionChanged(int v) {
    _withSetState(() {
      _clientSelection = v;
      if (v == 0)
        _targetSegments = const []; // reset segments when switching to "Tous"
    });
  }

  void _onTriggerSelected(int i) {
    _withSetState(() => _selectedTrigger = i);
  }

  void _onSegmentToggled(String segment) {
    _withSetState(() {
      final list = List<String>.from(_targetSegments);
      list.contains(segment) ? list.remove(segment) : list.add(segment);
      _targetSegments = list;
    });
  }
}
