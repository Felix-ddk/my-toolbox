import 'package:flutter/material.dart';

import 'core/home/home_shell.dart';
import 'core/router/app_router.dart';
import 'core/theme/app_theme.dart';
import 'package:flutter_localizations/flutter_localizations.dart';

void main() {
  runApp(const MyToolsbagApp());
}

class MyToolsbagApp extends StatelessWidget {
  const MyToolsbagApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: '我的工具箱',
      debugShowCheckedModeBanner: false,
      theme: buildAppTheme(),
      locale: const Locale('zh', 'CN'),
      supportedLocales: const [Locale('zh', 'CN'), Locale('en')],
      localizationsDelegates: const [
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      onGenerateRoute: AppRouter.generateRoute,
      home: const HomeShell(),
    );
  }
}
