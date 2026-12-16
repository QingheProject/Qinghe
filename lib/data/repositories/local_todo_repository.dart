import 'dart:convert';

import 'package:get/get.dart';
import 'package:qinghe_app/data/models/todo_item.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// 本地待办仓库：按天查询，供待办页与周 / 日课表共用同一份数据。
class LocalTodoRepository {
  static const _key = 'local_todos_v1';

  final _items = <TodoItem>[].obs;

  List<TodoItem> get items => List.unmodifiable(_items);
  RxList<TodoItem> get reactiveItems => _items;

  /// 某一天的待办：未完成在前，重要、优先级高的靠前，再按时间与标题排序。
  List<TodoItem> on(DateTime date) {
    final day = DateTime(date.year, date.month, date.day);
    final result = <TodoItem>[
      for (final item in _items)
        if (item.day == day) item,
    ];
    result.sort((left, right) {
      if (left.done != right.done) return left.done ? 1 : -1;
      if (left.important != right.important) return left.important ? -1 : 1;
      if (left.priority != right.priority) {
        return right.priority.compareTo(left.priority);
      }
      final byTime = left.time.compareTo(right.time);
      if (byTime != 0) return byTime;
      return left.title.compareTo(right.title);
    });
    return result;
  }

  /// 特定日期范围内（含首尾）是否有待办。
  bool hasTodoInWeek(DateTime monday, DateTime sunday) {
    final start = DateTime(monday.year, monday.month, monday.day);
    final end = DateTime(sunday.year, sunday.month, sunday.day);
    return _items.any((item) {
      final day = item.day;
      return day != null && !day.isBefore(start) && !day.isAfter(end);
    });
  }

  Future<void> load() async {
    try {
      final preferences = await SharedPreferences.getInstance();
      final stored = preferences.getString(_key);
      if (stored == null) return;
      final decoded = jsonDecode(stored);
      if (decoded is! List) return;
      final restored = <TodoItem>[];
      for (final raw in decoded) {
        final item = TodoItem.fromJson(raw);
        if (item != null && item.title.trim().isNotEmpty) restored.add(item);
      }
      _items.assignAll(restored);
    } on FormatException {
      _items.clear();
    } on TypeError {
      _items.clear();
    }
  }

  Future<TodoItem?> add({
    required String title,
    DateTime? date,
    String time = '',
    String note = '',
    int priority = 0,
    bool important = false,
  }) async {
    final text = title.trim();
    if (text.isEmpty) return null;
    final now = DateTime.now();
    // 连续快速添加时微秒可能相同，保证编号唯一。
    final stamp = '${now.microsecondsSinceEpoch}';
    var id = stamp;
    for (var suffix = 1; _items.any((item) => item.id == id); suffix++) {
      id = '$stamp-$suffix';
    }
    final item = TodoItem(
      id: id,
      title: text,
      date: date == null ? null : DateTime(date.year, date.month, date.day),
      time: time.trim(),
      note: note.trim(),
      priority: priority < 0 || priority > 3 ? 0 : priority,
      important: important,
    );
    _items.insert(0, item);
    await _persist();
    return item;
  }

  Future<void> toggle(String id) async {
    final index = _items.indexWhere((item) => item.id == id);
    if (index < 0) return;
    _items[index] = _items[index].copyWith(done: !_items[index].done);
    await _persist();
  }

  /// 保存编辑结果，保留原有的完成状态。
  Future<void> update(
    String id, {
    required String title,
    DateTime? date,
    String time = '',
    String note = '',
    int priority = 0,
    bool important = false,
  }) async {
    final index = _items.indexWhere((item) => item.id == id);
    if (index < 0) return;
    final text = title.trim();
    if (text.isEmpty) return;
    final current = _items[index];
    _items[index] = TodoItem(
      id: id,
      title: text,
      date: date == null ? null : DateTime(date.year, date.month, date.day),
      time: time.trim(),
      note: note.trim(),
      priority: priority < 0 || priority > 3 ? 0 : priority,
      done: current.done,
      important: important,
    );
    await _persist();
  }

  Future<void> toggleImportant(String id) async {
    final index = _items.indexWhere((item) => item.id == id);
    if (index < 0) return;
    _items[index] = _items[index].copyWith(important: !_items[index].important);
    await _persist();
  }

  /// 删除后撤销时恢复原始对象与创建顺序。
  Future<void> restore(TodoItem item) async {
    if (_items.any((existing) => existing.id == item.id)) return;
    _items.insert(0, item);
    await _persist();
  }

  Future<void> remove(String id) async {
    final before = _items.length;
    _items.removeWhere((item) => item.id == id);
    if (_items.length == before) return;
    await _persist();
  }

  Future<void> _persist() async {
    final preferences = await SharedPreferences.getInstance();
    await preferences.setString(
      _key,
      jsonEncode([for (final item in _items) item.toJson()]),
    );
  }
}
