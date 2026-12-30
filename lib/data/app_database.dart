import 'package:path/path.dart' as p;
import 'package:sqflite/sqflite.dart';
import 'package:uuid/uuid.dart';

class AppDatabase {
  AppDatabase._();
  static final AppDatabase instance = AppDatabase._();

  Future<Database>? _database;

  // 首帧多个页面会同时查询，缓存正在打开的连接，失败后允许重试。
  Future<Database> get database => _database ??= _open().catchError(
        (Object error, StackTrace stack) {
          _database = null;
          Error.throwWithStackTrace(error, stack);
        },
      );

  Future<Database> _open() async {
    final dir = await getDatabasesPath();
    return openDatabase(
      p.join(dir, 'paike_assistant.db'),
      version: 8,
      onConfigure: (db) async => db.execute('PRAGMA foreign_keys = OFF'),
      onUpgrade: (db, oldVersion, newVersion) async {
        if (oldVersion < 2) {
          await db.execute(
              "ALTER TABLE templates ADD COLUMN repeat_mode TEXT NOT NULL DEFAULT 'weekly'");
          await db.execute(
              "ALTER TABLE templates ADD COLUMN specific_dates TEXT NOT NULL DEFAULT '[]'");
        }
        if (oldVersion < 3) {
          await db.execute(
              "ALTER TABLE students ADD COLUMN group_name TEXT NOT NULL DEFAULT ''");
          await db.execute(
              "ALTER TABLE templates ADD COLUMN group_name TEXT NOT NULL DEFAULT ''");
        }
        if (oldVersion < 4) {
          await db.execute('''
            CREATE TABLE groups (
              id TEXT PRIMARY KEY,
              name TEXT NOT NULL UNIQUE,
              created_at INTEGER NOT NULL,
              updated_at INTEGER NOT NULL
            )
          ''');
          await db.execute("ALTER TABLE students ADD COLUMN group_id TEXT");
          await db.execute("ALTER TABLE templates ADD COLUMN group_id TEXT");
          // 将 v3 中按名称保存的分组迁移为可管理的分组记录
          final rows = await db.rawQuery('''
            SELECT DISTINCT group_name FROM (
              SELECT group_name FROM students
              UNION ALL
              SELECT group_name FROM templates
            ) WHERE group_name IS NOT NULL AND group_name != ''
          ''');
          final now = DateTime.now().millisecondsSinceEpoch;
          for (final row in rows) {
            await db.insert('groups', {
              'id': const Uuid().v4(),
              'name': row['group_name'] as String,
              'created_at': now,
              'updated_at': now,
            });
          }
          await db.execute('''
            UPDATE students SET group_id =
              (SELECT id FROM groups WHERE groups.name = students.group_name)
            WHERE group_name IS NOT NULL AND group_name != ''
          ''');
          await db.execute('''
            UPDATE templates SET group_id =
              (SELECT id FROM groups WHERE groups.name = templates.group_name)
            WHERE group_name IS NOT NULL AND group_name != ''
          ''');
        }
        if (oldVersion < 5) {
          await db.execute('''
            CREATE TABLE countdowns (
              id TEXT PRIMARY KEY,
              title TEXT NOT NULL,
              target_date TEXT NOT NULL,
              target_time TEXT NOT NULL DEFAULT '',
              note TEXT NOT NULL DEFAULT '',
              color TEXT NOT NULL DEFAULT '#4F6EF7',
              pin_to_widget INTEGER NOT NULL DEFAULT 0,
              created_at INTEGER NOT NULL,
              updated_at INTEGER NOT NULL
            )
          ''');
          await db.execute('CREATE INDEX idx_countdowns_date ON countdowns(target_date)');
        }
        if (oldVersion < 6) {
          await db.execute(
              "ALTER TABLE countdowns ADD COLUMN repeat_mode TEXT NOT NULL DEFAULT 'none'");
        }
        if (oldVersion < 7) {
          await _seedDefaultCountdown(db);
        }
        if (oldVersion < 8) {
          // 修正预置倒计时的目标日期：2027-10-10 → 2027-10-01。
          // 仅更新仍是旧日期的预置行，用户已手动改过的不动。
          await db.update(
            'countdowns',
            {
              'target_date': '2027-10-01',
              'updated_at': DateTime.now().millisecondsSinceEpoch,
            },
            where: 'id = ? AND target_date = ?',
            whereArgs: [_defaultCountdownId, '2027-10-10'],
          );
        }
      },
      onCreate: (db, version) async {
        await db.execute('''
          CREATE TABLE groups (
            id TEXT PRIMARY KEY,
            name TEXT NOT NULL UNIQUE,
            created_at INTEGER NOT NULL,
            updated_at INTEGER NOT NULL
          )
        ''');
        await db.execute('''
          CREATE TABLE students (
            id TEXT PRIMARY KEY,
            name TEXT NOT NULL,
            group_id TEXT,
            phone TEXT NOT NULL DEFAULT '',
            note TEXT NOT NULL DEFAULT '',
            deleted_at INTEGER,
            created_at INTEGER NOT NULL,
            updated_at INTEGER NOT NULL
          )
        ''');
        await db.execute('''
          CREATE TABLE templates (
            id TEXT PRIMARY KEY,
            name TEXT NOT NULL,
            repeat_mode TEXT NOT NULL DEFAULT 'weekly',
            group_id TEXT,
            weekdays TEXT NOT NULL,
            specific_dates TEXT NOT NULL DEFAULT '[]',
            start_time TEXT NOT NULL,
            end_time TEXT NOT NULL,
            location TEXT NOT NULL DEFAULT '',
            color TEXT NOT NULL,
            default_student_ids TEXT NOT NULL,
            deleted_at INTEGER,
            created_at INTEGER NOT NULL,
            updated_at INTEGER NOT NULL
          )
        ''');
        await db.execute('''
          CREATE TABLE lessons (
            id TEXT PRIMARY KEY,
            date TEXT NOT NULL,
            template_id TEXT,
            name TEXT NOT NULL,
            start_time TEXT NOT NULL,
            end_time TEXT NOT NULL,
            location TEXT NOT NULL DEFAULT '',
            color TEXT NOT NULL,
            student_ids TEXT NOT NULL,
            status TEXT NOT NULL DEFAULT 'normal',
            source TEXT NOT NULL DEFAULT 'manual',
            created_at INTEGER NOT NULL,
            updated_at INTEGER NOT NULL
          )
        ''');
        await db.execute('CREATE INDEX idx_lessons_date ON lessons(date)');
        await db.execute('CREATE INDEX idx_lessons_template ON lessons(template_id)');
        await db.execute('''
          CREATE TABLE countdowns (
            id TEXT PRIMARY KEY,
            title TEXT NOT NULL,
            target_date TEXT NOT NULL,
            target_time TEXT NOT NULL DEFAULT '',
            note TEXT NOT NULL DEFAULT '',
            color TEXT NOT NULL DEFAULT '#4F6EF7',
            pin_to_widget INTEGER NOT NULL DEFAULT 0,
            repeat_mode TEXT NOT NULL DEFAULT 'none',
            created_at INTEGER NOT NULL,
            updated_at INTEGER NOT NULL
          )
        ''');
        await db.execute('CREATE INDEX idx_countdowns_date ON countdowns(target_date)');
        await _seedDefaultCountdown(db);
      },
    );
  }

