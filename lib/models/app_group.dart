import 'package:uuid/uuid.dart';

class AppGroup {
  final String id;
  final String name;
  final int createdAt;
  final int updatedAt;

  const AppGroup({
    required this.id,
    required this.name,
    required this.createdAt,
    required this.updatedAt,
  });

  factory AppGroup.create({required String name}) {
    final now = DateTime.now().millisecondsSinceEpoch;
    return AppGroup(
      id: const Uuid().v4(),
      name: name.trim(),
      createdAt: now,
      updatedAt: now,
    );
  }

  AppGroup copyWith({String? name}) => AppGroup(
        id: id,
        name: name?.trim() ?? this.name,
        createdAt: createdAt,
        updatedAt: DateTime.now().millisecondsSinceEpoch,
      );

  Map<String, Object?> toMap() => {
        'id': id,
        'name': name,
        'created_at': createdAt,
        'updated_at': updatedAt,
      };

  factory AppGroup.fromMap(Map<String, Object?> m) => AppGroup(
        id: m['id'] as String,
        name: m['name'] as String,
        createdAt: m['created_at'] as int,
        updatedAt: m['updated_at'] as int,
      );
}
