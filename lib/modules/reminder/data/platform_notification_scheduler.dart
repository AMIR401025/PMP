export 'platform_notification_scheduler_stub.dart'
    if (dart.library.js_interop) 'web_notification_scheduler.dart'
    if (dart.library.io) 'local_notification_scheduler.dart';
