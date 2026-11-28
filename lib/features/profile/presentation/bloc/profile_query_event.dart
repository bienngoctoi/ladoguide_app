import 'dart:async';

import 'package:equatable/equatable.dart';

enum ProfileQueryKind {
  publicProfile,
  profileViews,
  searchPlaces,
  taxonomy,
  taxonomies,
  resolveMapUrl,
  geocodeAddress,
}

class ProfileQuery extends Equatable {
  const ProfileQuery(this.kind, {this.value = ''});

  final ProfileQueryKind kind;
  final String value;

  @override
  List<Object?> get props => [kind, value];
}

abstract class ProfileQueryEvent extends Equatable {
  const ProfileQueryEvent();
}

class ProfileQueryRequested extends ProfileQueryEvent {
  const ProfileQueryRequested(this.query, this.completion);

  final ProfileQuery query;
  final Completer<dynamic> completion;

  @override
  List<Object?> get props => [query, completion];
}
