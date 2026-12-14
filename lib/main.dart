import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'app.dart';
import 'core/firebase/firebase_bootstrap.dart';
import 'data/local/local_json_store.dart';
import 'presentation/providers/app_providers.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await initializeDateFormatting('tr_TR');

  final prefs = await SharedPreferences.getInstance();
  final store = await LocalJsonStore.open();
  final firebaseResult = await FirebaseBootstrap.tryInitialize();

  runApp(
    ProviderScope(
      overrides: [
        inMemoryStoreProvider.overrideWithValue(store),
        sharedPreferencesProvider.overrideWithValue(prefs),
        firebaseBootstrapProvider.overrideWithValue(firebaseResult),
      ],
      child: const DipnotApp(),
    ),
  );
}
