import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';

import 'data/repositories/spirals_repository.dart';
import 'data/services/auth_service.dart';
import 'data/services/firestore_service.dart';
import 'firebase_options.dart';
import 'ui/core/navigation/app_router.dart';
import 'ui/core/navigation/url_strategy_stub.dart'
    if (dart.library.js_interop) 'ui/core/navigation/url_strategy_web.dart';
import 'ui/core/state/spirals_store.dart';
import 'ui/core/theme/spirals_theme.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  configureUrlStrategy();

  await Firebase.initializeApp(
    options: DefaultFirebaseOptions.currentPlatform,
  );

  SystemChrome.setSystemUIOverlayStyle(
    const SystemUiOverlayStyle(
      statusBarColor: Colors.transparent,
      statusBarIconBrightness: Brightness.light,
      systemNavigationBarColor: SpiralsColors.canvas,
      systemNavigationBarIconBrightness: Brightness.light,
    ),
  );

  final authService = AuthService();
  final firestoreService = FirestoreService();
  final repository = SpiralsRepository(firestoreService: firestoreService);
  final store = SpiralsStore(
    authService: authService,
    repository: repository,
  );

  runApp(SpiralsApp(store: store));
}

class SpiralsApp extends StatefulWidget {
  const SpiralsApp({super.key, required this.store});

  final SpiralsStore store;

  @override
  State<SpiralsApp> createState() => _SpiralsAppState();
}

class _SpiralsAppState extends State<SpiralsApp> {
  late final GoRouter _router = createSpiralsRouter(widget.store);

  @override
  void dispose() {
    _router.dispose();
    widget.store.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp.router(
      title: 'Spirals',
      debugShowCheckedModeBanner: false,
      theme: SpiralsTheme.build(),
      routerConfig: _router,
    );
  }
}
