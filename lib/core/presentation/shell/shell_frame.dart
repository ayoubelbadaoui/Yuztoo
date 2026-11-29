// Shell frame: system bars, back handling, safe area and bottom nav around
// the shell body. The body (keyed switcher + overlays) is built and owned by
// the shell State so its GlobalKey / per-screen keys keep their lifetime.
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../navigation/shell_chrome.dart';
import '../../shared/widgets/edge_swipe_back.dart';

class ShellFrame extends StatelessWidget {
  const ShellFrame({
    super.key,
    required this.chrome,
    required this.body,
    required this.canEdgeSwipeBack,
    required this.onSystemBack,
    this.bottomNavigationBar,
  });

  final ShellChrome chrome;

  /// Assembled shell body; its identity (keys) is the caller's.
  final Widget body;
  final bool canEdgeSwipeBack;

  /// System back / predictive back (`didPop`) and edge swipe (`false`).
  final void Function(bool didPop) onSystemBack;
  final Widget? bottomNavigationBar;

  @override
  Widget build(BuildContext context) {
    // IMPORTANT: Use AnnotatedRegion (not SystemChrome.setSystemUIOverlayStyle
    // in build), so screens that provide their own overlay style (e.g.
    // OTP/Login dark screens) are not overridden.
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: chrome.overlayStyle,
      child: PopScope(
        canPop: false,
        onPopInvokedWithResult: (didPop, _) => onSystemBack(didPop),
        child: Scaffold(
          backgroundColor: chrome.scaffoldBackground,
          body: Builder(
            builder: (context) {
              final topInset = MediaQuery.of(context).padding.top;

              // No bottom padding here – same as profile. Each screen adds its
              // own scroll padding so content stays above the nav. Avoids the
              // visible square/band at the bottom.
              final content = EdgeSwipeBack(
                enabled: canEdgeSwipeBack,
                onBack: () => onSystemBack(false),
                child: body,
              );

              return Stack(
                children: [
                  if (topInset > 0)
                    Positioned(
                      top: 0,
                      left: 0,
                      right: 0,
                      height: topInset,
                      child: Container(color: chrome.statusBarColor),
                    ),
                  chrome.screenHandlesSafeArea
                      ? content
                      : SafeArea(
                          bottom: false,
                          child: content,
                        ),
                ],
              );
            },
          ),
          bottomNavigationBar: bottomNavigationBar,
        ),
      ),
    );
  }
}
