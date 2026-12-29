import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:paike_assistant/router/app_router.dart';
import 'package:paike_assistant/services/widget_bridge.dart';
import 'package:paike_assistant/state/app_providers.dart';
import 'package:paike_assistant/theme/app_theme.dart';

class PaikeApp extends ConsumerStatefulWidget {
  const PaikeApp({super.key});

  @override
  ConsumerState<PaikeApp> createState() => _PaikeAppState();
}

class _PaikeAppState extends ConsumerState<PaikeApp>
    with WidgetsBindingObserver {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      await ref.read(repositoryProvider).seedIfEmpty();
      if (mounted) refreshData(ref);
    });
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      WidgetBridge.syncHolidayCountdown();
    }
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp.router(
      title: '排课',
      theme: AppTheme.light(),
      routerConfig: ref.watch(appRouterProvider),
      debugShowCheckedModeBanner: false,
      builder: (context, child) => DecoratedBox(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [
              Color(0xFFF8F9FF),
              Color(0xFFF0F4FF),
              Color(0xFFF7F3FF),
            ],
          ),
        ),
        child: child ?? const SizedBox.shrink(),
      ),
    );
  }
}
