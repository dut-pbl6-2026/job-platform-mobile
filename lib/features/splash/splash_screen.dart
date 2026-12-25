import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../core/router/app_router.dart';
import '../../core/services/push_notification_service.dart';
import '../../core/session/auth_session.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/vialo_brand.dart';
import '../auth/data/repositories/api_auth_repository.dart';

/// Splash Screen - Shows app logo with fade-in animation,
/// then navigates based on authentication state after init.
class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen>
    with SingleTickerProviderStateMixin {
  late final AnimationController _animationController;
  late final Animation<double> _fadeAnimation;
  late final Animation<double> _scaleAnimation;

  @override
  void initState() {
    super.initState();

    _animationController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1500),
    );

    _fadeAnimation = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(
        parent: _animationController,
        curve: const Interval(0.0, 0.6, curve: Curves.easeOut),
      ),
    );

    _scaleAnimation = Tween<double>(begin: 0.8, end: 1.0).animate(
      CurvedAnimation(
        parent: _animationController,
        curve: const Interval(0.0, 0.6, curve: Curves.easeOutBack),
      ),
    );

    _animationController.forward();

    _navigateAfterInit();
  }

  /// Restore and validate the stored session within cold-start SLA (< 3s, PERF-05).
  Future<void> _navigateAfterInit() async {
    await Future.wait([
      _restoreSession(),
      Future<void>.delayed(const Duration(milliseconds: 800)),
    ]);
    if (mounted) {
      final isValidSession =
          AuthSession.instance.isAuthenticated &&
          AuthSession.instance.resolvedRole != null;
      final destination = isValidSession ? AppRoutes.home : AppRoutes.login;
      context.go(destination);
      if (isValidSession) {
        final pendingRoute = PushNotificationService.instance
            .consumePendingRoute();
        if (pendingRoute != null && pendingRoute != AppRoutes.home) {
          context.push(pendingRoute);
        }
      }
    }
  }

  Future<void> _restoreSession() async {
    await AuthSession.instance.load();
    await ApiAuthRepository().validateRestoredSession();
  }

  @override
  void dispose() {
    _animationController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: context.palette.surface,
      body: Center(
        child: AnimatedBuilder(
          animation: _animationController,
          builder: (context, child) {
            return FadeTransition(
              opacity: _fadeAnimation,
              child: ScaleTransition(
                scale: _scaleAnimation,
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const VialoLogo(height: 56),

                    const SizedBox(height: 8),

                    // Tagline
                    Text(
                      'Nền tảng Việc làm Việt Nam',
                      style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                        color: context.palette.muted,
                        letterSpacing: 0.5,
                      ),
                    ),

                    const SizedBox(height: 48),

                    // Loading indicator
                    SizedBox(
                      width: 32,
                      height: 32,
                      child: CircularProgressIndicator(
                        strokeWidth: 3,
                        valueColor: AlwaysStoppedAnimation<Color>(
                          context.palette.accent.withValues(alpha: 0.6),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}
