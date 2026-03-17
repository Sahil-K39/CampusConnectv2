import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'app_controller.dart';
import '../core/navigation/app_navigator.dart';
import '../core/theme/app_theme.dart';
import '../features/home/presentation/campusconnect_shell.dart';

class CampusConnectApp extends StatelessWidget {
  const CampusConnectApp({
    super.key,
    required this.controller,
  });

  final AppController controller;

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider<AppController>.value(
      value: controller,
      child: MaterialApp(
        title: 'CampusConnect Mobile',
        debugShowCheckedModeBanner: false,
        navigatorKey: appNavigatorKey,
        theme: AppTheme.dark(),
        home: const CampusConnectShell(),
      ),
    );
  }
}
