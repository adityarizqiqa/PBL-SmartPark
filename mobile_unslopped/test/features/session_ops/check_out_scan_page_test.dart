import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

import 'package:mobile/core/di/providers.dart';
import 'package:mobile/core/entities/parking_session.dart';
import 'package:mobile/core/network/api_client.dart';
import 'package:mobile/features/session_ops/presentation/pages/check_out_page.dart';
import 'package:mobile/features/session_ops/presentation/pages/check_out_scan_page.dart';

import '../../helpers/fixtures.dart';

Map<String, dynamic> _sessionJson({
  int id = 89,
  String plateIn = 'N 1234 ABC',
}) {
  return {
    'id': id,
    'nim': '244107020204',
    'plate_in': plateIn,
    'plate_out': null,
    'checked_in_at': '2026-10-12T07:32:00.000Z',
    'checked_out_at': null,
    'status': 'active',
    'match_method': 'plate_exact',
    'verification_note': null,
    'plate_in_photo_path': null,
    'plate_out_photo_path': null,
    'area_id': 1,
    'area_name': 'POS-UTAMA',
    'checked_in_by': {
      'assignment_id': 1,
      'officer_id': 1,
      'officer_name': 'Budi Santoso',
    },
    'checked_out_by': null,
    'events': [],
  };
}

Widget _wrap(http.Client client, Widget child) {
  return ProviderScope(
    overrides: [
      apiClientProvider.overrideWithValue(
        ApiClient(client: client, baseUrl: 'http://test.local'),
      ),
    ],
    child: MaterialApp(home: child),
  );
}

void _bigScreen(WidgetTester tester) {
  tester.view.physicalSize = const Size(1080, 2400);
  tester.view.devicePixelRatio = 2.5;
  addTearDown(tester.view.resetPhysicalSize);
}

void main() {
  testWidgets('plat mirip tampil sebagai kandidat dan bisa dipilih', (
    tester,
  ) async {
    _bigScreen(tester);

    final client = MockClient((request) async {
      final path = request.url.path;
      if (path == '/api/sessions/lookup') {
        return jsonResponse({
          'match_method': 'plate_similar',
          'session': null,
          'candidates': [
            {
              'session_id': 92,
              'plate_in': 'N 1234 ABD',
              'checked_in_at': '2026-10-12T08:15:00.000Z',
              'area_name': 'POS-UTAMA',
            },
            {
              'session_id': 93,
              'plate_in': 'N 1234 ABE',
              'checked_in_at': '2026-10-12T08:20:00.000Z',
              'area_name': 'POS-UTAMA',
            },
          ],
          'message': null,
        });
      }
      if (path == '/api/sessions/92') {
        return jsonResponse(_sessionJson(id: 92, plateIn: 'N 1234 ABD'));
      }
      return notFound();
    });

    await tester.pumpWidget(_wrap(client, const CheckOutScanPage()));
    await tester.pump(const Duration(milliseconds: 300));

    await tester.enterText(find.byType(TextField).first, 'N 1234 ABZ');
    await tester.tap(find.widgetWithText(ElevatedButton, 'Cari'));
    await tester.pumpAndSettle();

    expect(find.text('Plat Mirip Ditemukan (2 kandidat)'), findsOneWidget);
    expect(find.text('N 1234 ABD'), findsOneWidget);
    expect(find.text('N 1234 ABE'), findsOneWidget);
    // Fallback manual tetap tersedia di samping kandidat.
    expect(find.text('Cari Manual'), findsOneWidget);

    await tester.tap(find.widgetWithText(ElevatedButton, 'Pilih').first);
    await tester.pumpAndSettle();

    expect(find.byType(CheckOutPage), findsOneWidget);
    expect(find.text('Verifikasi Manual Petugas'), findsOneWidget);
  });

  testWidgets('tanpa kandidat, petugas bisa mencari manual plat lain', (
    tester,
  ) async {
    _bigScreen(tester);

    final client = MockClient((request) async {
      final path = request.url.path;
      if (path == '/api/sessions/lookup') {
        final plate = (request.url.queryParameters['plate'] ?? '')
            .replaceAll(' ', '');
        if (plate == 'N9999ZZ') {
          return jsonResponse({
            'match_method': 'plate_exact',
            'session': _sessionJson(id: 95, plateIn: 'N 9999 ZZ'),
            'candidates': [],
            'message': null,
          });
        }
        return jsonResponse({
          'match_method': null,
          'session': null,
          'candidates': [],
          'message': 'Tidak ada sesi aktif untuk plat $plate.',
        });
      }
      return notFound();
    });

    await tester.pumpWidget(_wrap(client, const CheckOutScanPage()));
    await tester.pump(const Duration(milliseconds: 300));

    await tester.enterText(find.byType(TextField).first, 'N 0000 XX');
    await tester.tap(find.widgetWithText(ElevatedButton, 'Cari'));
    await tester.pumpAndSettle();

    expect(find.textContaining('Tidak ada sesi aktif untuk plat'),
        findsOneWidget);

    // Fallback: ketik plat kendaraan lain dari semua sesi aktif.
    await tester.enterText(find.byType(TextField).first, 'N 9999 ZZ');
    await tester.tap(find.widgetWithText(ElevatedButton, 'Cari'));
    await tester.pumpAndSettle();

    expect(find.byType(CheckOutPage), findsOneWidget);
    expect(find.text('SESUAI'), findsOneWidget);
  });

  testWidgets('foto hasil scan dipakai sebagai foto keluar', (tester) async {
    _bigScreen(tester);

    final dir = Directory.systemTemp.createTempSync('smartpark_scan');
    addTearDown(() => dir.deleteSync(recursive: true));
    final photo = File('${dir.path}/plate.png');
    photo.writeAsBytesSync(base64Decode(
      'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAYAAAAfFcSJAAAADUlEQVR42mP8'
      'z8BQDwAEhQGAhKmMIQAAAABJRU5ErkJggg==',
    ));

    final client = MockClient((request) async => notFound());

    await tester.pumpWidget(_wrap(
      client,
      CheckOutPage(
        initialSession: SessionDetail.fromJson(_sessionJson()),
        scannedPlate: 'N 1234 ABC',
        scanPhotoPath: photo.path,
      ),
    ));
    await tester.pump(const Duration(milliseconds: 400));

    expect(find.text('SESUAI'), findsOneWidget);
    expect(find.text('Pratinjau'), findsOneWidget);
    expect(find.text('Foto Ulang'), findsOneWidget);
    expect(find.byType(Image), findsWidgets);
  });
}
