import 'package:flutter/material.dart';

import '../../features/auth/presentation/widgets/login_bottom_sheet.dart';
import 'navigation_service.dart';

class BottomSheetService {
  BottomSheetService(this._navigationService);

  final NavigationService _navigationService;
  bool _isShowing = false;

  Future<void> showLoginBottomSheet() async {
    final context = _navigationService.context;
    if (context == null || _isShowing) return;
    _isShowing = true;
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: Colors.transparent,
      barrierColor: Colors.black54,
      builder: (_) => const LoginBottomSheet(),
    );
    _isShowing = false;
  }
}
