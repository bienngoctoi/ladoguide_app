import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ladoguide_app/core/services/navigation_service.dart';
import 'package:ladoguide_app/core/services/toast_service.dart';
import 'package:ladoguide_app/di/injection.dart';
import 'package:ladoguide_app/features/auth/domain/repositories/auth_repository.dart';
import 'package:ladoguide_app/features/auth/presentation/bloc/auth_bloc.dart';
import 'package:ladoguide_app/features/auth/presentation/widgets/login_bottom_sheet.dart';

class _LoginRepository extends Fake implements AuthRepository {
  String? email;
  String? password;

  @override
  Future<void> login({required String email, required String password}) async {
    this.email = email;
    this.password = password;
    throw Exception('Invalid credentials');
  }
}

class _SilentToast extends ToastService {
  _SilentToast() : super(NavigationService());

  @override
  Future<void> showLoading([String message = '']) async {}
  @override
  void dismissLoading() {}
  @override
  void error(String message) {}
}

void main() {
  late _LoginRepository repository;
  late AuthBloc bloc;

  setUp(() async {
    await sl.reset();
    repository = _LoginRepository();
    bloc = AuthBloc(repository);
    sl.registerSingleton<ToastService>(_SilentToast());
  });

  tearDown(() async {
    await bloc.close();
    await sl.reset();
  });

  Future<void> mount(WidgetTester tester) async {
    await tester.pumpWidget(
      BlocProvider<AuthBloc>.value(
        value: bloc,
        child: const MaterialApp(home: Scaffold(body: LoginBottomSheet())),
      ),
    );
  }

  testWidgets('login form normalizes email and preserves password exactly', (
    tester,
  ) async {
    await mount(tester);
    await tester.enterText(
      find.byType(TextFormField).at(0),
      '  test@example.com  ',
    );
    await tester.enterText(find.byType(TextFormField).at(1), '  my-password  ');
    await tester.ensureVisible(find.text('Đăng nhập'));
    await tester.tap(find.text('Đăng nhập'));
    await tester.pumpAndSettle();

    expect(repository.email, 'test@example.com');
    expect(repository.password, '  my-password  ');
    expect(find.text('Đăng nhập tài khoản'), findsOneWidget);
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('invalid form displays validation and sends no login request', (
    tester,
  ) async {
    await mount(tester);
    await tester.enterText(find.byType(TextFormField).at(0), 'invalid-email');
    await tester.enterText(find.byType(TextFormField).at(1), '');
    await tester.ensureVisible(find.text('Đăng nhập'));
    await tester.tap(find.text('Đăng nhập'));
    await tester.pumpAndSettle();

    expect(find.text('Vui lòng nhập email hợp lệ'), findsOneWidget);
    expect(find.text('Vui lòng nhập mật khẩu'), findsOneWidget);
    expect(repository.email, isNull);
    expect(repository.password, isNull);
    await tester.pumpWidget(const SizedBox.shrink());
  });
}
