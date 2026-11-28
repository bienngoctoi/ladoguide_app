import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import '../base/error_message.dart';

/// Native tokens from taste-skill's white-mint-tiles / Geist deal.
class LadoColors {
  static const ink = Color(0xFF232323);
  static const accent = Color(0xFFA1FFCB);
  static const canvas = Color(0xFFFFFFFF);
  static const surface = Color(0xFFF3F3F3);
  static const muted = Color(0xFF686868);
  static const line = Color(0xFFE5E7E5);
}

class LadoPage extends StatelessWidget {
  const LadoPage({
    super.key,
    required this.title,
    this.subtitle,
    this.actions,
    required this.child,
  });
  final String title;
  final String? subtitle;
  final List<Widget>? actions;
  final Widget child;
  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: Text(title), actions: actions),
    body: SafeArea(
      top: false,
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 1200),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (subtitle != null)
                Padding(
                  padding: const EdgeInsets.fromLTRB(24, 8, 24, 16),
                  child: Text(
                    subtitle!,
                    style: Theme.of(context).textTheme.bodyLarge,
                  ),
                ),
              Expanded(child: child),
            ],
          ),
        ),
      ),
    ),
  );
}

class LadoCard extends StatefulWidget {
  const LadoCard({
    super.key,
    required this.child,
    this.onTap,
    this.padding = const EdgeInsets.all(20),
  });
  final Widget child;
  final VoidCallback? onTap;
  final EdgeInsetsGeometry padding;
  @override
  State<LadoCard> createState() => _LadoCardState();
}

class _LadoCardState extends State<LadoCard> {
  bool hover = false;
  @override
  Widget build(BuildContext context) => MouseRegion(
    onEnter: (_) => setState(() => hover = true),
    onExit: (_) => setState(() => hover = false),
    child: AnimatedContainer(
      duration: MediaQuery.disableAnimationsOf(context)
          ? Duration.zero
          : const Duration(milliseconds: 180),
      transform: Matrix4.translationValues(
        0,
        hover && widget.onTap != null ? -2 : 0,
        0,
      ),
      child: Card(
        margin: EdgeInsets.zero,
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: widget.onTap,
          child: Padding(padding: widget.padding, child: widget.child),
        ),
      ),
    ),
  );
}

class LadoImage extends StatelessWidget {
  const LadoImage({super.key, this.url, this.height = 180, this.label});
  final String? url;
  final double height;
  final String? label;
  @override
  Widget build(BuildContext context) {
    final fallback = ColoredBox(
      color: Theme.of(context).colorScheme.surfaceContainerHighest,
      child: const Center(child: Icon(Icons.landscape_outlined, size: 40)),
    );
    return Semantics(
      image: true,
      label: label ?? 'Ảnh địa điểm',
      child: SizedBox(
        height: height,
        width: double.infinity,
        child: url == null || url!.isEmpty
            ? fallback
            : CachedNetworkImage(
                imageUrl: url!,
                fit: BoxFit.cover,
                placeholder: (_, _) => fallback,
                errorWidget: (_, _, _) => fallback,
              ),
      ),
    );
  }
}

class LadoEmpty extends StatelessWidget {
  const LadoEmpty({super.key, required this.title, this.message, this.onRetry});
  final String title;
  final String? message;
  final VoidCallback? onRetry;
  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, constraints) {
      final content = Padding(
        padding: const EdgeInsets.all(32),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 420),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.travel_explore_outlined, size: 42),
              const SizedBox(height: 20),
              Text(
                title,
                textAlign: TextAlign.center,
                style: Theme.of(context).textTheme.titleLarge,
              ),
              if (message != null) ...[
                const SizedBox(height: 12),
                Text(message!, textAlign: TextAlign.center),
              ],
              if (onRetry != null) ...[
                const SizedBox(height: 24),
                OutlinedButton.icon(
                  onPressed: onRetry,
                  icon: const Icon(Icons.refresh),
                  label: const Text('Thử lại'),
                ),
              ],
            ],
          ),
        ),
      );
      return constraints.hasBoundedHeight
          ? Center(child: SingleChildScrollView(child: content))
          : Center(child: content);
    },
  );
}

class LadoSection extends StatelessWidget {
  const LadoSection({
    super.key,
    required this.title,
    this.action,
    this.onAction,
  });
  final String title;
  final String? action;
  final VoidCallback? onAction;
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(top: 28, bottom: 16),
    child: LayoutBuilder(
      builder: (context, box) {
        final heading = Semantics(
          header: true,
          child: Text(title, style: Theme.of(context).textTheme.headlineSmall),
        );
        final link = action == null
            ? null
            : TextButton(onPressed: onAction, child: Text(action!));
        if (box.maxWidth < 480 ||
            MediaQuery.textScalerOf(context).scale(16) > 20) {
          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [heading, if (link != null) link],
          );
        }
        return Row(
          children: [
            Expanded(child: heading),
            if (link != null) link,
          ],
        );
      },
    ),
  );
}

class LadoAsyncView extends StatefulWidget {
  const LadoAsyncView({super.key, required this.load, required this.builder});
  final Future<dynamic> Function() load;
  final Widget Function(BuildContext, dynamic) builder;
  @override
  State<LadoAsyncView> createState() => _LadoAsyncViewState();
}

class _LadoAsyncViewState extends State<LadoAsyncView> {
  late Future<dynamic> future;
  @override
  void initState() {
    super.initState();
    future = widget.load();
  }

  Future<void> reload() async {
    setState(() {
      future = widget.load();
    });
    try {
      await future;
    } catch (_) {
      /* FutureBuilder displays failure. */
    }
  }

  @override
  Widget build(BuildContext context) => FutureBuilder<dynamic>(
    future: future,
    builder: (context, snapshot) {
      if (snapshot.connectionState != ConnectionState.done) {
        return const Center(child: CircularProgressIndicator());
      }
      if (snapshot.hasError) {
        return LadoEmpty(
          title: 'Chưa tải được nội dung',
          message: ErrorMessage.from(snapshot.error!),
          onRetry: reload,
        );
      }
      return RefreshIndicator(
        onRefresh: reload,
        child: widget.builder(context, snapshot.data),
      );
    },
  );
}

void ladoOpen(BuildContext context, Widget page) =>
    Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => page));
