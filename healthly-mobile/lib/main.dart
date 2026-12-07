import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:provider/provider.dart';

import 'api/api_client.dart';
import 'api/token_storage.dart';
import 'screens/home_shell.dart';
import 'screens/welcome_screen.dart';
import 'state/auth_controller.dart';
import 'state/locale_controller.dart';
import 'state/notifications_controller.dart';
import 'state/records_notifier.dart';
import 'theme.dart';
import 'widgets/logo.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  SystemChrome.setSystemUIOverlayStyle(const SystemUiOverlayStyle(
    statusBarColor: Colors.transparent,
    statusBarIconBrightness: Brightness.dark,
  ));

  final storage = TokenStorage();
  final api = ApiClient(storage: storage);
  final locale = LocaleController(storage);
  final auth = AuthController(api);

  await locale.load();
  auth.bootstrap(); // без await: пока проверяем сессию, показываем заставку

  runApp(MultiProvider(
    providers: [
      Provider<ApiClient>.value(value: api),
      ChangeNotifierProvider<LocaleController>.value(value: locale),
      ChangeNotifierProvider<AuthController>.value(value: auth),
      // Экраны берут его через read() и подписываются сами: перезагружают данные, а не перестраиваются
      ChangeNotifierProvider<RecordsNotifier>(create: (_) => RecordsNotifier()),
      ChangeNotifierProvider<NotificationsController>(create: (_) => NotificationsController(api)),
    ],
    child: const HealthlyApp(),
  ));
}

class HealthlyApp extends StatefulWidget {
  const HealthlyApp({super.key});

  @override
  State<HealthlyApp> createState() => _HealthlyAppState();
}

class _HealthlyAppState extends State<HealthlyApp> {
  final _navigatorKey = GlobalKey<NavigatorState>();
  AuthStatus? _lastStatus;

  @override
  Widget build(BuildContext context) {
    final locale = context.watch<LocaleController>();
    final status = context.watch<AuthController>().status;

    // Вход/выход меняет корневой экран; экраны входа и регистрации, открытые поверх, закрываем.
    if (_lastStatus != null && _lastStatus != status) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        _navigatorKey.currentState?.popUntil((route) => route.isFirst);
      });
    }
    _lastStatus = status;

    return MaterialApp(
      navigatorKey: _navigatorKey,
      title: 'Healthly',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light(),
      locale: locale.locale,
      supportedLocales: const [Locale('en'), Locale('tr')],
      localizationsDelegates: GlobalMaterialLocalizations.delegates,
      home: switch (status) {
        AuthStatus.unknown => const _Splash(),
        AuthStatus.signedOut => const WelcomeScreen(),
        AuthStatus.signedIn => const HomeShell(),
      },
    );
  }
}

class _Splash extends StatelessWidget {
  const _Splash();

  @override
  Widget build(BuildContext context) => const Scaffold(body: Center(child: HealthlyLogo(size: 30)));
}
