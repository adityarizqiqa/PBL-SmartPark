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

  Future<void> openDetail(WidgetTester tester) async {
    await tester.tap(find.text('Pos Parkir Utama').first);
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
              '/api/sessions/occupancy' => jsonResponse([
                occupancyJson(areaId: 1, activeCount: 2),
              ]),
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

      expect(find.text('Pengawas'), findsWidgets);
      expect(find.text('Lahan & Shift'), findsOneWidget);
      expect(find.text('Kelola Petugas'), findsOneWidget);
      expect(find.text('3'), findsWidgets);
    });

    testWidgets('menampilkan kapasitas per lahan dan lahan tanpa kapasitas',
        (tester) async {
      final c = container(
        MockClient((request) async => switch (request.url.path) {
              '/api/areas' => jsonResponse([
                  areaJson(capacity: 10),
                  areaJson(
                    id: 2,
                    code: 'POS-BARAT',
                    name: 'Pos Barat',
                    capacity: 0,
                  ),
                ]),
              '/api/shifts' => jsonResponse(<Map<String, dynamic>>[]),
              '/api/sessions/occupancy' => jsonResponse([
                occupancyJson(areaId: 1, activeCount: 3),
                occupancyJson(areaId: 2, activeCount: 5),
              ]),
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

      expect(find.text('Kapasitas lahan'), findsOneWidget);
      expect(find.text('30%'), findsOneWidget);
      expect(find.text('3 dari 10 slot terisi'), findsOneWidget);
      expect(find.text('5 kendaraan, kapasitas belum diatur'), findsOneWidget);
      expect(find.byType(LinearProgressIndicator), findsWidgets);
    });

    testWidgets('kapasitas gagal tidak mengosongkan konsol', (tester) async {
      final c = container(
        MockClient((request) async => switch (request.url.path) {
              '/api/areas' => jsonResponse([areaJson(capacity: 10)]),
              '/api/shifts' => jsonResponse(<Map<String, dynamic>>[]),
              '/api/sessions/occupancy' => notFound(),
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

      expect(find.textContaining('Kapasitas lahan tidak tersedia'), findsOneWidget);
      expect(find.text('Lahan & Shift'), findsOneWidget);
      expect(find.text('1'), findsWidgets);
    });

    testWidgets('kartu konsol meneruskan ke callback navigasi', (tester) async {
      var areas = 0;
      var officers = 0;
      final c = container(
        MockClient((request) async => switch (request.url.path) {
              '/api/areas' => jsonResponse([areaJson()]),
              '/api/shifts' => jsonResponse(<Map<String, dynamic>>[]),
              '/api/sessions/occupancy' =>
                jsonResponse(<Map<String, dynamic>>[]),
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

      await tester.tap(find.byType(FloatingActionButton));
      await tester.pumpAndSettle();
      await tester.enterText(
        find.byKey(const Key('area-form-code')),
        'POS-NEW',
      );
      await tester.enterText(
        find.byKey(const Key('area-form-name')),
        'Pos Baru',
      );
      await tester.enterText(
        find.byKey(const Key('area-form-capacity')),
        '75',
      );
      await tester.tap(find.widgetWithText(FilledButton, 'Simpan'));
      await tester.pumpAndSettle();

      expect(body, {'code': 'POS-NEW', 'name': 'Pos Baru', 'capacity': 75});
      expect(find.textContaining('berhasil ditambahkan'), findsOneWidget);
    });

    testWidgets('kartu lahan hanya memuat nama, kode, dan status',
        (tester) async {
      final c = container(
        MockClient((request) async => switch (request.url.path) {
              '/api/areas' => jsonResponse([
                  areaJson(),
                  areaJson(
                    id: 2,
                    code: 'POS-BARAT',
                    name: 'Pos Barat',
                    isActive: false,
                  ),
                ]),
              '/api/shifts' => jsonResponse(<Map<String, dynamic>>[]),
              _ => notFound(),
            }),
      );

      await pumpPage(tester, c, const AreasPage());

      expect(find.text('Pos Parkir Utama'), findsOneWidget);
      expect(find.text('POS-UTAMA'), findsOneWidget);
      // Badge status hanya ada di kartu; panel ringkasan memakai teks biasa.
      expect(find.text('AKTIF'), findsOneWidget);
      expect(find.text('NONAKTIF'), findsOneWidget);
      expect(find.text('Aktif'), findsOneWidget);
      // Aksi pengelolaan tidak lagi ada di daftar.
      expect(find.text('Ubah Nama & Kapasitas'), findsNothing);
      expect(find.text('Buka Shift'), findsNothing);
      expect(find.text('Hapus'), findsNothing);

      await tester.tap(find.text('Pos Parkir Utama'));
      await tester.pumpAndSettle();
      expect(find.text('Detail Lahan'), findsOneWidget);
      expect(find.text('Ubah Nama & Kapasitas'), findsOneWidget);
    });

    testWidgets('membatalkan ubah lahan tidak melempar galat',
        (tester) async {
      var patchCalls = 0;
      final c = container(
        MockClient((request) async {
          if (request.url.path == '/api/areas' && request.method == 'GET') {
            return jsonResponse([areaJson()]);
          }
          if (request.url.path == '/api/shifts') {
            return jsonResponse(<Map<String, dynamic>>[]);
          }
          if (request.method == 'PATCH') {
            patchCalls++;
            return jsonResponse(areaJson());
          }
          return notFound();
        }),
      );

      await pumpPage(tester, c, const AreasPage());
      await openDetail(tester);

      final editButton = find.text('Ubah Nama & Kapasitas');
      await tester.ensureVisible(editButton);
      await tester.tap(editButton);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Batal'));
      await tester.pumpAndSettle();

      // Dialog menutup sambil controller-nya masih dipakai animasi transisi:
      // regresi ini pernah memunculkan layar merah '_dependents.isEmpty'.
      expect(tester.takeException(), isNull);
      expect(patchCalls, 0);
      expect(find.text('Ubah Lahan'), findsNothing);
    });

    testWidgets('ubah nama lahan mengirim PATCH dengan nama baru',
        (tester) async {
      Map<String, dynamic>? body;
      var renamed = false;
      final c = container(
        MockClient((request) async {
          if (request.url.path == '/api/areas' && request.method == 'GET') {
            return jsonResponse([
              areaJson(name: renamed ? 'Pos Baru' : 'Pos Parkir Utama'),
            ]);
          }
          if (request.url.path == '/api/areas/1' && request.method == 'PATCH') {
            body = decodeBody(request);
            renamed = true;
            return jsonResponse(areaJson(name: 'Pos Baru'));
          }
          if (request.url.path == '/api/shifts') {
            return jsonResponse(<Map<String, dynamic>>[]);
          }
          return notFound();
        }),
      );

      await pumpPage(tester, c, const AreasPage());
      await openDetail(tester);

      final editButton = find.text('Ubah Nama & Kapasitas');
      await tester.ensureVisible(editButton);
      await tester.tap(editButton);
      await tester.pumpAndSettle();
      await tester.enterText(
        find.byKey(const Key('area-form-name')),
        'Pos Baru',
      );
      await tester.tap(find.widgetWithText(FilledButton, 'Simpan'));
      await tester.pumpAndSettle();

      expect(body, {'name': 'Pos Baru'});
      expect(find.textContaining('Lahan "Pos Baru" diperbarui'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('mengubah kapasitas lahan mengirim PATCH capacity',
        (tester) async {
      Map<String, dynamic>? body;
      var updated = false;
      final c = container(
        MockClient((request) async {
          if (request.url.path == '/api/areas' && request.method == 'GET') {
            return jsonResponse([areaJson(capacity: updated ? 120 : 0)]);
          }
          if (request.url.path == '/api/areas/1' && request.method == 'PATCH') {
            body = decodeBody(request);
            updated = true;
            return jsonResponse(areaJson(capacity: 120));
          }
          if (request.url.path == '/api/shifts') {
            return jsonResponse(<Map<String, dynamic>>[]);
          }
          return notFound();
        }),
      );

      await pumpPage(tester, c, const AreasPage());
      await openDetail(tester);

      final editButton = find.text('Ubah Nama & Kapasitas');
      await tester.ensureVisible(editButton);
      await tester.tap(editButton);
      await tester.pumpAndSettle();
      await tester.enterText(
        find.byKey(const Key('area-form-capacity')),
        '120',
      );
      await tester.tap(find.widgetWithText(FilledButton, 'Simpan'));
      await tester.pumpAndSettle();

      expect(body, {'capacity': 120});
      expect(find.text('Kapasitas 120 slot'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('menghapus lahan mengirim DELETE lalu menghilangkannya',
        (tester) async {
      var deleted = false;
      var deleteCalls = 0;
      final c = container(
        MockClient((request) async {
          if (request.url.path == '/api/areas' && request.method == 'GET') {
            return jsonResponse([
              if (!deleted) areaJson(),
              areaJson(id: 2, code: 'POS-BARAT', name: 'Pos Barat'),
            ]);
          }
          if (request.url.path == '/api/areas/1' &&
              request.method == 'DELETE') {
            deleteCalls++;
            deleted = true;
            return http.Response('', 204);
          }
          if (request.url.path == '/api/shifts') {
            return jsonResponse(<Map<String, dynamic>>[]);
          }
          return notFound();
        }),
      );

      await pumpPage(tester, c, const AreasPage());
      await openDetail(tester);

      final deleteButton = find.widgetWithText(OutlinedButton, 'Hapus');
      await tester.ensureVisible(deleteButton);
      await tester.tap(deleteButton);
      await tester.pumpAndSettle();
      expect(find.text('Hapus lahan "Pos Parkir Utama"?'), findsOneWidget);
      await tester.tap(find.widgetWithText(FilledButton, 'Hapus'));
      await tester.pumpAndSettle();

      expect(deleteCalls, 1);
      expect(find.text('Pos Parkir Utama'), findsNothing);
      expect(find.text('Pos Barat'), findsOneWidget);
      expect(find.text('Lahan "Pos Parkir Utama" dihapus.'), findsOneWidget);
    });

    testWidgets('lahan dengan shift terbuka tidak bisa dihapus',
        (tester) async {
      var deleteCalls = 0;
      final c = container(
        MockClient((request) async {
          if (request.url.path == '/api/areas') {
            return jsonResponse([areaJson()]);
          }
          if (request.url.path == '/api/shifts') {
            return jsonResponse([shiftJson()]);
          }
          if (request.method == 'DELETE') {
            deleteCalls++;
            return http.Response('', 204);
          }
          return notFound();
        }),
      );

      await pumpPage(tester, c, const AreasPage());
      await openDetail(tester);

      final deleteButton = find.widgetWithText(OutlinedButton, 'Hapus');
      await tester.ensureVisible(deleteButton);
      await tester.tap(deleteButton);
      await tester.pumpAndSettle();
      await tester.tap(find.widgetWithText(FilledButton, 'Hapus'));
      await tester.pumpAndSettle();

      expect(deleteCalls, 0);
      expect(find.text('Lahan tidak bisa dihapus'), findsOneWidget);
      expect(find.textContaining('Tutup shift terbuka'), findsOneWidget);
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
      await openDetail(tester);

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
      await openDetail(tester);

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
      await openDetail(tester);

      expect(find.text('Shift aktif sejak 14:00 WIB'), findsOneWidget);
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
      await openDetail(tester);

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
        find.text('Sedang aktif'),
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

      await tester.tap(find.byType(FloatingActionButton));
      await tester.pumpAndSettle();
      await tester.enterText(
        find.byKey(const Key('officer-form-name')),
        'Sari',
      );
      await tester.enterText(
        find.byKey(const Key('officer-form-password')),
        'rahasia123',
      );
      await tester.tap(find.widgetWithText(FilledButton, 'Tambah Petugas'));
      await tester.pumpAndSettle();

      expect(body?['name'], 'Sari');
      expect(body?['role'], 'officer');
      expect(body?['password'], 'rahasia123');
    });

    testWidgets('atur password petugas lewat modal', (tester) async {
      Map<String, dynamic>? body;
      final c = container(
        MockClient((request) async {
          if (request.url.path == '/api/officers' && request.method == 'GET') {
            return jsonResponse([officerJson()]);
          }
          if (request.url.path == '/api/officers/1' &&
              request.method == 'PATCH') {
            body = decodeBody(request);
            return jsonResponse(officerJson());
          }
          return notFound();
        }),
      );

      await pumpPage(tester, c, const OfficersPage());

      final button = find.widgetWithText(OutlinedButton, 'Atur Password').first;
      await tester.ensureVisible(button);
      await tester.tap(button);
      await tester.pumpAndSettle();
      expect(find.text('Atur Password'), findsWidgets);

      await tester.enterText(
        find.byKey(const Key('officer-password')),
        'baru12345',
      );
      await tester.tap(find.widgetWithText(FilledButton, 'Simpan'));
      await tester.pumpAndSettle();

      expect(body, {'password': 'baru12345'});
      expect(find.textContaining('tersimpan'), findsOneWidget);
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

      await tester.tap(find.byType(FloatingActionButton));
      await tester.pumpAndSettle();
      await tester.enterText(
        find.byKey(const Key('officer-form-name')),
        'Sari',
      );
      await tester.enterText(
        find.byKey(const Key('officer-form-password')),
        'rahasia123',
      );
      await tester.tap(find.widgetWithText(FilledButton, 'Tambah Petugas'));
      await tester.pumpAndSettle();

      expect(find.text('Nomor pegawai sudah dipakai.'), findsOneWidget);
    });
  });
}
