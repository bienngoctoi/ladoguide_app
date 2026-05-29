import 'package:flutter_bloc/flutter_bloc.dart';

class ExploreEvent {}

class ExploreState {
  const ExploreState({this.keyword = ''});
  final String keyword;
}

class ExploreBloc extends Bloc<ExploreEvent, ExploreState> {
  ExploreBloc() : super(const ExploreState());
}
