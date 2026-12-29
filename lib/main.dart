import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:paike_assistant/app.dart';
import 'package:paike_assistant/services/widget_bridge.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await WidgetBridge.syncHolidayCountdown();
  runApp(const ProviderScope(child: PaikeApp()));
}
