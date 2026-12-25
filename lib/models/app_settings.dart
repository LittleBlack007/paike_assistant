class AppSettings {
  final String teacherName;
  final String orgName;
  final int reminderMinutes;
  final bool cloudBackupEnabled;

  const AppSettings({
    this.teacherName = '王老师',
    this.orgName = '阳光艺术中心 · 授课老师',
    this.reminderMinutes = 15,
    this.cloudBackupEnabled = false,
  });

  Map<String, Object?> toMap() => {
        'teacher_name': teacherName,
        'org_name': orgName,
        'reminder_minutes': reminderMinutes,
        'cloud_backup_enabled': cloudBackupEnabled,
      };

  factory AppSettings.fromMap(Map<String, Object?> m) => AppSettings(
        teacherName: (m['teacher_name'] as String?) ?? '王老师',
        orgName: (m['org_name'] as String?) ?? '阳光艺术中心 · 授课老师',
        reminderMinutes: (m['reminder_minutes'] as int?) ?? 15,
        cloudBackupEnabled: (m['cloud_backup_enabled'] as bool?) ?? false,
      );
}
