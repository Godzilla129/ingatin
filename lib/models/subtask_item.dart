class SubtaskItem {
  final int? id;
  final String title;
  final bool isCompleted;

  const SubtaskItem({this.id, required this.title, this.isCompleted = false});

  SubtaskItem copyWith({String? title, bool? isCompleted}) =>
      SubtaskItem(id: id, title: title ?? this.title, isCompleted: isCompleted ?? this.isCompleted);

  Map<String, Object?> toJson() => {'title': title, 'isCompleted': isCompleted};

  factory SubtaskItem.fromJson(Map<String, Object?> json) => SubtaskItem(
        title: (json['title'] as String?) ?? '',
        isCompleted: json['isCompleted'] == true,
      );
}
