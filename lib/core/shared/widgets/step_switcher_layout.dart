import 'package:flutter/widgets.dart';

/// [AnimatedSwitcher.layoutBuilder] for step-by-step flows (onboarding).
///
/// Same stack as the default layout, but the step that is fading out ignores
/// taps. Otherwise a quick double tap on « Suivant » lands on the previous
/// step's button during the 250 ms transition and skips a step.
Widget stepSwitcherLayout(Widget? currentChild, List<Widget> previousChildren) {
  return Stack(
    alignment: Alignment.center,
    children: <Widget>[
      for (final child in previousChildren) IgnorePointer(child: child),
      if (currentChild != null) currentChild,
    ],
  );
}

/// [AnimatedSwitcher.transitionBuilder] to pair with [stepSwitcherLayout]:
/// the default fade, but the step that is fading IN ignores taps until it is
/// fully shown. Its button can sit where the previous step's button was, so
/// a fast second tap would otherwise skip the new step.
Widget stepSwitcherTransition(Widget child, Animation<double> animation) {
  return _IgnoreUntilShown(
    animation: animation,
    child: FadeTransition(opacity: animation, child: child),
  );
}

class _IgnoreUntilShown extends StatefulWidget {
  const _IgnoreUntilShown({required this.animation, required this.child});

  final Animation<double> animation;
  final Widget child;

  @override
  State<_IgnoreUntilShown> createState() => _IgnoreUntilShownState();
}

class _IgnoreUntilShownState extends State<_IgnoreUntilShown> {
  @override
  void initState() {
    super.initState();
    widget.animation.addStatusListener(_onStatus);
  }

  @override
  void didUpdateWidget(_IgnoreUntilShown old) {
    super.didUpdateWidget(old);
    if (old.animation != widget.animation) {
      old.animation.removeStatusListener(_onStatus);
      widget.animation.addStatusListener(_onStatus);
    }
  }

  @override
  void dispose() {
    widget.animation.removeStatusListener(_onStatus);
    super.dispose();
  }

  void _onStatus(AnimationStatus _) {
    if (mounted) setState(() {});
  }

  @override
  Widget build(BuildContext context) => IgnorePointer(
        ignoring: !widget.animation.isCompleted,
        child: widget.child,
      );
}
