import 'dart:async';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'core/auth/authorization_policy.dart';
import 'core/theme/app_theme.dart';
import 'data/services/firebase_hybrid_service.dart';
import 'data/services/local_notification_service.dart';
import 'ui/screens/owner/owner_main_screen.dart';
import 'ui/screens/splash/splash_screen.dart';
import 'ui/screens/user/user_main_screen.dart';
import 'ui/view_models/foodview_ui_state.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await FirebaseHybridService.instance.initialize();
  await LocalNotificationService.instance.initialize();
  runApp(
    ChangeNotifierProvider(
      create: (_) => FoodViewUiState(),
      child: const FoodViewApp(),
    ),
  );
}

class FoodViewApp extends StatefulWidget {
  const FoodViewApp({super.key});

  @override
  State<FoodViewApp> createState() => _FoodViewAppState();
}

class _FoodViewAppState extends State<FoodViewApp> {
  final GlobalKey<NavigatorState> _navigatorKey = GlobalKey<NavigatorState>();

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      navigatorKey: _navigatorKey,
      title: 'FoodView - Pemrograman Mobile C',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.lightTheme,
      builder: (context, child) {
        return _PushBannerOverlay(
          navigatorKey: _navigatorKey,
          child: child ?? const SizedBox.shrink(),
        );
      },
      home: const _RootFlowContainer(),
    );
  }
}

class _PushBannerOverlay extends StatefulWidget {
  final GlobalKey<NavigatorState> navigatorKey;
  final Widget child;

  const _PushBannerOverlay({
    required this.navigatorKey,
    required this.child,
  });

  @override
  State<_PushBannerOverlay> createState() => _PushBannerOverlayState();
}

class _PushBannerOverlayState extends State<_PushBannerOverlay> {
  StreamSubscription<PushNotificationEvent>? _pushSub;
  StreamSubscription<String?>? _localNotifTapSub;
  PushNotificationEvent? _activeBanner;
  Timer? _bannerTimer;

  @override
  void initState() {
    super.initState();
    _pushSub = FirebaseHybridService.instance.pushStream.listen((event) {
      if (!mounted) return;
      if (event.targetScreen == 'owner_notifications') {
        final state = context.read<FoodViewUiState>();
        if (state.activeRole != AppActiveRole.pemilikRestoran) {
          return;
        }
      }
      _bannerTimer?.cancel();
      setState(() => _activeBanner = event);
      _bannerTimer = Timer(const Duration(seconds: 4), () {
        if (mounted) setState(() => _activeBanner = null);
      });
    });

    _localNotifTapSub =
        LocalNotificationService.instance.tapPayloadStream.listen((payload) {
      if (!mounted) return;
      if (payload == 'owner_notifications') {
        _openOwnerNotifications();
      }
    });
  }

  void _openOwnerNotifications() {
    context.read<FoodViewUiState>().setOwnerTabIndex(0);
    widget.navigatorKey.currentState?.popUntil((route) => route.isFirst);
  }

  @override
  void dispose() {
    _pushSub?.cancel();
    _localNotifTapSub?.cancel();
    _bannerTimer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Stack(
      children: [
        widget.child,
        if (_activeBanner != null)
          Positioned(
            top: 12,
            left: 16,
            right: 16,
            child: SafeArea(
              child: Material(
                color: Colors.transparent,
                child: InkWell(
                  borderRadius: BorderRadius.circular(12),
                  onTap: () {
                    final target = _activeBanner?.targetScreen;
                    setState(() => _activeBanner = null);
                    if (target == 'owner_notifications') {
                      _openOwnerNotifications();
                    }
                  },
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 10,
                    ),
                    decoration: BoxDecoration(
                      color: AppColors.primaryGreen,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: AppColors.primaryOrange),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withAlpha(45),
                          blurRadius: 10,
                          offset: const Offset(0, 4),
                        ),
                      ],
                    ),
                    child: Row(
                      children: [
                        const Icon(
                          Icons.notifications_active_rounded,
                          color: AppColors.primaryOrange,
                          size: 20,
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Text(
                                _activeBanner!.title,
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 12,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                              Text(
                                _activeBanner!.body,
                                style: const TextStyle(
                                  color: Colors.white70,
                                  fontSize: 11,
                                ),
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ],
                          ),
                        ),
                        IconButton(
                          onPressed: () => setState(() => _activeBanner = null),
                          icon: const Icon(
                            Icons.close_rounded,
                            size: 16,
                            color: Colors.white70,
                          ),
                          padding: EdgeInsets.zero,
                          constraints: const BoxConstraints(),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
      ],
    );
  }
}

class _RootFlowContainer extends StatefulWidget {
  const _RootFlowContainer();

  @override
  State<_RootFlowContainer> createState() => _RootFlowContainerState();
}

class _RootFlowContainerState extends State<_RootFlowContainer> {
  bool _showSplash = true;

  @override
  Widget build(BuildContext context) {
    if (_showSplash) {
      return FoodViewSplashScreen(
        onFinished: () => setState(() => _showSplash = false),
      );
    }

    final state = context.watch<FoodViewUiState>();

    // Langsung menampilkan layar utama bersih tanpa bar switcher tambahan di atas header!
    return (state.activeRole == AppActiveRole.pemilikRestoran &&
            state.hasPermission(AppPermission.accessOwnerDashboard))
        ? const OwnerMainScreen()
        : const UserMainScreen();
  }
}
