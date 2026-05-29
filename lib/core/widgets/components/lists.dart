import 'package:flutter/material.dart';

class PaginationListView extends StatelessWidget {
  const PaginationListView({
    super.key,
    required this.itemCount,
    required this.itemBuilder,
  });

  final int itemCount;
  final Widget Function(BuildContext, int) itemBuilder;

  @override
  Widget build(BuildContext context) =>
      ListView.builder(itemCount: itemCount, itemBuilder: itemBuilder);
}

class PullToRefresh extends StatelessWidget {
  const PullToRefresh({
    super.key,
    required this.child,
    required this.onRefresh,
  });

  final Widget child;
  final Future<void> Function() onRefresh;

  @override
  Widget build(BuildContext context) =>
      RefreshIndicator(onRefresh: onRefresh, child: child);
}

class InfiniteScrollList extends StatefulWidget {
  const InfiniteScrollList({
    super.key,
    required this.children,
    required this.onLoadMore,
  });

  final List<Widget> children;
  final VoidCallback onLoadMore;

  @override
  State<InfiniteScrollList> createState() => _InfiniteScrollListState();
}

class _InfiniteScrollListState extends State<InfiniteScrollList> {
  final _controller = ScrollController();

  @override
  void initState() {
    super.initState();
    _controller.addListener(() {
      if (_controller.position.pixels >=
          _controller.position.maxScrollExtent - 50) {
        widget.onLoadMore();
      }
    });
  }

  @override
  Widget build(BuildContext context) =>
      ListView(controller: _controller, children: widget.children);
}
