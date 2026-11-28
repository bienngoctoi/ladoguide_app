import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../../core/design/app_design.dart';
import '../../../../di/injection.dart';
import '../../domain/repositories/catalog_repository.dart';
import '../bloc/catalog_detail_bloc.dart';
import '../bloc/catalog_detail_event.dart';
import '../bloc/catalog_detail_state.dart';

/// Each catalog resource view owns its BLoC, including retry and read errors.
class CatalogDetailView extends StatefulWidget {
  const CatalogDetailView({
    super.key,
    required this.resource,
    this.id,
    required this.builder,
  });
  final CatalogDetailResource resource;
  final String? id;
  final Widget Function(BuildContext, dynamic) builder;
  @override
  State<CatalogDetailView> createState() => _CatalogDetailViewState();
}

class _CatalogDetailViewState extends State<CatalogDetailView> {
  late final CatalogDetailBloc _bloc = CatalogDetailBloc(
    sl<CatalogRepository>(),
  );
  void _load() =>
      _bloc.request(CatalogDetailRequested(widget.resource, id: widget.id));
  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void didUpdateWidget(CatalogDetailView oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.id != widget.id || oldWidget.resource != widget.resource) {
      _load();
    }
  }

  @override
  void dispose() {
    _bloc.close();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) =>
      BlocBuilder<CatalogDetailBloc, CatalogDetailState>(
        bloc: _bloc,
        builder: (context, state) {
          if (state.status == CatalogDetailStatus.initial ||
              state.status == CatalogDetailStatus.loading) {
            return const Center(child: CircularProgressIndicator());
          }
          if (state.status == CatalogDetailStatus.failure) {
            return LadoEmpty(
              title: 'Chưa tải được dữ liệu',
              message: state.message,
              onRetry: _load,
            );
          }
          return widget.builder(context, state.data);
        },
      );
}
