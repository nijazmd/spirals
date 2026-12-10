import 'music_taxonomy.dart';

/// Individual musician / player entity linked across bands and songs.
class Player {
  const Player({
    required this.id,
    required this.name,
    this.roles = const [],
    required this.createdAt,
  });

  final String id;
  final String name;
  final List<InstrumentRole> roles;
  final DateTime createdAt;

  Player copyWith({
    String? id,
    String? name,
    List<InstrumentRole>? roles,
    DateTime? createdAt,
  }) {
    return Player(
      id: id ?? this.id,
      name: name ?? this.name,
      roles: roles ?? this.roles,
      createdAt: createdAt ?? this.createdAt,
    );
  }

  Map<String, dynamic> toMap() => {
        'id': id,
        'name': name,
        'roles': roles.map((r) => r.id).toList(),
        'createdAt': createdAt.toIso8601String(),
      };

  factory Player.fromMap(Map<String, dynamic> map) {
    final rawRoles = (map['roles'] as List<dynamic>? ?? [])
        .map((e) => InstrumentRole.fromId(e as String?))
        .toList();
    return Player(
      id: map['id'] as String,
      name: map['name'] as String,
      roles: rawRoles,
      createdAt: DateTime.tryParse(map['createdAt'] as String? ?? '') ??
          DateTime.now(),
    );
  }
}
