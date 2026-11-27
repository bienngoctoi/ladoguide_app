import 'package:flutter/material.dart';

import '../../features/auth/presentation/widgets/login_bottom_sheet.dart';
import 'navigation_service.dart';

class BottomSheetService {
  BottomSheetService(this._navigationService);

  final NavigationService _navigationService;
  Future<void>? _loginSheet;

  Future<void> showLoginBottomSheet() {
    final existing = _loginSheet;
    if (existing != null) return existing;
    final context = _navigationService.context;
    if (context == null) return Future<void>.value();
    final sheet = showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: Colors.transparent,
      barrierColor: Colors.black54,
      builder: (_) => const LoginBottomSheet(),
    );
    final completion = sheet
        .then<void>((_) {})
        .whenComplete(() => _loginSheet = null);
    _loginSheet = completion;
    return completion;
  }
}
