import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/foundation.dart';

/// 待办完成提示音；音频不可用时静默降级，不影响待办状态。
class TodoCompletionSound {
  TodoCompletionSound._();

  static AudioPlayer? _player;

  /// 测试时可替换播放实现，避免依赖原生音频通道。
  @visibleForTesting
  static Future<void> Function()? debugPlay;

  static Future<void> play() async {
    try {
      final override = debugPlay;
      if (override != null) {
        await override();
        return;
      }
      final player = _player ??= AudioPlayer(playerId: 'todo-completion');
      await player.play(AssetSource('audio/todo_complete.wav'), volume: 0.8);
    } on Object {
      // 测试环境或系统音频不可用时忽略。
      final player = _player;
      _player = null;
      try {
        await player?.dispose();
      } on Object {
        // 忽略释放失败。
      }
    }
  }
}
