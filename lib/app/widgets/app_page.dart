import 'package:flutter/material.dart';
import 'package:qinghe_app/app/theme/app_colors.dart';
import 'package:qinghe_app/app/theme/app_tokens.dart';

/// Centers ordinary page content while leaving specialized layouts independent.
class AppPageContent extends StatelessWidget {
  const AppPageContent({required this.child, super.key});

  static const padding = EdgeInsets.fromLTRB(
    AppSpace.xl,
    AppSpace.lg,
    AppSpace.xl,
    32,
  );

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Align(
      alignment: Alignment.topCenter,
      heightFactor: 1,
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: AppSpace.pageMaxWidth),
        child: child,
      ),
    );
  }
}

class AppPageFooter extends StatelessWidget {
  const AppPageFooter({required this.child, super.key});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return DecoratedBox(
      decoration: BoxDecoration(
        color: colors.surface,
        border: Border(top: BorderSide(color: colors.line)),
      ),
      child: SafeArea(
        top: false,
        child: AppPageContent(
          child: Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: AppSpace.xl,
              vertical: AppSpace.md,
            ),
            child: child,
          ),
        ),
      ),
    );
  }
}

class AppFormPage extends StatefulWidget {
  const AppFormPage({
    required this.title,
    required this.children,
    this.footer,
    this.actions,
    this.scrollKey,
    super.key,
  });

  final String title;
  final List<Widget> children;
  final Widget? footer;
  final List<Widget>? actions;
  final Key? scrollKey;

  @override
  State<AppFormPage> createState() => _AppFormPageState();
}

class _AppFormPageState extends State<AppFormPage> with WidgetsBindingObserver {
  bool _keyboardOpen = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _keyboardOpen = _readKeyboardOpen();
  }

  bool _readKeyboardOpen() {
    final view = View.maybeOf(context);
    return (view?.viewInsets.bottom ?? 0) > 0;
  }

  @override
  void didChangeMetrics() {
    if (!mounted) return;
    final open = _readKeyboardOpen();
    if (open == _keyboardOpen) return;
    setState(() => _keyboardOpen = open);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final keyboardOpen = _keyboardOpen;
    return Scaffold(
      appBar: AppBar(title: Text(widget.title), actions: widget.actions),
      body: SafeArea(
        child: AppPageContent(
          child: SingleChildScrollView(
            key: widget.scrollKey,
            padding: AppPageContent.padding,
            keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                ...widget.children,
                if (keyboardOpen && widget.footer != null) ...[
                  const SizedBox(height: AppSpace.lg),
                  widget.footer!,
                ],
              ],
            ),
          ),
        ),
      ),
      bottomNavigationBar: keyboardOpen || widget.footer == null
          ? null
          : AppPageFooter(child: widget.footer!),
    );
  }
}
