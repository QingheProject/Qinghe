/// 一条待办：属于某一天，可带一个可选的提醒时间文本。
class TodoItem {
  const TodoItem({
    required this.id,
    required this.title,
    this.date,
    this.time = '',
    this.done = false,
    this.important = false,
  });

  final String id;
  final String title;
  final DateTime? date;
  final String time;
  final bool done;
  final bool important;

  DateTime? get day =>
      date == null ? null : DateTime(date!.year, date!.month, date!.day);

  TodoItem copyWith({
    String? title,
    DateTime? date,
    String? time,
    bool? done,
    bool? important,
  }) {
    return TodoItem(
      id: id,
      title: title ?? this.title,
      date: date ?? this.date,
      time: time ?? this.time,
      done: done ?? this.done,
      important: important ?? this.important,
    );
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'title': title,
    'date': date == null ? null : _dateKey(date!),
    'time': time,
    'done': done,
    'important': important,
  };

  static TodoItem? fromJson(Object? raw) {
    if (raw is! Map<String, dynamic>) return null;
    final id = raw['id'];
    final title = raw['title'];
    final dateText = raw['date'];
    if (id is! String || id.isEmpty || title is! String) return null;
    DateTime? date;
    if (dateText != null) {
      if (dateText is! String) return null;
      final parsed = DateTime.tryParse(dateText);
      if (parsed == null) return null;
      date = DateTime(parsed.year, parsed.month, parsed.day);
    }
    final time = raw['time'];
    return TodoItem(
      id: id,
      title: title,
      date: date,
      time: time is String ? time : '',
      done: raw['done'] == true,
      important: raw['important'] == true,
    );
  }

  static String _dateKey(DateTime value) {
    final month = value.month.toString().padLeft(2, '0');
    final day = value.day.toString().padLeft(2, '0');
    return '${value.year.toString().padLeft(4, '0')}-$month-$day';
  }
}
