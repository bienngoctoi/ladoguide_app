import 'package:flutter/widgets.dart';

import 'app.dart';
import 'core/services/auth_flow_coordinator.dart';
import 'di/injection.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await configureDependencies();
  sl<AuthFlowCoordinator>().start();
  runApp(const LadoguideApp());
}
