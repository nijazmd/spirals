/// Band or primary artist entity linked to songs in the library.
class Band {
  const Band({
    required this.id,
    required this.name,
    this.primaryGenre,
    required this.createdAt,
  });

  final String id;
  final String name;
  final String? primaryGenre;
  final DateTime createdAt;

  Band copyWith({
    String? id,
    String? name,
    String? primaryGenre,
    DateTime? createdAt,
  }) {
    return Band(
      id: id ?? this.id,
      name: name ?? this.name,
      primaryGenre: primaryGenre ?? this.primaryGenre,
      createdAt: createdAt ?? this.createdAt,
    );
  }

  Map<String, dynamic> toMap() => {
        'id': id,
        'name': name,
        'primaryGenre': primaryGenre,
        'createdAt': createdAt.toIso8601String(),
      };

  factory Band.fromMap(Map<String, dynamic> map) => Band(
        id: map['id'] as String,
        name: map['name'] as String,
        primaryGenre: map['primaryGenre'] as String?,
        createdAt: DateTime.tryParse(map['createdAt'] as String? ?? '') ??
            DateTime.now(),
      );
}
