import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import 'core/constants/app_constants.dart';
import 'core/di/injection.dart';
import 'core/routes/app_router.dart';
import 'core/theme/app_theme.dart';
import 'shared/brand/brand_mark.dart';

class FinanceBeeApp extends StatefulWidget {
  const FinanceBeeApp({super.key, required this.dependencies});

  final AppDependencies dependencies;

  @override
  State<FinanceBeeApp> createState() => _FinanceBeeAppState();
}

class _FinanceBeeAppState extends State<FinanceBeeApp> {
  late final _router = AppRouter.create(widget.dependencies.session);
  var _logosPrecached = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_logosPrecached) return;
    _logosPrecached = true;
    precacheImage(const AssetImage(BrandLockup.asset), context);
    precacheImage(const AssetImage(BrandLockup.assetOnDark), context);
    precacheImage(const AssetImage(BrandLogo.asset), context);
  }

  @override
  void dispose() {
    _router.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: widget.dependencies.providers,
      child: MaterialApp.router(
        title: AppConstants.appName,
        debugShowCheckedModeBanner: false,
        theme: AppTheme.light,
        darkTheme: AppTheme.dark,
        themeMode: ThemeMode.light,
        routerConfig: _router,
        builder: (context, child) {
          final mediaQuery = MediaQuery.of(context);
          return MediaQuery(
            data: mediaQuery.copyWith(
              textScaler: mediaQuery.textScaler.clamp(
                minScaleFactor: 0.85,
                maxScaleFactor: 1.3,
              ),
            ),
            child: child ?? const SizedBox.shrink(),
          );
        },
      ),
    );
  }
}

Future<void> bootstrap() async {
  WidgetsFlutterBinding.ensureInitialized();
  await SystemChrome.setPreferredOrientations([
    DeviceOrientation.portraitUp,
    DeviceOrientation.portraitDown,
    DeviceOrientation.landscapeLeft,
    DeviceOrientation.landscapeRight,
  ]);
  SystemChrome.setSystemUIOverlayStyle(
    const SystemUiOverlayStyle(
      statusBarColor: Colors.transparent,
      statusBarIconBrightness: Brightness.dark,
    ),
  );
  runApp(FinanceBeeApp(dependencies: AppDependencies.create()));
}
