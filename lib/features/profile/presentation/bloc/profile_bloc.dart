import 'package:flutter_bloc/flutter_bloc.dart';

class ProfileEvent {}

class ProfileState {
  const ProfileState({this.name = 'Guest'});
  final String name;
}

class ProfileBloc extends Bloc<ProfileEvent, ProfileState> {
  ProfileBloc() : super(const ProfileState());
}
