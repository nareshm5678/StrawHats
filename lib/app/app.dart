import 'package:flutter/material.dart';

import '../core/app_theme.dart';
import '../features/auth/auth_gate.dart';
import 'app_scope.dart';
import 'bootstrap.dart';

class SpendceptionApp extends StatelessWidget {
  const SpendceptionApp({super.key, required this.bootstrap});

  final AppBootstrap bootstrap;

  @override
  Widget build(BuildContext context) {
    return AppScope(
      bootstrap: bootstrap,
      child: MaterialApp(
        debugShowCheckedModeBanner: false,
        title: 'Spendception',
        theme: AppTheme.lightTheme,
        home: const AuthGate(),
      ),
    );
  }
}
