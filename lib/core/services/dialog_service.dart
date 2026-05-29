import 'package:flutter/material.dart';

import 'navigation_service.dart';

class DialogService {
  DialogService(this._navigationService);

  final NavigationService _navigationService;

  Future<void> showError(String message) async {
    final context = _navigationService.context;
    if (context == null) return;
    await showDialog<void>(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('Error'),
        content: Text(message),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('OK'),
          ),
        ],
      ),
    );
  }
}
