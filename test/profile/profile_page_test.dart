import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ladoguide_app/core/services/bottom_sheet_service.dart';
import 'package:ladoguide_app/core/services/navigation_service.dart';
import 'package:ladoguide_app/di/injection.dart';
import 'package:ladoguide_app/features/auth/domain/repositories/auth_repository.dart';
import 'package:ladoguide_app/features/auth/presentation/bloc/auth_bloc.dart';
import 'package:ladoguide_app/features/profile/presentation/pages/profile_page.dart';

class _Repository implements AuthRepository {
  bool loggedIn = false;
  int logouts = 0;

  @override
  Future<bool> isLoggedIn() async => loggedIn;

  @override
  Future<void> clearSession() async {
    loggedIn = false;
  }

  @override
  Future<void> login({required String email, required String password}) async {
    loggedIn = true;
  }

  @override
  Future<void> logout() async {
    logouts++;
    loggedIn = false;
  }

  @override
  Future<bool> refreshToken() async => loggedIn;
}

class _LoginSheet extends BottomSheetService {
  _LoginSheet() : super(NavigationService());
  int opens = 0;

  @override
  Future<void> showLoginBottomSheet() async {
    opens++;
  }
}

void main() {
  testWidgets('Profile follows guest, authenticated and logged-out states', (
    tester,
  ) async {
    await sl.reset();
    addTearDown(sl.reset);
    final sheet = _LoginSheet();
    sl.registerSingleton<BottomSheetService>(sheet);
    final repository = _Repository();
    final bloc = AuthBloc(repository);
    addTearDown(bloc.close);

    await tester.pumpWidget(
      BlocProvider.value(
        value: bloc,
        child: const MaterialApp(home: Scaffold(body: ProfilePage())),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Khách du lịch'), findsOneWidget);
    expect(find.text('Đăng xuất'), findsNothing);
    await tester.tap(find.text('Đăng nhập'));
    await tester.pumpAndSettle();
    expect(sheet.opens, 1);

    repository.loggedIn = true;
    await bloc.restoreSession();
    await tester.pumpAndSettle();
    expect(find.text('Tài khoản đã đăng nhập'), findsOneWidget);
    expect(find.text('Khách du lịch'), findsNothing);
    expect(find.text('Đăng nhập'), findsNothing);
    await tester.tap(find.text('Đăng xuất'));
    await tester.pumpAndSettle();
    expect(repository.logouts, 1);
    expect(find.text('Khách du lịch'), findsOneWidget);
    expect(find.text('Đăng xuất'), findsNothing);
  });
}
