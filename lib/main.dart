import 'package:firebase_core/firebase_core.dart';
import 'package:material_ui/material_ui.dart';

import 'app_state.dart';
import 'config.dart';
import 'screens/home_shell.dart';
import 'services/account_service.dart';
import 'services/firebase_account_service.dart';
import 'services/holiday_api.dart';
import 'theme.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  AccountService? account;
  if (isFirebaseConfigured) {
    await Firebase.initializeApp(options: firebaseOptions);
    account = FirebaseAccountService();
  }

  runApp(
    RedDayApp(
      state: AppState(
        api: HolidayApi(serviceKey: dataGoKrKey),
        account: account,
      ),
    ),
  );
}

class RedDayApp extends StatelessWidget {
  const RedDayApp({super.key, required this.state});
  final AppState state;

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: '빨간날 플래너',
      debugShowCheckedModeBanner: false,
      theme: buildTheme(),
      home: HomeShell(state: state),
    );
  }
}
