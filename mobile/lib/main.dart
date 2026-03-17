import 'package:flutter/widgets.dart';

import 'app/app_controller.dart';
import 'app/campusconnect_app.dart';
import 'core/notifications/push_notification_service.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await PushNotificationService.instance.initialize();
  final controller = await AppController.create();
  runApp(CampusConnectApp(controller: controller));
  WidgetsBinding.instance.addPostFrameCallback((_) {
    PushNotificationService.instance.flushPendingNavigation();
  });
}
