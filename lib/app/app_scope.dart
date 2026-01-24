import 'package:flutter/material.dart';

import 'bootstrap.dart';

class AppScope extends InheritedWidget {
  const AppScope({
    super.key,
    required this.bootstrap,
    required super.child,
  });

  final AppBootstrap bootstrap;

  static AppBootstrap of(BuildContext context) {
    final scope = context.dependOnInheritedWidgetOfExactType<AppScope>();
    if (scope == null) {
      throw FlutterError('AppScope not found in widget tree.');
    }
    return scope.bootstrap;
  }

  @override
  bool updateShouldNotify(AppScope oldWidget) => false;
}
