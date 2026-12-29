import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:paike_assistant/models/countdown_event.dart';
import 'package:paike_assistant/services/widget_bridge.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  const channel = MethodChannel('com.paike.paike_assistant/widget');
  final calls = <MethodCall>[];

  setUp(() {
    calls.clear();
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(channel, (call) async {
      calls.add(call);
      return null;
    });
  });

  tearDown(() {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(channel, null);
  });

  Map<String, Object?> lastArgs() =>
      Map<String, Object?>.from(calls.last.arguments as Map);

  test('pinned countdown keeps priority on the widget', () async {
    final event = CountdownEvent.create(
      title: '期末考试',
      targetDate: '2027-01-01',
      pinToWidget: true,
    );
    await WidgetBridge.syncHolidayCountdown(
      now: DateTime(2026, 12, 29),
      countdowns: [event],
    );

    expect(lastArgs()['name'], '期末考试');
    expect(lastArgs()['target_year'], 2027);
    expect(lastArgs()['target_month'], 1);
    expect(lastArgs()['target_day'], 1);
  });

  test('pinned countdown wins even when a nearer holiday exists', () async {
    final event = CountdownEvent.create(
      title: '毕业典礼',
      targetDate: '2027-06-01',
      pinToWidget: true,
    );
    await WidgetBridge.syncHolidayCountdown(
      now: DateTime(2026, 12, 29),
      countdowns: [event],
    );

    // 元旦（2027-01-01）更近，但置顶的倒计时优先展示。
    expect(lastArgs()['name'], '毕业典礼');
    expect(lastArgs()['target_year'], 2027);
    expect(lastArgs()['target_month'], 6);
    expect(lastArgs()['target_day'], 1);
  });

  test('unpinned countdown shows when it is the nearest one', () async {
    final event = CountdownEvent.create(
      title: '汇报演出',
      targetDate: '2026-12-30',
    );
    await WidgetBridge.syncHolidayCountdown(
      now: DateTime(2026, 12, 29),
      countdowns: [event],
    );

    expect(lastArgs()['name'], '汇报演出');
    expect(lastArgs()['target_year'], 2026);
    expect(lastArgs()['target_month'], 12);
    expect(lastArgs()['target_day'], 30);
    // 下一个展示项是元旦。
    expect(lastArgs()['next_name'], '元旦');
    expect(lastArgs()['next_year'], 2027);
    expect(lastArgs()['next_month'], 1);
    expect(lastArgs()['next_day'], 1);
  });

  test('nearest holiday wins over a farther unpinned countdown', () async {
    final event = CountdownEvent.create(
      title: '散学礼',
      targetDate: '2027-01-10',
    );
    await WidgetBridge.syncHolidayCountdown(
      now: DateTime(2026, 12, 29),
      countdowns: [event],
    );

    expect(lastArgs()['name'], '元旦');
    expect(lastArgs()['target_year'], 2027);
    // 元旦之后最近的展示项是这条倒计时（腊八节 2027-01-15 在其后）。
    expect(lastArgs()['next_name'], '散学礼');
    expect(lastArgs()['next_month'], 1);
    expect(lastArgs()['next_day'], 10);
  });

  test('shows pinned countdown for a repeating lunar event after it passed',
      () async {
    // 2026-02-17 为农历正月初一；在 2027-03-01 时下一次应为 2028-01-26。
    final event = CountdownEvent.create(
      title: '农历生日',
      targetDate: '2026-02-17',
      pinToWidget: true,
      repeatMode: CountdownRepeatMode.lunar,
    );
    await WidgetBridge.syncHolidayCountdown(
      now: DateTime(2027, 3, 1),
      countdowns: [event],
    );

    expect(lastArgs()['name'], '农历生日');
    expect(lastArgs()['target_year'], 2028);
    expect(lastArgs()['target_month'], 1);
    expect(lastArgs()['target_day'], 26);
  });

  test('falls back to holiday when there is no countdown', () async {
    await WidgetBridge.syncHolidayCountdown(
      now: DateTime(2026, 12, 29),
      countdowns: const [],
    );

    expect(lastArgs()['name'], '元旦');
    expect(lastArgs()['target_year'], 2027);
    // 元旦之后最近的展示项是腊八节（2027-01-15）。
    expect(lastArgs()['next_name'], '腊八节');
    expect(lastArgs()['next_month'], 1);
    expect(lastArgs()['next_day'], 15);
  });

  test('does not overwrite widget when countdowns cannot be loaded', () async {
    await WidgetBridge.syncHolidayCountdown(now: DateTime(2026, 12, 29));
    // 测试环境无 sqflite 插件，读取失败时应跳过同步而不是写成节假日。
    expect(calls, isEmpty);
  });
}
