import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:paike_assistant/data/app_database.dart';
import 'package:paike_assistant/data/app_repository.dart';
import 'package:paike_assistant/models/app_group.dart';
import 'package:paike_assistant/models/app_settings.dart';
import 'package:paike_assistant/models/countdown_event.dart';
import 'package:paike_assistant/models/course_template.dart';
import 'package:paike_assistant/models/lesson.dart';
import 'package:paike_assistant/models/student.dart';
import 'package:paike_assistant/services/schedule_service.dart';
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
final lessonsProvider = FutureProvider.autoDispose.family<List<Lesson>, String>(
    (ref, month) => ref.watch(repositoryProvider).getLessons(month));
final allLessonsProvider = FutureProvider.autoDispose<List<Lesson>>(
    (ref) => ref.watch(repositoryProvider).getAllLessons());
final monthlyStatsProvider =
    FutureProvider.autoDispose.family<LessonStats, String>((ref, month) async {
  final (lessons, students) = await (
    ref.watch(lessonsProvider(month).future),
    ref.watch(allStudentsProvider.future),
  ).wait;
  return ScheduleService.computeStats(month, lessons, students);
});
final lessonProvider = FutureProvider.autoDispose.family<Lesson?, String>(
    (ref, id) => ref.watch(repositoryProvider).getLesson(id));
final countdownsProvider = FutureProvider<List<CountdownEvent>>(
    (ref) => ref.watch(repositoryProvider).getCountdowns());

final selectedMonthProvider =
    StateProvider<DateTime>((ref) => DateUtilsX.monthOf(DateTime.now()));
final courseFilterProvider = StateProvider<List<String>>((ref) => <String>[]);

class SettingsNotifier extends StateNotifier<AppSettings> {
  final Future<SharedPreferences> _prefs = SharedPreferences.getInstance();

  SettingsNotifier() : super(const AppSettings()) {
    _prefs.then(_readSettings);
  }

  void _readSettings(SharedPreferences prefs) {
    if (!mounted) return;
    state = AppSettings.fromMap({
      for (final key in const AppSettings().toMap().keys) key: prefs.get(key),
    });
  }

  Future<void> updateProfile({String? teacherName, String? orgName}) async {
    final prefs = await _prefs;
    if (!mounted) return;
    // 仅写本次修改的字段，避免用尚未加载的默认值覆盖原有资料。
    await Future.wait([
      if (teacherName != null && teacherName.trim().isNotEmpty)
        prefs.setString('teacher_name', teacherName.trim()),
      if (orgName != null) prefs.setString('org_name', orgName.trim()),
    ]);
    _readSettings(prefs);
  }

  Future<void> setReminderMinutes(int minutes) async {
    final prefs = await _prefs;
    if (!mounted) return;
    await prefs.setInt('reminder_minutes', minutes);
    _readSettings(prefs);
  }

  Future<void> setCloudBackup(bool enabled) async {
    final prefs = await _prefs;
    if (!mounted) return;
    await prefs.setBool('cloud_backup_enabled', enabled);
    _readSettings(prefs);
  }
}

final settingsProvider = StateNotifierProvider<SettingsNotifier, AppSettings>(
    (ref) => SettingsNotifier());

void refreshData(WidgetRef ref, {bool includeCountdowns = false}) {
  ref.invalidate(groupsProvider);
  ref.invalidate(studentsProvider);
  ref.invalidate(allStudentsProvider);
  ref.invalidate(templatesProvider);
  ref.invalidate(allTemplatesProvider);
  ref.invalidate(lessonsProvider);
  ref.invalidate(lessonProvider);
  ref.invalidate(allLessonsProvider);
  if (includeCountdowns) ref.invalidate(countdownsProvider);
}
