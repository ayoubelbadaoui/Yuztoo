import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../../core/presentation/responsive_scroll_body.dart';
import '../../../core/shared/constants/merchant_colors.dart';
import '../../../types.dart';
import 'widgets/role_selection_header.dart';
import 'widgets/merchant_view.dart';
import 'widgets/client_view.dart';
import 'widgets/login_link.dart';

/// Role selection screen - first screen for unauthenticated users
class RoleSelectionScreen extends StatefulWidget {
  const RoleSelectionScreen({
    super.key,
    required this.onSelectRole,
    this.initialRole,
    this.onRoleChanged,
    this.onLogin,
    this.onSignup,
    this.onGuestDiscover,
    this.onScanQr,
  });

  final ValueChanged<UserRole> onSelectRole;
  final UserRole? initialRole;
  final ValueChanged<UserRole>? onRoleChanged;
  final ValueChanged<UserRole>? onLogin;
  final ValueChanged<UserRole>? onSignup;
  /// Navigate to discovery screen without authenticating.
  final VoidCallback? onGuestDiscover;
  /// Open the QR scanner directly (no account required).
  final VoidCallback? onScanQr;

  @override
  State<RoleSelectionScreen> createState() => _RoleSelectionScreenState();
}

class _RoleSelectionScreenState extends State<RoleSelectionScreen> {
  late UserRole _selectedRole;
  // isScanning is always false now — QR scanner opens immediately via onScanQr.
  final bool _isScanning = false;

  @override
  void initState() {
    super.initState();
    _selectedRole = widget.initialRole ?? UserRole.client;
  }

  void _handleScan() {
    // If the shell provides a direct QR scanner callback, use it.
    if (widget.onScanQr != null) {
      widget.onScanQr!();
      return;
    }
    // Fallback: navigate to client login (original behaviour).
    widget.onSelectRole(UserRole.client);
  }

  void _handleDiscover() {
    widget.onSelectRole(UserRole.merchant);
  }

  void _handleMerchantLogin() {
    // Navigate to login specifically for merchant role
    // This is called from the "Se connecter" button in merchant view
    // Use onLogin callback if provided, otherwise fallback to onSelectRole
    if (widget.onLogin != null) {
      widget.onLogin!(UserRole.merchant);
    } else {
      widget.onSelectRole(UserRole.merchant);
    }
  }

  void _handleClientLogin() {
    if (widget.onLogin != null) {
      widget.onLogin!(UserRole.client);
      return;
    }
    widget.onSelectRole(UserRole.client);
  }

  void _handleClientSignup() {
    if (widget.onSignup != null) {
      widget.onSignup!(UserRole.client);
      return;
    }
    widget.onSelectRole(UserRole.client);
  }

  @override
  Widget build(BuildContext context) {
    return AnnotatedRegion<SystemUiOverlayStyle>(
        value: const SystemUiOverlayStyle(
        statusBarColor: MerchantColors.bgMain,
        statusBarIconBrightness: Brightness.light,
        statusBarBrightness: Brightness.dark,
        systemNavigationBarColor: MerchantColors.bgMain,
        systemNavigationBarIconBrightness: Brightness.light,
      ),
      child: Scaffold(
        backgroundColor: MerchantColors.bgMain,
        body: SafeArea(
          child: DefaultTextStyle.merge(
            style: const TextStyle(decoration: TextDecoration.none),
            // The login link is pinned under the scrolling content: on a
            // standard 6.5" Android screen the content is taller than the
            // view, and the link used to start below the fold, half hidden
            // above the navigation bar.
            child: Column(
              children: [
                Expanded(
                  child: ResponsiveScrollBody(
            horizontalPadding: 24,
            verticalPadding: 8,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                RoleSelectionHeader(
                  selectedRole: _selectedRole,
                  onRoleChanged: (UserRole role) {
                    setState(() => _selectedRole = role);
                    // Sync with parent to preserve selection (without navigating)
                    widget.onRoleChanged?.call(role);
                  },
                ),
                const SizedBox(height: 16),
                // Cross-fade the role content and let the height follow
                // smoothly: it used to swap instantly and make the page jump.
                AnimatedSize(
                  duration: const Duration(milliseconds: 280),
                  curve: Curves.easeOutCubic,
                  alignment: Alignment.topCenter,
                  child: AnimatedSwitcher(
                    duration: const Duration(milliseconds: 220),
                    switchInCurve: Curves.easeOut,
                    switchOutCurve: Curves.easeIn,
                    layoutBuilder: (current, previous) => Stack(
                      alignment: Alignment.topCenter,
                      children: [
                        for (final p in previous) IgnorePointer(child: p),
                        if (current != null) current,
                      ],
                    ),
                    child: _selectedRole == UserRole.merchant
                        ? MerchantView(
                            key: const ValueKey('merchant'),
                            onDiscover: _handleDiscover,
                            onLogin: _handleMerchantLogin,
                          )
                        : ClientView(
                            key: const ValueKey('client'),
                            isScanning: _isScanning,
                            onScan: _handleScan,
                            onCreateAccount: _handleClientSignup,
                            onGuestDiscover: widget.onGuestDiscover,
                          ),
                  ),
                ),
              ],
            ),
                  ),
                ),
                // Both roles share the same "already have account?" link.
                Padding(
                  padding: const EdgeInsets.fromLTRB(24, 8, 24, 12),
                  child: LoginLink(
                    onTap: _selectedRole == UserRole.client
                        ? _handleClientLogin
                        : () {
                            if (widget.onLogin != null) {
                              widget.onLogin!(_selectedRole);
                            } else {
                              widget.onSelectRole(_selectedRole);
                            }
                          },
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
