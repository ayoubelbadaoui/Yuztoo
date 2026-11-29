import 'package:flutter/widgets.dart';

/// Scrolls its enclosing [Scrollable] so [child] stays on screen while the
/// soft keyboard is open — for a form's primary button (« Suivant ») that
/// would otherwise end up behind the keyboard.
///
/// Reacts to keyboard size changes only; scrolling the form by hand is left
/// alone. Scrolls as little as possible (the child's bottom edge is kept at
/// the bottom of the visible area), so the field being typed in stays in
/// view above it on ordinary phones.
class KeepVisibleAboveKeyboard extends StatefulWidget {
  const KeepVisibleAboveKeyboard({super.key, required this.child});

  final Widget child;

  @override
  State<KeepVisibleAboveKeyboard> createState() =>
      _KeepVisibleAboveKeyboardState();
}

class _KeepVisibleAboveKeyboardState extends State<KeepVisibleAboveKeyboard>
    with WidgetsBindingObserver {
  double _lastKeyboard = 0;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    WidgetsBinding.instance.addPostFrameCallback((_) => _reveal());
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeMetrics() {
    // Layout reflects the new keyboard size only on the next frame.
    WidgetsBinding.instance.addPostFrameCallback((_) => _reveal());
  }

  void _reveal() {
    if (!mounted) return;
    // A Scaffold strips viewInsets from its body's MediaQuery, so read the
    // keyboard from the view itself.
    final keyboard = View.of(context).viewInsets.bottom;
    final grew = keyboard > _lastKeyboard;
    _lastKeyboard = keyboard;
    if (keyboard <= 0 || !grew) return;
    Scrollable.ensureVisible(
      context,
      alignmentPolicy: ScrollPositionAlignmentPolicy.keepVisibleAtEnd,
    );
  }

  @override
  Widget build(BuildContext context) => widget.child;
}
