import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:paike_assistant/router/app_router.dart';
import 'package:paike_assistant/state/app_providers.dart';
import 'package:paike_assistant/theme/app_theme.dart';

class PaikeApp extends ConsumerStatefulWidget {
  const PaikeApp({super.key});

  @override
  ConsumerState<PaikeApp> createState() => _PaikeAppState();
}

class _PaikeAppState extends ConsumerState<PaikeApp> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      await ref.read(repositoryProvider).seedIfEmpty();
      if (mounted) refreshData(ref);
    });
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp.router(
      title: '排课助手',
      theme: AppTheme.light(),
      routerConfig: ref.watch(appRouterProvider),
      debugShowCheckedModeBanner: false,
    );
  }
}
