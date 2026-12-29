import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:paike_assistant/data/app_database.dart';
import 'package:paike_assistant/data/app_repository.dart';
import 'package:paike_assistant/models/app_group.dart';
import 'package:paike_assistant/models/app_settings.dart';
import 'package:paike_assistant/models/countdown_event.dart';
import 'package:paike_assistant/models/course_template.dart';
import 'package:paike_assistant/models/lesson.dart';
import 'package:paike_assistant/models/student.dart';
import 'package:paike_assistant/services/widget_bridge.dart';
import 'package:paike_assistant/utils/date_utils.dart';
import 'package:shared_preferences/shared_preferences.dart';

final appDatabaseProvider =
    Provider<AppDatabase>((ref) => AppDatabase.instance);
final repositoryProvider = Provider<AppRepository>(
    (ref) => AppRepository(ref.watch(appDatabaseProvider)));

final groupsProvider = FutureProvider<List<AppGroup>>(
    (ref) => ref.watch(repositoryProvider).getGroups());
final studentsProvider = FutureProvider<List<Student>>(
    (ref) => ref.watch(repositoryProvider).getStudents());
final allStudentsProvider = FutureProvider<List<Student>>(
    (ref) => ref.watch(repositoryProvider).getStudents(includeDeleted: true));
final templatesProvider = FutureProvider<List<CourseTemplate>>(
    (ref) => ref.watch(repositoryProvider).getTemplates());
final allTemplatesProvider = FutureProvider<List<CourseTemplate>>(
    (ref) => ref.watch(repositoryProvider).getTemplates(includeDeleted: true));
final lessonsProvider = FutureProvider.family<List<Lesson>, String>(
    (ref, month) => ref.watch(repositoryProvider).getLessons(month));
final allLessonsProvider = FutureProvider<List<Lesson>>(
    (ref) => ref.watch(repositoryProvider).getAllLessons());
final lessonProvider = FutureProvider.family<Lesson?, String>(
    (ref, id) => ref.watch(repositoryProvider).getLesson(id));
final countdownsProvider = FutureProvider<List<CountdownEvent>>(
    (ref) => ref.watch(repositoryProvider).getCountdowns());

final selectedMonthProvider =
    StateProvider<DateTime>((ref) => DateUtilsX.monthOf(DateTime.now()));
final courseFilterProvider = StateProvider<List<String>>((ref) => <String>[]);

class SettingsNotifier extends StateNotifier<AppSettings> {
  int _writeVersion = 0;

  SettingsNotifier() : super(const AppSettings()) {
    _load();
  }

  Future<void> _load() async {
    final versionAtStart = _writeVersion;
    final prefs = await SharedPreferences.getInstance();
    // The notifier can be updated before SharedPreferences finishes loading.
    // Do not let the older persisted value overwrite a newer in-memory edit.
    if (!mounted || versionAtStart != _writeVersion) return;
    state = AppSettings(
      teacherName: prefs.getString('teacher_name') ?? '小飞侠',
      orgName: prefs.getString('org_name') ?? '阳光艺术中心 · 授课老师',
      reminderMinutes: prefs.getInt('reminder_minutes') ?? 15,
      cloudBackupEnabled: prefs.getBool('cloud_backup_enabled') ?? false,
    );
  }

  Future<void> updateProfile({String? teacherName, String? orgName}) async {
    final version = ++_writeVersion;
    final prefs = await SharedPreferences.getInstance();
    if (!mounted || version != _writeVersion) return;
    final nextTeacherName = teacherName == null || teacherName.trim().isEmpty
        ? state.teacherName
        : teacherName.trim();
    final next = AppSettings(
      teacherName: nextTeacherName,
      orgName: orgName?.trim() ?? state.orgName,
      reminderMinutes: state.reminderMinutes,
      cloudBackupEnabled: state.cloudBackupEnabled,
    );
    await prefs.setString('teacher_name', next.teacherName);
    await prefs.setString('org_name', next.orgName);
    state = next;
  }

  Future<void> setReminderMinutes(int minutes) async {
    final version = ++_writeVersion;
    final prefs = await SharedPreferences.getInstance();
    if (!mounted || version != _writeVersion) return;
    await prefs.setInt('reminder_minutes', minutes);
    state = AppSettings(
      teacherName: state.teacherName,
      orgName: state.orgName,
      reminderMinutes: minutes,
      cloudBackupEnabled: state.cloudBackupEnabled,
    );
  }

  Future<void> setCloudBackup(bool enabled) async {
    final version = ++_writeVersion;
    final prefs = await SharedPreferences.getInstance();
    if (!mounted || version != _writeVersion) return;
    await prefs.setBool('cloud_backup_enabled', enabled);
    state = AppSettings(
      teacherName: state.teacherName,
      orgName: state.orgName,
      reminderMinutes: state.reminderMinutes,
      cloudBackupEnabled: enabled,
    );
  }
}

final settingsProvider = StateNotifierProvider<SettingsNotifier, AppSettings>(
    (ref) => SettingsNotifier());

void refreshData(WidgetRef ref) {
  ref.invalidate(groupsProvider);
  ref.invalidate(studentsProvider);
  ref.invalidate(allStudentsProvider);
  ref.invalidate(templatesProvider);
  ref.invalidate(allTemplatesProvider);
  ref.invalidate(lessonsProvider);
  ref.invalidate(allLessonsProvider);
  ref.invalidate(countdownsProvider);
  ref.read(repositoryProvider).getCountdowns().then(
        (events) => WidgetBridge.syncHolidayCountdown(countdowns: events),
      ).catchError((Object _) {});
}

void refreshLesson(WidgetRef ref, String id) {
  ref.invalidate(lessonProvider(id));
  refreshData(ref);
}
