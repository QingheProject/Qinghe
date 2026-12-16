import 'package:flutter/services.dart';

/// 待办完成反馈：触发一次轻微触感震动。
class TodoCompletionFeedback {
  TodoCompletionFeedback._();

  static Future<void> trigger() async {
    await HapticFeedback.mediumImpact();
  }
}
