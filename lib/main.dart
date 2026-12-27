import 'package:firebase_core/firebase_core.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'app.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  // Run `flutterfire configure` (or add google-services.json and
  // GoogleService-Info.plist) before the first start. See README.md.
  await Firebase.initializeApp();
  runApp(const ProviderScope(child: EuviApp()));
}
