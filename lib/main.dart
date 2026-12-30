import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:paike_assistant/app.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  // 注意：runApp 之前不要 await 任何平台调用（数据库、小组件同步等）。
  // 一旦该调用卡住或抛错，runApp 永远不会执行，App 就会一直白屏。
  // PaikeApp 监听倒计时加载结果并异步同步桌面小组件。
  runApp(const ProviderScope(child: PaikeApp()));
}
