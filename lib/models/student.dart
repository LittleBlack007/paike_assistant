import 'package:uuid/uuid.dart';

class Student {
  final String id;
  final String name;
  final String? groupId;
  final String phone;
  final String note;
  final int? deletedAt;
  final int createdAt;
  final int updatedAt;

  const Student({
    required this.id,
    required this.name,
    this.groupId,
    this.phone = '',
    this.note = '',
    this.deletedAt,
    required this.createdAt,
    required this.updatedAt,
  });

  bool get isDeleted => deletedAt != null;

  factory Student.create({
    required String name,
    String? groupId,
    String phone = '',
    String note = '',
  }) {
    final now = DateTime.now().millisecondsSinceEpoch;
    return Student(
      id: const Uuid().v4(),
      name: name.trim(),
      groupId: groupId,
      phone: phone.trim(),
      note: note.trim(),
      createdAt: now,
      updatedAt: now,
    );
  }

  Student copyWith({
    String? name,
    String? groupId,
    bool clearGroupId = false,
    String? phone,
    String? note,
    int? deletedAt,
    bool clearDeletedAt = false,
  }) {
    return Student(
      id: id,
      name: name ?? this.name,
      groupId: clearGroupId ? null : (groupId ?? this.groupId),
      phone: phone ?? this.phone,
      note: note ?? this.note,
      deletedAt: clearDeletedAt ? null : (deletedAt ?? this.deletedAt),
      createdAt: createdAt,
      updatedAt: DateTime.now().millisecondsSinceEpoch,
    );
  }

  Map<String, Object?> toMap() => {
        'id': id,
        'name': name,
        'group_id': groupId,
        'phone': phone,
        'note': note,
        'deleted_at': deletedAt,
        'created_at': createdAt,
        'updated_at': updatedAt,
      };

  factory Student.fromMap(Map<String, Object?> m) => Student(
        id: m['id'] as String,
        name: m['name'] as String,
        groupId: m['group_id'] as String?,
        phone: (m['phone'] as String?) ?? '',
        note: (m['note'] as String?) ?? '',
        deletedAt: m['deleted_at'] as int?,
        createdAt: m['created_at'] as int,
        updatedAt: m['updated_at'] as int,
      );
}
