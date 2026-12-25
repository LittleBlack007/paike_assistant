import 'package:paike_assistant/models/course_template.dart';
import 'package:paike_assistant/models/student.dart';
import 'package:paike_assistant/theme/app_theme.dart';
import 'package:uuid/uuid.dart';

class SeedData {
  static const List<String> studentNames = [
    '林小雨', '陈子豪', '王一诺', '李沐', '张浩然', '赵思远',
    '孙可', '周知', '陈美琪', '刘若汐', '杨安琪',
  ];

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
        weekdays: const [1, 3, 5],
        startTime: '14:00',
        endTime: '15:00',
        location: '3号教室',
        color: AppColors.hexOf(AppColors.primary),
        defaultStudentIds: [idOf('林小雨'), idOf('陈子豪')],
        createdAt: now,
        updatedAt: now,
      ),
      CourseTemplate(
        id: const Uuid().v4(),
        name: '素描A班',
        weekdays: const [2, 4],
        startTime: '16:00',
        endTime: '17:30',
        location: '美术教室',
        color: AppColors.hexOf(AppColors.green),
        defaultStudentIds: [
          idOf('王一诺'), idOf('李沐'), idOf('张浩然'), idOf('赵思远'),
        ],
        createdAt: now + 1,
        updatedAt: now + 1,
      ),
      CourseTemplate(
        id: const Uuid().v4(),
        name: '英语思维',
        weekdays: const [6],
        startTime: '09:30',
        endTime: '10:30',
        location: '2号教室',
        color: AppColors.hexOf(AppColors.amber),
        defaultStudentIds: [idOf('孙可'), idOf('周知')],
        createdAt: now + 2,
        updatedAt: now + 2,
      ),
      CourseTemplate(
        id: const Uuid().v4(),
        name: '中国舞启蒙',
        weekdays: const [1, 2, 3, 4],
        startTime: '18:00',
        endTime: '19:15',
        location: '舞蹈室',
        color: AppColors.hexOf(AppColors.violet),
        defaultStudentIds: [idOf('陈美琪'), idOf('刘若汐'), idOf('杨安琪')],
        createdAt: now + 3,
        updatedAt: now + 3,
      ),
    ];
  }
}
