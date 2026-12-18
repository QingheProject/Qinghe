import 'package:flutter/material.dart';
import 'package:qinghe_app/app/theme/app_colors.dart';
import 'package:qinghe_app/app/theme/app_icons.dart';
import 'package:qinghe_app/app/theme/app_motion.dart';
import 'package:qinghe_app/app/theme/app_tokens.dart';
import 'package:qinghe_app/app/widgets/pressable.dart';

/// 左滑展开编辑 / 删除按钮的行；同一时间只允许一行展开。
class TodoSwipeActions extends StatefulWidget {
  const TodoSwipeActions({
    required this.id,
    required this.openRow,
    required this.onEdit,
    required this.onDelete,
    required this.child,
    super.key,
  });

  /// 当前行标识，与 [openRow] 比较以关闭其他行的展开状态。
  final String id;

  /// 记录当前展开的行。
  final ValueNotifier<String?> openRow;

  final VoidCallback onEdit;
  final VoidCallback onDelete;
  final Widget child;

  @override
  State<TodoSwipeActions> createState() => _TodoSwipeActionsState();
}

class _TodoSwipeActionsState extends State<TodoSwipeActions>
    with SingleTickerProviderStateMixin {
  static const _actionWidth = 64.0;
  static const _maxOffset = _actionWidth * 2;
  static const _snapDuration = Duration(milliseconds: 200);

  late final AnimationController _offset = AnimationController(
    vsync: this,
    duration: _snapDuration,
    lowerBound: 0,
    upperBound: _maxOffset,
    value: 0,
  );

  @override
  void initState() {
    super.initState();
    widget.openRow.addListener(_handleOpenRowChanged);
  }

  @override
  void didUpdateWidget(TodoSwipeActions oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.openRow != widget.openRow) {
      oldWidget.openRow.removeListener(_handleOpenRowChanged);
      widget.openRow.addListener(_handleOpenRowChanged);
    }
  }

  @override
  void dispose() {
    widget.openRow.removeListener(_handleOpenRowChanged);
    _offset.dispose();
    super.dispose();
  }

  void _handleOpenRowChanged() {
    if (widget.openRow.value != widget.id && _offset.value > 0) {
      _animateTo(0);
    }
  }

  void _setOpenRow(String? value) {
    if (widget.openRow.value != value) widget.openRow.value = value;
  }

  void _animateTo(double target) {
    if (AppMotion.reduced(context)) {
      _offset.value = target;
      return;
    }
    _offset.animateTo(
      target,
      duration: _snapDuration,
      curve: AppMotion.emphasized,
    );
  }

  void _onDragStart(DragStartDetails details) {
    if (widget.openRow.value != widget.id) widget.openRow.value = widget.id;
    _offset.stop();
  }

  void _onDragUpdate(DragUpdateDetails details) {
    final next = (_offset.value - (details.primaryDelta ?? 0)).clamp(
      0.0,
      _maxOffset,
    );
    _offset.value = next;
  }

  void _onDragEnd(DragEndDetails details) {
    final velocity = details.primaryVelocity ?? 0;
    final shouldOpen = velocity < -320
        ? true
        : velocity > 320
        ? false
        : _offset.value >= _maxOffset / 2;
    _animateTo(shouldOpen ? _maxOffset : 0);
  }

  void _runAction(VoidCallback action) {
    _animateTo(0);
    _setOpenRow(null);
    action();
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final scheme = Theme.of(context).colorScheme;
    final error = scheme.error;
    // 暗色下按钮上的文字与图标统一用白色。
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final onEdit = isDark ? Colors.white : colors.onAccent;
    final onDelete = isDark ? Colors.white : scheme.onError;

    return ClipRRect(
      borderRadius: BorderRadius.circular(AppRadius.lg),
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onHorizontalDragStart: _onDragStart,
        onHorizontalDragUpdate: _onDragUpdate,
        onHorizontalDragEnd: _onDragEnd,
        child: AnimatedBuilder(
          animation: _offset,
          builder: (context, _) {
            final offset = _offset.value;
            final open = offset > 0.01;
            return Stack(
              children: [
                Positioned.fill(
                  // 卡片圆角露出的底色需要和相邻按钮一致，否则会透出红色。
                  child: Row(
                    children: [
                      Expanded(child: ColoredBox(color: colors.accent)),
                      _SwipeActionButton(
                        key: ValueKey('todo-action-edit-${widget.id}'),
                        icon: AppIcons.edit,
                        label: '编辑',
                        background: colors.accent,
                        foreground: onEdit,
                        onTap: () => _runAction(widget.onEdit),
                      ),
                      _SwipeActionButton(
                        key: ValueKey('todo-action-delete-${widget.id}'),
                        icon: AppIcons.delete,
                        label: '删除',
                        background: error,
                        foreground: onDelete,
                        onTap: () => _runAction(widget.onDelete),
                      ),
                    ],
                  ),
                ),
                Transform.translate(
                  offset: Offset(-offset, 0),
                  child: GestureDetector(
                    behavior: HitTestBehavior.opaque,
                    onTap: open
                        ? () {
                            _animateTo(0);
                            _setOpenRow(null);
                          }
                        : null,
                    child: AbsorbPointer(absorbing: open, child: widget.child),
                  ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}

class _SwipeActionButton extends StatelessWidget {
  const _SwipeActionButton({
    required this.icon,
    required this.label,
    required this.background,
    required this.foreground,
    required this.onTap,
    super.key,
  });

  final IconData icon;
  final String label;
  final Color background;
  final Color foreground;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return Pressable(
      onTap: onTap,
      semanticLabel: label,
      color: background,
      pressedColor: Color.alphaBlend(
        foreground.withValues(alpha: 0.18),
        background,
      ),
      child: SizedBox(
        width: _TodoSwipeActionsState._actionWidth,
        height: double.infinity,
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, size: 17, color: foreground),
            const SizedBox(height: 4),
            Text(
              label,
              style: text.labelSmall?.copyWith(
                color: foreground,
                fontWeight: FontWeight.w700,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
