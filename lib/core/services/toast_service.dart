import 'package:flutter/material.dart';

import 'navigation_service.dart';

enum AppToastType { info, success, error, warning }

class ToastService {
  ToastService(this._navigationService);

  final NavigationService _navigationService;
  bool _isLoadingVisible = false;

  BuildContext? get _context => _navigationService.context;

  void show({
    required AppToastType type,
    required String message,
    Duration duration = const Duration(seconds: 3),
  }) {
    final context = _context;
    if (context == null || message.isEmpty) return;

    final scaffoldMessenger = ScaffoldMessenger.of(context);
    scaffoldMessenger.hideCurrentSnackBar();

    final style = _resolveStyle(type);
    scaffoldMessenger.showSnackBar(
      SnackBar(
        behavior: SnackBarBehavior.floating,
        margin: const EdgeInsets.all(16),
        duration: duration,
        backgroundColor: style.background,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
        content: Row(
          children: [
            Icon(style.icon, color: Colors.white),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                message,
                style: const TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  void info(String message) => show(type: AppToastType.info, message: message);
  void success(String message) => show(type: AppToastType.success, message: message);
  void error(String message) => show(type: AppToastType.error, message: message);
  void warning(String message) => show(type: AppToastType.warning, message: message);

  Future<void> showLoading([String message = 'Đang xử lý...']) async {
    final context = _context;
    if (context == null || _isLoadingVisible) return;
    _isLoadingVisible = true;
    await showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (_) {
        return PopScope(
          canPop: false,
          child: Dialog(
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 16),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const SizedBox.square(
                    dimension: 20,
                    child: CircularProgressIndicator(strokeWidth: 2.2),
                  ),
                  const SizedBox(width: 12),
                  Flexible(
                    child: Text(
                      message,
                      style: const TextStyle(fontWeight: FontWeight.w600),
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  void dismissLoading() {
    final context = _context;
    if (context == null || !_isLoadingVisible) return;
    Navigator.of(context, rootNavigator: true).pop();
    _isLoadingVisible = false;
  }

  _ToastStyle _resolveStyle(AppToastType type) {
    switch (type) {
      case AppToastType.success:
        return const _ToastStyle(Color(0xFF0E9F6E), Icons.check_circle_rounded);
      case AppToastType.error:
        return const _ToastStyle(Color(0xFFE02424), Icons.error_rounded);
      case AppToastType.warning:
        return const _ToastStyle(Color(0xFFF59E0B), Icons.warning_rounded);
      case AppToastType.info:
        return const _ToastStyle(Color(0xFF1D4ED8), Icons.info_rounded);
    }
  }
}

class _ToastStyle {
  const _ToastStyle(this.background, this.icon);
  final Color background;
  final IconData icon;
}
