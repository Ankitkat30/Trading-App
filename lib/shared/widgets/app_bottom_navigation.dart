import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';

import 'package:trading_app_021/app/theme/app_colors.dart';
import 'package:trading_app_021/core/utils/app_snackbar.dart';

/// Shell scaffold with a Zomato-style floating bottom navigation bar that hides
/// on scroll-down, reappears on scroll-up, and requires double-back to exit.
class AppBottomNavigationShell extends StatefulWidget {
  const AppBottomNavigationShell({
    super.key,
    required this.navigationShell,
  });

  final StatefulNavigationShell navigationShell;

  @override
  State<AppBottomNavigationShell> createState() =>
      _AppBottomNavigationShellState();
}

class _AppBottomNavigationShellState extends State<AppBottomNavigationShell> {
  final ValueNotifier<bool> _isNavVisible = ValueNotifier<bool>(true);
  DateTime? _lastBackPressedAt;

  @override
  void dispose() {
    _isNavVisible.dispose();
    super.dispose();
  }

  void _handleScroll(UserScrollNotification notification) {
    if (notification.direction == ScrollDirection.reverse &&
        _isNavVisible.value) {
      _isNavVisible.value = false;
    } else if (notification.direction == ScrollDirection.forward &&
        !_isNavVisible.value) {
      _isNavVisible.value = true;
    }
  }

  void _handleBackPress() {
    if (widget.navigationShell.currentIndex != 0) {
      _isNavVisible.value = true;
      widget.navigationShell.goBranch(0);
      return;
    }

    final now = DateTime.now();
    if (_lastBackPressedAt != null &&
        now.difference(_lastBackPressedAt!) <= const Duration(seconds: 2)) {
      SystemNavigator.pop();
      return;
    }

    _lastBackPressedAt = now;
    AppSnackBar.show(context, 'Press back again to exit 021 Trade');
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _handleBackPress();
      },
      child: Scaffold(
        extendBody: true,
        body: NotificationListener<UserScrollNotification>(
          onNotification: (notification) {
            if (notification.metrics.axis == Axis.vertical) {
              _handleScroll(notification);
            }
            return false;
          },
          child: widget.navigationShell,
        ),
        bottomNavigationBar: ValueListenableBuilder<bool>(
          valueListenable: _isNavVisible,
          builder: (context, isVisible, child) {
            return AnimatedSlide(
              offset: isVisible ? Offset.zero : const Offset(0, 1.3),
              duration: const Duration(milliseconds: 240),
              curve: Curves.easeOutCubic,
              child: AnimatedOpacity(
                opacity: isVisible ? 1.0 : 0.0,
                duration: const Duration(milliseconds: 200),
                child: child,
              ),
            );
          },
          child: SafeArea(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 10),
              child: Container(
                decoration: BoxDecoration(
                  color: isDark ? AppColors.darkSurface : AppColors.lightSurface,
                  borderRadius: BorderRadius.circular(28),
                  border: Border.all(
                    color: isDark ? AppColors.darkBorder : AppColors.lightBorder,
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: isDark ? 0.35 : 0.1),
                      blurRadius: 20,
                      offset: const Offset(0, 8),
                    ),
                  ],
                ),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(28),
                  child: NavigationBar(
                    height: 64,
                    elevation: 0,
                    backgroundColor: Colors.transparent,
                    selectedIndex: widget.navigationShell.currentIndex,
                    onDestinationSelected: (index) {
                      _isNavVisible.value = true;
                      widget.navigationShell.goBranch(
                        index,
                        initialLocation:
                            index == widget.navigationShell.currentIndex,
                      );
                    },
                    destinations: const [
                      NavigationDestination(
                        icon: Icon(Icons.candlestick_chart_outlined),
                        selectedIcon: Icon(Icons.candlestick_chart),
                        label: 'Market',
                      ),
                      NavigationDestination(
                        icon: Icon(Icons.bookmark_border_rounded),
                        selectedIcon: Icon(Icons.bookmark_rounded),
                        label: 'Watchlist',
                      ),
                      NavigationDestination(
                        icon: Icon(Icons.pie_chart_outline_rounded),
                        selectedIcon: Icon(Icons.pie_chart_rounded),
                        label: 'Portfolio',
                      ),
                      NavigationDestination(
                        icon: Icon(Icons.receipt_long_outlined),
                        selectedIcon: Icon(Icons.receipt_long_rounded),
                        label: 'Orders',
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
