import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'core/router/app_router.dart';
import 'core/theme/app_theme.dart';
import 'presentation/providers/app_providers.dart';

class DipnotApp extends ConsumerStatefulWidget {
  const DipnotApp({super.key});

  @override
  ConsumerState<DipnotApp> createState() => _DipnotAppState();
}

class _DipnotAppState extends ConsumerState<DipnotApp>
    with WidgetsBindingObserver {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    Future.microtask(_syncNotifications);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      _syncNotifications();
      ref.invalidate(notificationStatusProvider);
    }
  }

  Future<void> _syncNotifications() async {
    if (!mounted) return;
    final planner = ref.read(notificationPlannerProvider);
    planner.onPayloadTap = _handleNotificationPayload;
    final store = ref.read(inMemoryStoreProvider);
    await planner.replan(store);
    if (mounted) {
      ref.invalidate(notificationStatusProvider);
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
      final planner = ref.read(notificationPlannerProvider);
      planner.replan(ref.read(inMemoryStoreProvider));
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
