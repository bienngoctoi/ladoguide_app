import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/base/api_payload.dart';
import '../../../../core/base/error_message.dart';
import '../../domain/repositories/catalog_repository.dart';
import '../helpers/catalog_pagination.dart';
import 'catalog_event.dart';
import 'catalog_state.dart';

enum CatalogResource {
  articles,
  vouchers,
  savedVouchers,
  reviews,
  myReviews,
  placeReviews,
}

/// Screen-owned list state shared by catalog lists with the same pagination API.
class CatalogBloc extends Bloc<CatalogEvent, CatalogState> {
  CatalogBloc(this._repository, {required this.resource, this.placeId})
    : super(const CatalogState()) {
    on<CatalogRequested>(_onRequested);
    on<CatalogFiltersRequested>(_onFilters);
    on<CatalogReviewDeleted>((event, emit) async {
      try {
        await _repository.deleteReview(event.id);
        event.completion.complete();
      } catch (error, stack) {
        event.completion.completeError(error, stack);
      }
    });
    on<CatalogAccessDenied>((event, emit) {
      _generation++;
      emit(
        CatalogState(
          filters: state.filters,
          status: CatalogStatus.failure,
          message: event.message,
        ),
      );
    });
  }

  final CatalogRepository _repository;
  final CatalogResource resource;
  final String? placeId;
  int _generation = 0;

  Future<void> _onFilters(
    CatalogFiltersRequested event,
    Emitter<CatalogState> emit,
  ) async {
    try {
      final filters = <String, List<Map<String, dynamic>>>{};
      switch (resource) {
        case CatalogResource.articles:
          filters['categories'] = ApiPayload.items(
            await _repository.categories(),
          );
        case CatalogResource.vouchers:
          final values = await Future.wait([
            _repository.areas(),
            _repository.types(),
          ]);
          filters['areas'] = ApiPayload.items(values[0]);
          filters['types'] = ApiPayload.items(values[1]);
        case CatalogResource.reviews:
        case CatalogResource.myReviews:
        case CatalogResource.placeReviews:
          filters['vibes'] = ApiPayload.items(await _repository.vibes());
        case CatalogResource.savedVouchers:
          return;
      }
      if (!emit.isDone) {
        emit(
          CatalogState(
            status: state.status,
            items: state.items,
            page: state.page,
            hasMore: state.hasMore,
            loadingMore: state.loadingMore,
            message: state.message,
            filters: filters,
          ),
        );
      }
    } catch (_) {
      // Lists remain available even when optional filters cannot be loaded.
    }
  }

  void invalidate() => _generation++;

  Future<void> request(Map<String, dynamic> query, {bool more = false}) {
    if (isClosed) return Future<void>.value();
    final event = CatalogRequested(query: Map.of(query), more: more);
    add(event);
    return event.completion.future;
  }

  Future<void> _onRequested(
    CatalogRequested event,
    Emitter<CatalogState> emit,
  ) async {
    if (event.more &&
        (state.loadingMore ||
            state.status == CatalogStatus.loading ||
            !state.hasMore)) {
      event.completion.complete();
      return;
    }
    final generation = event.more ? _generation : ++_generation;
    final previous = state;
    final page = event.more ? previous.page + 1 : 1;
    emit(
      CatalogState(
        filters: state.filters,
        status: event.more ? previous.status : CatalogStatus.loading,
        items: previous.items,
        page: previous.page,
        hasMore: previous.hasMore,
        loadingMore: event.more,
      ),
    );
    try {
      final query = {...event.query, 'per_page': 12, 'page': page};
      final raw = await switch (resource) {
        CatalogResource.articles => _repository.articles(query),
        CatalogResource.vouchers => _repository.vouchers(query),
        CatalogResource.savedVouchers => _repository.savedVouchers(query),
        CatalogResource.reviews => _repository.reviews(query),
        CatalogResource.myReviews => _repository.myReviews(query),
        CatalogResource.placeReviews => _repository.placeReviews(
          placeId!,
          query,
        ),
      };
      if (generation != _generation || emit.isDone) return;
      final items = ApiPayload.items(raw);
      emit(
        CatalogState(
          filters: state.filters,
          status: CatalogStatus.success,
          items: List.unmodifiable(
            event.more ? [...previous.items, ...items] : items,
          ),
          page: page,
          hasMore: hasNextPage(raw, page, items.length),
        ),
      );
    } catch (error) {
      if (generation != _generation || emit.isDone) return;
      emit(
        CatalogState(
          filters: state.filters,
          status: CatalogStatus.failure,
          items: previous.items,
          page: previous.page,
          hasMore: previous.hasMore,
          message: ErrorMessage.from(error),
        ),
      );
    } finally {
      event.completion.complete();
    }
  }
}
