import 'package:flutter/widgets.dart';

import 'app.dart' as app;

/// Boots the application UI immediately without an extra black deferred-load frame.
void main() {
  WidgetsFlutterBinding.ensureInitialized();
  app.start();
}
