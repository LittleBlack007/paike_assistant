import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:paike_assistant/screens/batch_schedule_screen.dart';
import 'package:paike_assistant/screens/calendar_screen.dart';
import 'package:paike_assistant/screens/copy_last_month_screen.dart';
import 'package:paike_assistant/screens/day_lessons_screen.dart';
import 'package:paike_assistant/screens/groups_screen.dart';
import 'package:paike_assistant/screens/add_lesson_screen.dart';
import 'package:paike_assistant/screens/lesson_detail_screen.dart';
import 'package:paike_assistant/screens/settings_screen.dart';
import 'package:paike_assistant/screens/stats_screen.dart';
import 'package:paike_assistant/screens/student_form_screen.dart';
import 'package:paike_assistant/screens/students_screen.dart';
import 'package:paike_assistant/screens/template_form_screen.dart';
import 'package:paike_assistant/screens/templates_screen.dart';

final appRouterProvider = Provider<GoRouter>((ref) => GoRouter(
      initialLocation: '/calendar',
      routes: [
        StatefulShellRoute.indexedStack(
          builder: (context, state, navigationShell) => AppShell(navigationShell),
          branches: [
            StatefulShellBranch(routes: [
              GoRoute(
                path: '/calendar',
                builder: (context, state) => const CalendarScreen(),
                routes: [
                  GoRoute(
                    path: 'day',
                    builder: (context, state) => DayLessonsScreen(
                      dateKey: state.uri.queryParameters['date'],
                    ),
                  ),
                  GoRoute(
                    path: 'add',
                    builder: (context, state) => AddLessonScreen(
                      dateKey: state.uri.queryParameters['date'],
                    ),
                  ),
                  GoRoute(
                    path: 'lesson/:id',
                    builder: (context, state) => LessonDetailScreen(
                      lessonId: state.pathParameters['id'] ?? '',
                    ),
                  ),
                  GoRoute(
                    path: 'batch',
                    builder: (context, state) => const BatchScheduleScreen(),
                  ),
                  GoRoute(
                    path: 'copy',
                    builder: (context, state) => const CopyLastMonthScreen(),
                  ),
                ],
              ),
              GoRoute(
                path: '/stats',
                builder: (context, state) => const StatsScreen(),
              ),
            ]),
            StatefulShellBranch(routes: [
              GoRoute(
                path: '/students',
                builder: (context, state) => const StudentsScreen(),
                routes: [
                  GoRoute(
                    path: 'form',
                    builder: (context, state) => StudentFormScreen(
                      studentId: state.uri.queryParameters['id'],
                    ),
                  ),
                  GoRoute(
                    path: 'groups',
                    builder: (context, state) =>
                        const GroupsScreen(returnTo: 'students'),
                  ),
                ],
              ),
            ]),
            StatefulShellBranch(routes: [
              GoRoute(
                path: '/templates',
                builder: (context, state) => const TemplatesScreen(),
                routes: [
                  GoRoute(
                    path: 'form',
                    builder: (context, state) => TemplateFormScreen(
                      templateId: state.uri.queryParameters['id'],
                    ),
                  ),
                  GoRoute(
                    path: 'groups',
                    builder: (context, state) =>
                        const GroupsScreen(returnTo: 'templates'),
                  ),
                ],
              ),
            ]),
            StatefulShellBranch(routes: [
              GoRoute(
                path: '/settings',
                builder: (context, state) => const SettingsScreen(),
              ),
            ]),
          ],
        ),
      ],
    ));

class AppShell extends StatelessWidget {
  final StatefulNavigationShell navigationShell;

  const AppShell(this.navigationShell, {super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: navigationShell,
      bottomNavigationBar: NavigationBar(
        selectedIndex: navigationShell.currentIndex,
        destinations: const [
          NavigationDestination(icon: Icon(Icons.calendar_month_outlined), selectedIcon: Icon(Icons.calendar_month), label: '日历'),
          NavigationDestination(icon: Icon(Icons.people_outline), selectedIcon: Icon(Icons.people), label: '学生'),
          NavigationDestination(icon: Icon(Icons.menu_book_outlined), selectedIcon: Icon(Icons.menu_book), label: '课程'),
          NavigationDestination(icon: Icon(Icons.settings_outlined), selectedIcon: Icon(Icons.settings), label: '我的'),
        ],
        onDestinationSelected: (index) => navigationShell.goBranch(
          index,
          initialLocation: index == navigationShell.currentIndex,
        ),
      ),
    );
  }
}
