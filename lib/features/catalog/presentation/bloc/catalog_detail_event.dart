import 'dart:async';

abstract class CatalogDetailEvent {
  CatalogDetailEvent();
  final Completer<dynamic> completion = Completer<dynamic>();
}

enum CatalogDetailResource {
  place,
  article,
  voucher,
  featuredPlaces,
  premiumPlaces,
  reviewStatistics,
  vibes,
}

class CatalogDetailRequested extends CatalogDetailEvent {
  CatalogDetailRequested(this.resource, {this.id});
  final CatalogDetailResource resource;
  final String? id;
}

class CatalogFavoriteRequested extends CatalogDetailEvent {
  CatalogFavoriteRequested(this.id, this.session);
  final String id;
  final int session;
}

class CatalogFavoriteToggled extends CatalogDetailEvent {
  CatalogFavoriteToggled(this.id, this.session);
  final String id;
  final int session;
}

class CatalogVoucherToggled extends CatalogDetailEvent {
  CatalogVoucherToggled(this.id, this.session);
  final String id;
  final int session;
}

class CatalogReviewSaved extends CatalogDetailEvent {
  CatalogReviewSaved(this.data, {this.id});
  final Map<String, dynamic> data;
  final String? id;
}
