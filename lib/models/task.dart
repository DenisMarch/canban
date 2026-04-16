class Task {
  final int id;
  final int parentId;
  final String name;
  final int order;

  Task({
    required this.id,
    required this.parentId,
    required this.name,
    required this.order,
  });

  factory Task.fromJson(Map<String, dynamic> json) {
    return Task(
      id: json['indicator_to_mo_id'],
      parentId: json['parent_id'],
      name: json['name'],
      order: json['order'] ?? 0,
    );
  }

  Task copyWith({int? parentId, int? order}) {
    return Task(
      id: id,
      parentId: parentId ?? this.parentId,
      name: name,
      order: order ?? this.order,
    );
  }
}
