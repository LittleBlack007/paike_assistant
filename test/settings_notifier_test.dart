import 'package:flutter_test/flutter_test.dart';
import 'package:paike_assistant/state/app_providers.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  test('初始化结束前修改机构不会覆盖已保存的姓名和提醒', () async {
    SharedPreferences.setMockInitialValues({
      'teacher_name': '原老师',
      'reminder_minutes': 30,
    });
    final notifier = SettingsNotifier();
    addTearDown(notifier.dispose);
    await notifier.updateProfile(orgName: '新机构');
    expect(notifier.state.teacherName, '原老师');
    expect(notifier.state.reminderMinutes, 30);
    expect((await SharedPreferences.getInstance()).getString('teacher_name'),
        '原老师');
  });

  test('连续保存多个设置保留不同字段的修改，同一字段以最后一次为准', () async {
    SharedPreferences.setMockInitialValues({});
    final notifier = SettingsNotifier();
    addTearDown(notifier.dispose);
    await Future.wait([
      notifier.updateProfile(teacherName: '王老师'),
      notifier.updateProfile(orgName: '钢琴教室'),
      notifier.setReminderMinutes(30),
      notifier.setReminderMinutes(0),
      notifier.setCloudBackup(true),
    ]);
    expect(notifier.state.teacherName, '王老师');
    expect(notifier.state.orgName, '钢琴教室');
    expect(notifier.state.reminderMinutes, 0);
    expect(notifier.state.cloudBackupEnabled, isTrue);
  });

  test('updateProfile allows updating only the organization', () async {
    SharedPreferences.setMockInitialValues({});
    final notifier = SettingsNotifier();
    addTearDown(notifier.dispose);

    await notifier.updateProfile(orgName: '新机构');

    expect(notifier.state.teacherName, '小飞侠');
    expect(notifier.state.orgName, '新机构');
  });

  test('blank teacher names keep the previous value', () async {
    SharedPreferences.setMockInitialValues({
      'teacher_name': '原老师',
      'org_name': '原机构',
    });
    final notifier = SettingsNotifier();
    addTearDown(notifier.dispose);
    await Future<void>.delayed(const Duration(milliseconds: 20));

    await notifier.updateProfile(teacherName: '  ');

    expect(notifier.state.teacherName, '原老师');
    expect(notifier.state.orgName, '原机构');
  });
}