  /// 预置的默认倒计时日程（认识周年纪念）。
  /// 以固定 id + 标题幂等写入：已存在（含用户手动创建的同名日程）时不重复插入；
  /// 通过版本迁移只执行一次，用户删除后不会在下次启动时复活。
  static const String _defaultCountdownId = 'default-anniversary-meeting';
  static const String _defaultCountdownTitle = '认识周年纪念';

  Future<void> _seedDefaultCountdown(Database db) async {
    final exists = Sqflite.firstIntValue(await db.rawQuery(
      'SELECT COUNT(*) FROM countdowns WHERE id = ? OR title = ?',
      [_defaultCountdownId, _defaultCountdownTitle],
    ));
    if ((exists ?? 0) > 0) return;
    final now = DateTime.now().millisecondsSinceEpoch;
    await db.insert(
      'countdowns',
      {
        'id': _defaultCountdownId,
        'title': _defaultCountdownTitle,
        'target_date': '2027-10-01',
        'target_time': '',
        'note': '',
        'color': '#4F6EF7',
        'pin_to_widget': 0,
        'repeat_mode': 'solar',
        'created_at': now,
        'updated_at': now,
      },
      conflictAlgorithm: ConflictAlgorithm.ignore,
    );
  }

  Future<void> close() async {
    final database = await _database;
    _database = null;
    await database?.close();
  }
}
