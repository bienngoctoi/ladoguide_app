import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../../core/base/api_payload.dart';
import '../../../../core/base/error_message.dart';
import '../../domain/repositories/catalog_repository.dart';
import '../helpers/catalog_pagination.dart';
import 'catalog_detail_event.dart';
import 'catalog_detail_state.dart';

class CatalogDetailBloc extends Bloc<CatalogDetailEvent, CatalogDetailState> {
  CatalogDetailBloc(this._repository, {int Function()? currentSession})
    : super(const CatalogDetailState()) {
    _currentSession = currentSession;
    on<CatalogReviewSaved>(_saveReview);
    on<CatalogDetailRequested>(_load);
    on<CatalogFavoriteRequested>(_favorite);
    on<CatalogFavoriteToggled>(_toggleFavorite);
    on<CatalogVoucherToggled>(_toggleVoucher);
  }
  final CatalogRepository _repository;
  int Function()? _currentSession;
  int _generation = 0;
  int _favoriteGeneration = 0;

  Future<dynamic> request(CatalogDetailEvent event) {
    if (isClosed) return Future<dynamic>.value();
    add(event);
    return event.completion.future;
  }

  Future<void> _load(
    CatalogDetailRequested event,
    Emitter<CatalogDetailState> emit,
  ) async {
    final generation = ++_generation;
    emit(state.copyWith(status: CatalogDetailStatus.loading));
    try {
      final id = event.id ?? '';
      final data = await switch (event.resource) {
        CatalogDetailResource.place =>
          int.tryParse(id) != null
              ? _repository.place(id)
              : _repository.placeBySlug(id),
        CatalogDetailResource.article =>
          int.tryParse(id) != null
              ? _repository.article(id)
              : _repository.articleBySlug(id),
        CatalogDetailResource.voucher => _repository.voucher(id),
        CatalogDetailResource.featuredPlaces => _repository.featuredPlaces({
          'limit': 100,
        }),
        CatalogDetailResource.premiumPlaces => _repository.premiumPlaces({
          'limit': 100,
        }),
        CatalogDetailResource.reviewStatistics =>
          _repository.reviewStatistics(),
        CatalogDetailResource.vibes => _repository.vibes(),
      };
      if (generation == _generation && !emit.isDone) {
        emit(state.copyWith(status: CatalogDetailStatus.success, data: data));
      }
      event.completion.complete(data);
    } catch (error) {
      if (generation == _generation && !emit.isDone) {
        emit(
          state.copyWith(
            status: CatalogDetailStatus.failure,
            message: ErrorMessage.from(error),
          ),
        );
      }
      // Read errors are rendered from state; callers only need to await completion.
      event.completion.complete();
    }
  }

  Future<bool> _findFavorite(String id) async {
    var page = 1;
    final seen = <String>{};
    while (true) {
      final raw = await _repository.favorites({'per_page': 50, 'page': page});
      final values = ApiPayload.items(raw);
      final ids = values.map((value) {
        final place = value['place'] is Map
            ? Map<String, dynamic>.from(value['place'] as Map)
            : ApiPayload.object(value);
        return '${place['id'] ?? place['place_id'] ?? ''}';
      }).toList();
      if (ids.contains(id) ||
          values.any((value) => '${value['place_id']}' == id)) {
        return true;
      }
      final fresh = ids.where(seen.add).length;
      if (fresh == 0 || !hasNextPage(raw, page, values.length, 50)) {
        return false;
      }
      page++;
    }
  }

  Future<void> _favorite(
    CatalogFavoriteRequested event,
    Emitter<CatalogDetailState> emit,
  ) async {
    final generation = ++_favoriteGeneration;
    try {
      final saved = await _findFavorite(event.id);
      if (generation == _favoriteGeneration &&
          !emit.isDone &&
          (_currentSession == null || _currentSession!() == event.session)) {
        emit(state.copyWith(saved: saved, savedSession: event.session));
      }
      event.completion.complete(saved);
    } catch (error, stack) {
      event.completion.completeError(error, stack);
    }
  }

  Future<void> _toggleFavorite(
    CatalogFavoriteToggled event,
    Emitter<CatalogDetailState> emit,
  ) async {
    if (state.busy ||
        (_currentSession != null && _currentSession!() != event.session)) {
      event.completion.complete();
      return;
    }
    final generation = ++_favoriteGeneration;
    emit(state.copyWith(busy: true));
    try {
      final saved = state.savedSession == event.session && state.saved != null
          ? state.saved!
          : await _findFavorite(event.id);
      if (_currentSession != null && _currentSession!() != event.session) {
        if (!emit.isDone) emit(state.copyWith(busy: false));
        event.completion.complete();
        return;
      }
      if (saved) {
        await _repository.removeFavorite(event.id);
      } else {
        await _repository.addFavorite({
          'place_id': int.tryParse(event.id) ?? event.id,
        });
      }
      if (generation == _favoriteGeneration && !emit.isDone) {
        emit(
          state.copyWith(
            busy: false,
            saved: !saved,
            savedSession: event.session,
          ),
        );
      }
      if (!emit.isDone && state.busy) emit(state.copyWith(busy: false));
      event.completion.complete(!saved);
    } catch (error, stack) {
      if (!emit.isDone) emit(state.copyWith(busy: false));
      event.completion.completeError(error, stack);
    }
  }

  Future<void> _saveReview(
    CatalogReviewSaved event,
    Emitter<CatalogDetailState> emit,
  ) async {
    if (state.busy) {
      event.completion.complete(false);
      return;
    }
    emit(state.copyWith(busy: true));
    try {
      if (event.id == null) {
        await _repository.createReview(event.data);
      } else {
        await _repository.updateReview(event.id!, event.data);
      }
      if (!emit.isDone) emit(state.copyWith(busy: false));
      event.completion.complete(true);
    } catch (error) {
      if (!emit.isDone) {
        emit(state.copyWith(busy: false, message: ErrorMessage.from(error)));
      }
      event.completion.complete(false);
    }
  }

  Future<void> _toggleVoucher(
    CatalogVoucherToggled event,
    Emitter<CatalogDetailState> emit,
  ) async {
    if (state.busy ||
        (_currentSession != null && _currentSession!() != event.session)) {
      event.completion.complete();
      return;
    }
    emit(state.copyWith(busy: true));
    try {
      final raw = await _repository.toggleVoucher(event.id);
      final result = ApiPayload.object(raw);
      final saved = result['saved'] is bool
          ? result['saved'] as bool
          : result['is_saved'] is bool
          ? result['is_saved'] as bool
          : null;
      if (!emit.isDone) {
        emit(
          state.copyWith(
            busy: false,
            saved: saved,
            savedSession: event.session,
            clearSaved: saved == null,
          ),
        );
      }
      event.completion.complete(raw);
    } catch (error, stack) {
      if (!emit.isDone) emit(state.copyWith(busy: false));
      event.completion.completeError(error, stack);
    }
  }
}
