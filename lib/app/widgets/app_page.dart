import 'package:flutter/material.dart';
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

class AppFormPage extends StatelessWidget {
  const AppFormPage({
    required this.title,
    required this.children,
    this.actions,
    this.scrollKey,
    super.key,
  });

  final String title;
  final List<Widget> children;
  final List<Widget>? actions;
  final Key? scrollKey;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(title), actions: actions),
      body: SafeArea(
        child: AppPageContent(
          child: SingleChildScrollView(
            key: scrollKey,
            padding: AppPageContent.padding,
            keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: children,
            ),
          ),
        ),
      ),
    );
  }
}
