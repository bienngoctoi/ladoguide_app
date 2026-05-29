import 'package:flutter/material.dart';

class AppScaffold extends StatelessWidget {
  const AppScaffold({
    super.key,
    required this.title,
    required this.body,
    this.actions,
  });

  final String title;
  final Widget body;
  final List<Widget>? actions;

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppAppBar(title: title, actions: actions),
        body: body,
      );
}

class AppAppBar extends StatelessWidget implements PreferredSizeWidget {
  const AppAppBar({super.key, required this.title, this.actions});

  final String title;
  final List<Widget>? actions;

  @override
  Widget build(BuildContext context) =>
      AppBar(title: Text(title), actions: actions);

  @override
  Size get preferredSize => const Size.fromHeight(kToolbarHeight);
}

class AppBottomSheet extends StatelessWidget {
  const AppBottomSheet({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) => SafeArea(
        child: Padding(padding: const EdgeInsets.all(16), child: child),
      );
}

class AppDialog extends StatelessWidget {
  const AppDialog({super.key, required this.title, required this.content});

  final String title;
  final String content;

  @override
  Widget build(BuildContext context) =>
      AlertDialog(title: Text(title), content: Text(content));
}
