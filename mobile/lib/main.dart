import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:http/http.dart' as http;

import 'core/network/api_client.dart';
import 'core/session/session_storage.dart';
import 'core/session/session_store.dart';
import 'core/theme/app_theme.dart';
import 'core/di/providers.dart';
import 'core/widgets/app_entry.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Sesi terakhir dibaca sebelum UI dibangun supaya aplikasi bisa langsung
  // melanjutkan penugasan yang masih terbuka di server.
  final storage = SessionStorage();
  final store = SessionStore(sink: storage);
  await storage.restoreInto(store);

  runApp(SmartParkApp(sessionStore: store));
}

class SmartParkApp extends StatelessWidget {
  const SmartParkApp({super.key, this.httpClient, this.sessionStore});

  /// Klien HTTP pengganti untuk pengujian; `null` berarti klien sungguhan.
  final http.Client? httpClient;

  /// Sesi hasil pemulihan dari penyimpanan lokal; `null` saat pengujian.
  final SessionStore? sessionStore;

  @override
  Widget build(BuildContext context) {
    return ProviderScope(
      overrides: [
        if (httpClient != null)
          apiClientProvider.overrideWithValue(ApiClient(client: httpClient)),
        if (sessionStore != null)
          sessionStoreProvider.overrideWithValue(sessionStore!),
      ],
      child: MaterialApp(
        title: 'SmartPark Kampus',
        debugShowCheckedModeBanner: false,
        theme: AppTheme.light(),
        home: const EntryPoint(),
      ),
    );
  }
}
