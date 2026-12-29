import 'package:flutter_test/flutter_test.dart';
import 'package:paike_assistant/state/app_providers.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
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
