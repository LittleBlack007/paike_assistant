import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:paike_assistant/screens/batch_schedule_screen.dart';
import 'package:paike_assistant/screens/calendar_screen.dart';
import 'package:paike_assistant/screens/countdowns_screen.dart';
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
import 'package:paike_assistant/theme/app_theme.dart';

final appRouterProvider = Provider<GoRouter>((ref) {
  final router = _createRouter();
  ref.onDispose(router.dispose);
  return router;
});

GoRouter _createRouter() => GoRouter(
      initialLocation: '/calendar',
      routes: [
        StatefulShellRoute.indexedStack(
          builder: (context, state, navigationShell) =>
              AppShell(navigationShell),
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
                  GoRoute(
                    path: 'countdowns',
                    builder: (context, state) => const CountdownsScreen(),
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
    );

class AppShell extends StatelessWidget {
  final StatefulNavigationShell navigationShell;

  const AppShell(this.navigationShell, {super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: navigationShell,
      bottomNavigationBar: _AppTabBar(
        selectedIndex: navigationShell.currentIndex,
        onSelected: (index) => navigationShell.goBranch(
          index,
          initialLocation: index == navigationShell.currentIndex,
        ),
      ),
    );
  }
}

class _AppTabItem {
  final String label;
  final IconData icon;
  final IconData activeIcon;

  const _AppTabItem({
    required this.label,
    required this.icon,
    required this.activeIcon,
  });
}

class _AppTabBar extends StatelessWidget {
  static const _items = [
    _AppTabItem(
      label: '日历',
      icon: AppIcons.calendar,
      activeIcon: AppIcons.calendarActive,
    ),
    _AppTabItem(
      label: '学生',
      icon: AppIcons.people,
      activeIcon: AppIcons.peopleActive,
    ),
    _AppTabItem(
      label: '课程',
      icon: AppIcons.book,
      activeIcon: AppIcons.bookActive,
    ),
    _AppTabItem(
      label: '我的',
      icon: AppIcons.settings,
      activeIcon: AppIcons.settingsActive,
    ),
  ];

  final int selectedIndex;
  final ValueChanged<int> onSelected;

  const _AppTabBar({
    required this.selectedIndex,
    required this.onSelected,
  });

  @override
  Widget build(BuildContext context) {
    return ClipRect(
      child: BackdropFilter(
        filter: ui.ImageFilter.blur(sigmaX: 22, sigmaY: 22),
        child: DecoratedBox(
          decoration: const BoxDecoration(
            color: Color(0xCFFFFFFF),
            border: Border(
              top: BorderSide(color: Color(0xB3FFFFFF), width: 0.5),
            ),
            boxShadow: [
              BoxShadow(
                color: Color(0x16000000),
                blurRadius: 18,
                offset: Offset(0, -4),
              ),
            ],
          ),
          child: SafeArea(
            top: false,
            minimum: const EdgeInsets.only(top: 4),
            child: SizedBox(
              height: 56,
              child: Row(
                children: [
                  for (var index = 0; index < _items.length; index++)
                    Expanded(child: _buildItem(context, index, _items[index])),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildItem(BuildContext context, int index, _AppTabItem item) {
    final selected = index == selectedIndex;
    final color = selected ? AppColors.primary : AppColors.sub;
    return Semantics(
      button: true,
      selected: selected,
      label: item.label,
      child: Tooltip(
        message: item.label,
        child: InkWell(
          onTap: () {
            HapticFeedback.selectionClick();
            onSelected(index);
          },
          borderRadius: BorderRadius.circular(14),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                AnimatedSwitcher(
                  duration: const Duration(milliseconds: 160),
                  transitionBuilder: (child, animation) => FadeTransition(
                    opacity: animation,
                    child: ScaleTransition(scale: animation, child: child),
                  ),
                  child: Icon(
                    selected ? item.activeIcon : item.icon,
                    key: ValueKey(selected),
                    size: 23,
                    color: color,
                  ),
                ),
                const SizedBox(height: 2),
                AnimatedDefaultTextStyle(
                  duration: const Duration(milliseconds: 160),
                  style: TextStyle(
                    fontSize: 11,
                    height: 1.1,
                    fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                    color: color,
                  ),
                  child: Text(item.label),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
