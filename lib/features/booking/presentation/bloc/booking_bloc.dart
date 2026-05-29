import 'package:flutter_bloc/flutter_bloc.dart';

class BookingEvent {}

class BookingState {
  const BookingState({this.loading = false});
  final bool loading;
}

class BookingBloc extends Bloc<BookingEvent, BookingState> {
  BookingBloc() : super(const BookingState());
}
