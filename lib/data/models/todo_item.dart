/// 待办优先级：0 未设置，1 低，2 中，3 高。
const todoPriorityLabels = ['无', '低', '中', '高'];

/// 一条待办：属于某一天，可带一个可选的提醒时间文本。
class TodoItem {
  const TodoItem({
    required this.id,
    required this.title,
    this.date,
    this.time = '',
    this.note = '',
    this.priority = 0,
    this.done = false,
    this.important = false,
  });

  final String id;
  final String title;
  final DateTime? date;
  final String time;
  final String note;

  /// 见 [todoPriorityLabels]，越界值按 0 处理。
  final int priority;
  final bool done;
  final bool important;

  DateTime? get day =>
      date == null ? null : DateTime(date!.year, date!.month, date!.day);

  TodoItem copyWith({
    String? title,
    DateTime? date,
    String? time,
    String? note,
    int? priority,
    bool? done,
    bool? important,
  }) {
    return TodoItem(
      id: id,
      title: title ?? this.title,
      date: date ?? this.date,
      time: time ?? this.time,
      note: note ?? this.note,
      priority: priority ?? this.priority,
      done: done ?? this.done,
      important: important ?? this.important,
    );
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'title': title,
    'date': date == null ? null : _dateKey(date!),
    'time': time,
    'note': note,
    'priority': priority,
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
    final note = raw['note'];
    final priority = raw['priority'];
    return TodoItem(
      id: id,
      title: title,
      date: date,
      time: time is String ? time : '',
      note: note is String ? note : '',
      priority: priority is int && priority >= 1 && priority <= 3
          ? priority
          : 0,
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
