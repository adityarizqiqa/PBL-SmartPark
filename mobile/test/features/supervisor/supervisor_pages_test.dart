import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

import 'package:mobile/core/di/providers.dart';
import 'package:mobile/core/network/api_client.dart';
import 'package:mobile/features/supervisor/areas/presentation/pages/areas_page.dart';
import 'package:mobile/features/supervisor/home/presentation/pages/supervisor_home_page.dart';
import 'package:mobile/features/supervisor/officers/presentation/pages/officers_page.dart';
import 'package:mobile/features/supervisor/shifts/presentation/pages/shift_history_page.dart';

import '../../helpers/fixtures.dart';

void main() {
  ProviderContainer container(http.Client client) {
    final c = ProviderContainer(
      overrides: [
        apiClientProvider.overrideWithValue(
          ApiClient(client: client, baseUrl: 'http://test.local'),
        ),
      ],
    );
    addTearDown(c.dispose);
    return c;
  }

  Future<void> pumpPage(
    WidgetTester tester,
    ProviderContainer c,
    Widget page,
  ) async {
    tester.view.physicalSize = const Size(1080, 2400);
    tester.view.devicePixelRatio = 2.5;
    addTearDown(tester.view.resetPhysicalSize);

    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: c,
        child: MaterialApp(home: page),
      ),
    );
    await tester.pumpAndSettle();
  }

  Map<String, dynamic> shiftJson({
    int id = 1,
    int areaId = 1,
    bool isOpen = true,
    String areaName = 'Pos Parkir Utama',
  }) {
    return {
      'id': id,
      'parking_area_id': areaId,
      'area_name': areaName,
      'started_at': '2026-10-12T07:00:00',
      'ended_at': isOpen ? null : '2026-10-12T15:00:00',
      'end_note': isOpen ? null : 'Selesai',
      'is_open': isOpen,
      'assignments': <Map<String, dynamic>>[],
    };
  }

  group('SupervisorHomePage', () {
    testWidgets('menampilkan jumlah lahan dan shift dari backend',
        (tester) async {
      final c = container(
        MockClient((request) async => switch (request.url.path) {
              '/api/areas' => jsonResponse([
                  areaJson(),
                  areaJson(id: 2, code: 'POS-BARAT', name: 'Pos Barat'),
                  areaJson(id: 3, code: 'POS-TIMUR', isActive: false),
                ]),
              '/api/shifts' => jsonResponse([shiftJson()]),
              _ => notFound(),
            }),
      );

      await pumpPage(
        tester,
        c,
        SupervisorHomePage(
          onOpenAreas: () {},
          onOpenOfficers: () {},
          onLogout: () {},
        ),
      );

      expect(find.text('KONSOL PENGAWAS'), findsWidgets);
      expect(find.text('Lahan & Shift'), findsOneWidget);
      expect(find.text('Kelola Petugas'), findsOneWidget);
      expect(find.text('3'), findsWidgets);
    });

    testWidgets('kartu konsol meneruskan ke callback navigasi', (tester) async {
      var areas = 0;
      var officers = 0;
      final c = container(
        MockClient((request) async => switch (request.url.path) {
              '/api/areas' => jsonResponse([areaJson()]),
              '/api/shifts' => jsonResponse(<Map<String, dynamic>>[]),
              _ => notFound(),
            }),
      );

      await pumpPage(
        tester,
        c,
        SupervisorHomePage(
          onOpenAreas: () => areas++,
          onOpenOfficers: () => officers++,
          onLogout: () {},
        ),
      );

      await tester.tap(find.text('Lahan & Shift'));
      await tester.tap(find.text('Kelola Petugas'));
      await tester.pumpAndSettle();

      expect(areas, 1);
      expect(officers, 1);
    });
  });

  group('AreasPage', () {
    testWidgets('menambah lahan mengirim POST /api/areas', (tester) async {
      Map<String, dynamic>? body;
      final c = container(
        MockClient((request) async {
          if (request.url.path == '/api/areas' && request.method == 'GET') {
            return jsonResponse([areaJson()]);
          }
          if (request.url.path == '/api/areas' && request.method == 'POST') {
            body = decodeBody(request);
            return jsonResponse(
              areaJson(id: 9, code: 'POS-NEW', name: 'Pos Baru'),
              status: 201,
            );
          }
          if (request.url.path == '/api/shifts') {
            return jsonResponse(<Map<String, dynamic>>[]);
          }
          return notFound();
        }),
      );

      await pumpPage(tester, c, const AreasPage());

      await tester.enterText(find.byType(TextField).at(0), 'POS-NEW');
      await tester.enterText(find.byType(TextField).at(1), 'Pos Baru');
      await tester.tap(find.widgetWithText(FilledButton, 'Tambah Lahan'));
      await tester.pumpAndSettle();

      expect(body, {'code': 'POS-NEW', 'name': 'Pos Baru'});
      expect(find.textContaining('berhasil ditambahkan'), findsOneWidget);
    });

    testWidgets('lahan dengan shift terbuka tidak bisa dinonaktifkan',
        (tester) async {
      var patchCalls = 0;
      final c = container(
        MockClient((request) async {
          if (request.url.path == '/api/areas') {
            return jsonResponse([areaJson()]);
          }
          if (request.url.path == '/api/shifts') {
            return jsonResponse([shiftJson()]);
          }
          if (request.method == 'PATCH') {
            patchCalls++;
            return jsonResponse(areaJson());
          }
          return notFound();
        }),
      );

      await pumpPage(tester, c, const AreasPage());

      await tester.ensureVisible(
        find.widgetWithText(OutlinedButton, 'Nonaktifkan').first,
      );
      await tester.tap(find.widgetWithText(OutlinedButton, 'Nonaktifkan').first);
      await tester.pumpAndSettle();

      expect(patchCalls, 0);
      expect(find.textContaining('Tutup shift terbuka'), findsOneWidget);
    });
  });

  group('AreasPage — shift', () {
    testWidgets('membuka shift mengirim parking_area_id', (tester) async {
      Map<String, dynamic>? body;
      final c = container(
        MockClient((request) async {
          if (request.url.path == '/api/areas') {
            return jsonResponse([areaJson()]);
          }
          if (request.url.path == '/api/shifts' && request.method == 'GET') {
            return jsonResponse(<Map<String, dynamic>>[]);
          }
          if (request.url.path == '/api/shifts/open') {
            body = decodeBody(request);
            return jsonResponse(shiftJson());
          }
          return notFound();
        }),
      );

      await pumpPage(tester, c, const AreasPage());

      await tester.ensureVisible(
        find.widgetWithText(FilledButton, 'Buka Shift'),
      );
      await tester.tap(find.widgetWithText(FilledButton, 'Buka Shift'));
      await tester.pumpAndSettle();

      expect(body, {'parking_area_id': 1});
      expect(find.textContaining('mulai dijaga'), findsOneWidget);
    });

    testWidgets('lahan dengan shift terbuka menampilkan info & tombol tutup',
        (tester) async {
      final c = container(
        MockClient((request) async {
          if (request.url.path == '/api/areas') {
            return jsonResponse([areaJson()]);
          }
          if (request.url.path == '/api/shifts') {
            return jsonResponse([
              {
                ...shiftJson(),
                'assignments': [
                  {
                    'id': 1,
                    'shift_id': 1,
                    'officer_id': 1,
                    'officer_name': 'Budi Santoso',
                    'joined_at': '2026-10-12T07:05:00',
                    'left_at': null,
                    'left_note': null,
                  },
                ],
              },
            ]);
          }
          return notFound();
        }),
      );

      await pumpPage(tester, c, const AreasPage());

      expect(find.text('Shift aktif sejak 07:00 WIB'), findsOneWidget);
      expect(find.text('Petugas: Budi Santoso'), findsOneWidget);
      expect(
        find.widgetWithText(OutlinedButton, 'Tutup Shift'),
        findsOneWidget,
      );
      expect(find.widgetWithText(FilledButton, 'Buka Shift'), findsNothing);
    });

    testWidgets('menutup shift mengirim catatan ke backend', (tester) async {
      Map<String, dynamic>? body;
      final c = container(
        MockClient((request) async {
          if (request.url.path == '/api/areas') {
            return jsonResponse([areaJson()]);
          }
          if (request.url.path == '/api/shifts' && request.method == 'GET') {
            return jsonResponse([shiftJson()]);
          }
          if (request.url.path == '/api/shifts/1/close') {
            body = decodeBody(request);
            return jsonResponse(shiftJson(isOpen: false));
          }
          return notFound();
        }),
      );

      await pumpPage(tester, c, const AreasPage());

      await tester.ensureVisible(
        find.widgetWithText(OutlinedButton, 'Tutup Shift'),
      );
      await tester.tap(find.widgetWithText(OutlinedButton, 'Tutup Shift'));
      await tester.pumpAndSettle();

      await tester.enterText(
        find.byType(TextField).last,
        'pos tutup lebih awal',
      );
      await tester.tap(find.widgetWithText(FilledButton, 'Tutup Shift'));
      await tester.pumpAndSettle();

      expect(body, {'note': 'pos tutup lebih awal'});
      expect(find.textContaining('selesai dijaga'), findsOneWidget);
    });
  });

  group('ShiftHistoryPage', () {
    testWidgets('menampilkan shift yang sudah ditutup', (tester) async {
      final c = container(
        MockClient((request) async {
          if (request.url.path == '/api/shifts') {
            return jsonResponse([shiftJson(isOpen: false)]);
          }
          return notFound();
        }),
      );

      await pumpPage(tester, c, const ShiftHistoryPage());

      expect(find.text('Riwayat Shift Jaga'), findsOneWidget);
      expect(find.text('Pos Parkir Utama'), findsOneWidget);
      expect(find.text('DITUTUP'), findsOneWidget);
      expect(find.text('Selesai'), findsOneWidget);
      expect(find.text('1 shift sudah ditutup'), findsOneWidget);
    });

    testWidgets('filter pos menyaring riwayat', (tester) async {
      final c = container(
        MockClient((request) async {
          if (request.url.path == '/api/shifts') {
            return jsonResponse([
              {
                ...shiftJson(isOpen: false),
                'area_name': 'Pos Parkir Utama',
              },
              {
                ...shiftJson(id: 2, areaId: 2, isOpen: false),
                'area_name': 'Pos Barat',
              },
            ]);
          }
          return notFound();
        }),
      );

      await pumpPage(tester, c, const ShiftHistoryPage());

      expect(find.text('2 shift sudah ditutup'), findsOneWidget);
      expect(find.text('Pos Parkir Utama'), findsOneWidget);
      expect(find.text('Pos Barat'), findsOneWidget);

      await tester.tap(find.text('Semua Pos'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Pos Barat').last);
      await tester.pumpAndSettle();

      expect(find.text('Pos Parkir Utama'), findsNothing);
      // Terpilih di dropdown sekaligus tampil di kartu riwayat.
      expect(find.text('Pos Barat'), findsNWidgets(2));
      expect(find.text('1 dari 2 shift'), findsOneWidget);
    });

    testWidgets('filter tanggal menyaring riwayat', (tester) async {
      final now = DateTime.now();
      final today = DateTime(now.year, now.month, now.day, 8);
      final yesterday = today.subtract(const Duration(days: 1));

      Map<String, dynamic> closedShift({
        required int id,
        required int areaId,
        required String areaName,
        required DateTime startedAt,
      }) {
        return {
          'id': id,
          'parking_area_id': areaId,
          'area_name': areaName,
          'started_at': startedAt.toIso8601String(),
          'ended_at':
              startedAt.add(const Duration(hours: 6)).toIso8601String(),
          'end_note': 'Selesai',
          'is_open': false,
          'assignments': <Map<String, dynamic>>[],
        };
      }

      final c = container(
        MockClient((request) async {
          if (request.url.path == '/api/shifts') {
            return jsonResponse([
              closedShift(
                id: 1,
                areaId: 1,
                areaName: 'Pos Hari Ini',
                startedAt: today,
              ),
              closedShift(
                id: 2,
                areaId: 2,
                areaName: 'Pos Kemarin',
                startedAt: yesterday,
              ),
            ]);
          }
          return notFound();
        }),
      );

      await pumpPage(tester, c, const ShiftHistoryPage());

      expect(find.text('Pos Hari Ini'), findsOneWidget);
      expect(find.text('Pos Kemarin'), findsOneWidget);

      await tester.tap(find.text('Semua Tanggal'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('OK'));
      await tester.pumpAndSettle();

      expect(find.text('Pos Hari Ini'), findsOneWidget);
      expect(find.text('Pos Kemarin'), findsNothing);
      expect(find.text('1 dari 2 shift'), findsOneWidget);
    });
  });

  group('OfficersPage', () {
    testWidgets('petugas yang sedang masuk tidak bisa dinonaktifkan',
        (tester) async {
      var patchCalls = 0;
      final c = container(
        MockClient((request) async {
          if (request.url.path == '/api/officers' && request.method == 'GET') {
            return jsonResponse([officerJson()]);
          }
          if (request.url.path == '/api/shifts') {
            return jsonResponse([
              {
                ...shiftJson(),
                'assignments': [
                  {
                    'id': 1,
                    'shift_id': 1,
                    'officer_id': 1,
                    'officer_name': 'Budi Santoso',
                    'joined_at': '2026-10-12T07:05:00',
                    'left_at': null,
                    'left_note': null,
                  },
                ],
              },
            ]);
          }
          if (request.method == 'PATCH') {
            patchCalls++;
            return jsonResponse(officerJson(isActive: false));
          }
          return notFound();
        }),
      );

      await pumpPage(tester, c, const OfficersPage());

      expect(
        find.text('Aktif • sedang masuk (tidak bisa dinonaktifkan)'),
        findsOneWidget,
      );
      final button = tester.widget<OutlinedButton>(
        find.widgetWithText(OutlinedButton, 'Nonaktifkan'),
      );
      expect(button.onPressed, isNull);

      await tester.ensureVisible(
        find.widgetWithText(OutlinedButton, 'Nonaktifkan'),
      );
      await tester.tap(find.widgetWithText(OutlinedButton, 'Nonaktifkan'));
      await tester.pumpAndSettle();

      expect(patchCalls, 0);
    });

    testWidgets('petugas yang tidak sedang masuk bisa dinonaktifkan',
        (tester) async {
      var patchCalls = 0;
      final c = container(
        MockClient((request) async {
          if (request.url.path == '/api/officers' && request.method == 'GET') {
            return jsonResponse([officerJson()]);
          }
          if (request.url.path == '/api/shifts') {
            return jsonResponse(<Map<String, dynamic>>[]);
          }
          if (request.method == 'PATCH') {
            patchCalls++;
            return jsonResponse(officerJson(isActive: false));
          }
          return notFound();
        }),
      );

      await pumpPage(tester, c, const OfficersPage());

      await tester.ensureVisible(
        find.widgetWithText(OutlinedButton, 'Nonaktifkan'),
      );
      await tester.tap(find.widgetWithText(OutlinedButton, 'Nonaktifkan'));
      await tester.pumpAndSettle();

      expect(patchCalls, 1);
      expect(
        find.textContaining('tidak boleh masuk sampai diaktifkan'),
        findsOneWidget,
      );
    });

    testWidgets('menambah petugas mengirim data akun', (tester) async {
      Map<String, dynamic>? body;
      final c = container(
        MockClient((request) async {
          if (request.url.path == '/api/officers' && request.method == 'GET') {
            return jsonResponse([officerJson()]);
          }
          if (request.url.path == '/api/officers' && request.method == 'POST') {
            body = decodeBody(request);
            return jsonResponse(officerJson(id: 7, name: 'Sari'), status: 201);
          }
          return notFound();
        }),
      );

      await pumpPage(tester, c, const OfficersPage());

      await tester.enterText(find.byType(TextField).at(1), 'Sari');
      await tester.enterText(find.byType(TextField).at(3), 'rahasia123');
      await tester.ensureVisible(
        find.widgetWithText(FilledButton, 'Tambah Petugas'),
      );
      await tester.tap(find.widgetWithText(FilledButton, 'Tambah Petugas'));
      await tester.pumpAndSettle();

      expect(body?['name'], 'Sari');
      expect(body?['role'], 'officer');
      expect(body?['password'], 'rahasia123');
    });

    testWidgets('galat backend tampil sebagai snack bar', (tester) async {
      final c = container(
        MockClient((request) async {
          if (request.url.path == '/api/officers' && request.method == 'GET') {
            return jsonResponse([officerJson()]);
          }
          if (request.url.path == '/api/officers' && request.method == 'POST') {
            return jsonResponse(
              {
                'code': 'conflict',
                'message': 'Nomor pegawai sudah dipakai.',
                'details': <String, dynamic>{},
              },
              status: 409,
            );
          }
          return notFound();
        }),
      );

      await pumpPage(tester, c, const OfficersPage());

      await tester.enterText(find.byType(TextField).at(1), 'Sari');
      await tester.enterText(find.byType(TextField).at(3), 'rahasia123');
      await tester.ensureVisible(
        find.widgetWithText(FilledButton, 'Tambah Petugas'),
      );
      await tester.tap(find.widgetWithText(FilledButton, 'Tambah Petugas'));
      await tester.pumpAndSettle();

      expect(find.text('Nomor pegawai sudah dipakai.'), findsOneWidget);
    });
  });
}
