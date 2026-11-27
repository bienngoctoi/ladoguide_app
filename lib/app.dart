import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_localizations/flutter_localizations.dart';

import 'core/constants/app_constants.dart';
import 'core/services/navigation_service.dart';
import 'core/theme/app_theme.dart';
import 'di/injection.dart';
import 'features/auth/presentation/bloc/auth_bloc.dart';
import 'features/auth/presentation/bloc/auth_event.dart';
import 'routes/app_router.dart';

class LadoguideApp extends StatefulWidget {
  const LadoguideApp({super.key});

  @override
  State<LadoguideApp> createState() => _LadoguideAppState();
}

class _LadoguideAppState extends State<LadoguideApp> {
  @override
  void initState() {
    super.initState();
    sl<AuthBloc>().add(AuthStarted());
  }

  @override
  Widget build(BuildContext context) {
    return MultiBlocProvider(
      providers: [BlocProvider<AuthBloc>.value(value: sl<AuthBloc>())],
      child: MaterialApp(
        title: AppConstants.appName,
        theme: AppTheme.light(),
        darkTheme: AppTheme.dark(),
        localizationsDelegates: GlobalMaterialLocalizations.delegates,
        supportedLocales: const [Locale('vi'), Locale('en')],
        navigatorKey: sl<NavigationService>().navigatorKey,
        onGenerateRoute: AppRouter.onGenerateRoute,
      ),
    );
  }
}
