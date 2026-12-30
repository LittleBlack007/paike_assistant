import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:paike_assistant/router/app_router.dart';
import 'package:paike_assistant/services/widget_bridge.dart';
import 'package:paike_assistant/state/app_providers.dart';
import 'package:paike_assistant/theme/app_theme.dart';
import 'package:paike_assistant/utils/date_utils.dart';

class PaikeApp extends ConsumerStatefulWidget {
  const PaikeApp({super.key});

  @override
  ConsumerState<PaikeApp> createState() => _PaikeAppState();
}

class _PaikeAppState extends ConsumerState<PaikeApp>
    with WidgetsBindingObserver {
  DateTime? _lastSyncDay;
  bool _syncing = false;
  bool _syncPending = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    // 复用页面的查询结果。listenManual 会随 ConsumerState 自动解除订阅。
    ref.listenManual(countdownsProvider, (_, next) {
      if (!next.isLoading && !next.hasError) _syncWidget();
    }, fireImmediately: true);
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      if (!mounted) return;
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
    if (state != AppLifecycleState.resumed) return;
    final last = _lastSyncDay;
    if (last != null && DateUtilsX.sameDay(last, DateTime.now())) return;
    final events = ref.read(countdownsProvider);
    if (events.isLoading || _syncing) return;
    if (last != null || events.hasError) {
      // 跨天后同时刷新日历和倒计时列表，读取失败则在下次回前台时重试。
      ref.invalidate(countdownsProvider);
    } else {
      _syncWidget();
    }
  }

  Future<void> _syncWidget() async {
    if (_syncing) {
      _syncPending = true;
      return;
    }
    final events = ref.read(countdownsProvider).asData?.value;
    if (events == null) return;
    _syncing = true;
    final now = DateTime.now();
    final success = await WidgetBridge.syncHolidayCountdown(
      now: now,
      countdowns: events,
    );
    if (!mounted) return;
    _syncing = false;
    _lastSyncDay = success ? now : null;
    // 发送期间有多次修改，只补发最后一次的内容。
    if (_syncPending) {
      _syncPending = false;
      _syncWidget();
    }
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp.router(
      title: '排课',
      locale: const Locale('zh', 'CN'),
      supportedLocales: const [Locale('zh', 'CN')],
      localizationsDelegates: GlobalMaterialLocalizations.delegates,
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
