import 'package:flutter_bloc/flutter_bloc.dart';

import '../../domain/repositories/home_repository.dart';
import 'home_event.dart';
import 'home_state.dart';

class HomeBloc extends Bloc<HomeEvent, HomeState> {
  HomeBloc(this._homeRepository) : super(const HomeState()) {
    on<HomeRequested>(_onRequested);
  }

  final HomeRepository _homeRepository;

  Future<void> _onRequested(
    HomeRequested event,
    Emitter<HomeState> emit,
  ) async {
    if (state.status == HomeStatus.loading) return;
    emit(state.copyWith(status: HomeStatus.loading));
    try {
      final destinations = await _homeRepository.getFeaturedDestinations();
      emit(
        state.copyWith(status: HomeStatus.success, destinations: destinations),
      );
    } catch (_) {
      emit(
        state.copyWith(
          status: HomeStatus.failure,
          message: 'Không tải được dữ liệu Home',
        ),
      );
    }
  }
}
