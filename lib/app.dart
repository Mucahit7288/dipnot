import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'core/router/app_router.dart';
import 'core/theme/app_theme.dart';
import 'data/widget/home_widget_sync_service.dart';
import 'presentation/providers/app_providers.dart';
import 'presentation/widgets/quick_capture_sheet.dart';

class DipnotApp extends ConsumerStatefulWidget {
  const DipnotApp({super.key});

  @override
  ConsumerState<DipnotApp> createState() => _DipnotAppState();
}

class _DipnotAppState extends ConsumerState<DipnotApp>
    with WidgetsBindingObserver {
  StreamSubscription<Uri?>? _widgetClickSub;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    Future.microtask(_syncAll);
    _widgetClickSub = HomeWidgetSyncService.listenForClicks(_handleWidgetUri);
  }

  @override
  void dispose() {
    _widgetClickSub?.cancel();
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      _syncAll();
      ref.invalidate(notificationStatusProvider);
    }
  }

  Future<void> _syncAll() async {
    if (!mounted) return;
    final planner = ref.read(notificationPlannerProvider);
    planner.onPayloadTap = _handleNotificationPayload;
    final store = ref.read(inMemoryStoreProvider);
    await planner.replan(store);
    await HomeWidgetSyncService.sync(store);
    if (mounted) {
      ref.invalidate(notificationStatusProvider);
    }
  }

  void _handleWidgetUri(Uri uri) {
    if (!mounted) return;
    final router = ref.read(appRouterProvider);
    router.go('/today');
    if (uri.host == 'capture') {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        final navCtx = rootNavigatorKey.currentContext;
        if (navCtx != null && navCtx.mounted) {
          showQuickCaptureSheet(navCtx);
        }
      });
    }
  }

  void _handleNotificationPayload(String payload) {
    final router = ref.read(appRouterProvider);
    if (payload.startsWith('alarm:')) {
      final taskId = payload.substring('alarm:'.length);
      router.push('/alarm/$taskId');
      return;
    }
    router.go('/today');
  }

  @override
  Widget build(BuildContext context) {
    final settings = ref.watch(settingsProvider);
    final router = ref.watch(appRouterProvider);

    ref.listen<int>(storeRevisionProvider, (_, _) {
      final store = ref.read(inMemoryStoreProvider);
      ref.read(notificationPlannerProvider).replan(store);
      HomeWidgetSyncService.sync(store);
    });

    return MaterialApp.router(
      title: 'Dipnot',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light(),
      darkTheme: AppTheme.dark(),
      themeMode: settings.themeMode,
      locale: const Locale('tr', 'TR'),
      supportedLocales: const [Locale('tr', 'TR')],
      localizationsDelegates: const [
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      routerConfig: router,
    );
  }
}
