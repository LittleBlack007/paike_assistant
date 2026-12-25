import 'package:paike_assistant/models/course_template.dart';
import 'package:paike_assistant/models/student.dart';
import 'package:paike_assistant/theme/app_theme.dart';
import 'package:uuid/uuid.dart';

class SeedData {
  static const List<String> studentNames = ['林小雨'];

  static List<Student> students() {
    final now = DateTime.now().millisecondsSinceEpoch;
    return List.generate(studentNames.length, (i) {
      return Student(
        id: const Uuid().v4(),
        name: studentNames[i],
        createdAt: now - (studentNames.length - i) * 1000,
        updatedAt: now,
      );
    });
  }

  static List<CourseTemplate> templates(List<Student> students) {
    final now = DateTime.now().millisecondsSinceEpoch;
    String idOf(String name) => students.firstWhere((s) => s.name == name).id;
    return [
      CourseTemplate(
        id: const Uuid().v4(),
        name: '钢琴一对一',
        weekdays: const [1],
        startTime: '14:00',
        endTime: '15:00',
        location: '3号教室',
        color: AppColors.hexOf(AppColors.primary),
        defaultStudentIds: [idOf('林小雨')],
        createdAt: now,
        updatedAt: now,
      ),
    ];
  }
}
