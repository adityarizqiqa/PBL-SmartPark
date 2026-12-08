import 'dart:async';
import 'dart:io';

import 'package:camera/camera.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/di/providers.dart';
import '../../../../core/entities/lookup_result.dart';
import '../../../../core/entities/parking_session.dart';
import '../../../../core/failures/failure.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../core/utils/validators.dart';
import '../../../../core/widgets/app_snack_bar.dart';
import '../../../../core/widgets/error_banner.dart';
import '../../../../core/widgets/page_app_bar.dart';
import 'check_out_page.dart';

/// Pintu masuk check-out: kamera langsung terbuka untuk memindai plat.
///
/// Hasil scan dipakai mencari sesi aktif; plat yang mirip ditampilkan sebagai
/// kandidat. Bila hasil scan tidak cocok, petugas tetap bisa mencari manual
/// lewat plat kendaraan mana pun. Sesi terpilih lalu dibuka di [CheckOutPage]
/// bersama foto hasil scan sebagai foto keluar.
class CheckOutScanPage extends ConsumerStatefulWidget {
  const CheckOutScanPage({
    super.key,
    this.officerName = '',
    this.officerRole = 'Petugas Gerbang',
    this.isSupervisor = false,
    this.parkingLot = '',
  });

  final String officerName;
  final String officerRole;
  final bool isSupervisor;
  final String parkingLot;

  @override
  ConsumerState<CheckOutScanPage> createState() => _CheckOutScanPageState();
}

class _CheckOutScanPageState extends ConsumerState<CheckOutScanPage>
    with WidgetsBindingObserver {
  final TextEditingController _manualController = TextEditingController();

  CameraController? _camera;
  bool _camReady = false;
  bool _capturing = false;
  bool _previewing = false;
  bool _torchOn = false;
  String? _camError;

  String? _photoPath;
  String? _scannedPlate;
  bool _isSearching = false;
  String? _searchError;
  String? _message;
  List<LookupCandidate> _candidates = const [];

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      unawaited(_ensureCamera());
    });
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    unawaited(_disposeCamera());
    _manualController.dispose();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.inactive ||
        state == AppLifecycleState.paused) {
      unawaited(_camera?.pausePreview().catchError((_) {}) ?? Future.value());
    } else if (state == AppLifecycleState.resumed) {
      if (_camera != null && _camReady && !_previewing) {
        unawaited(_camera?.resumePreview().catchError((_) {}) ?? Future.value());
      }
    }
  }

  Future<void> _ensureCamera() async {
    try {
      if (_camera != null && _camReady) {
        await _camera!.resumePreview();
        return;
      }
      final cameras = await availableCameras();
      if (!mounted) return;
      if (cameras.isEmpty) {
        setState(() => _camError = 'Tidak ada kamera di perangkat ini.');
        return;
      }
      final back = cameras.firstWhere(
        (c) => c.lensDirection == CameraLensDirection.back,
        orElse: () => cameras.first,
      );
      final controller = CameraController(
        back,
        ResolutionPreset.medium,
        enableAudio: false,
      );
      await controller.initialize();
      if (!mounted) {
        await controller.dispose();
        return;
      }
      setState(() {
        _camera = controller;
        _camReady = true;
        _camError = null;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _camReady = false;
        _camError = 'Kamera tidak tersedia. Ketik plat secara manual.';
      });
    }
  }

  Future<void> _disposeCamera() async {
    final cam = _camera;
    _camera = null;
    _camReady = false;
    _torchOn = false;
    if (cam != null) {
      try {
        await cam.dispose();
      } catch (_) {}
    }
  }

  /// Ambil satu frame, baca plat dengan ALPR yang sama seperti check-in,
  /// lalu cari sesi yang cocok.
  Future<void> _scanPlate() async {
    final camera = _camera;
    if (camera == null ||
        !_camReady ||
        _capturing ||
        camera.value.isTakingPicture) {
      AppSnackBar.info(
        context,
        'Kamera belum siap. Tunggu sebentar atau ketik plat manual.',
      );
      return;
    }
    setState(() => _capturing = true);
    try {
      final file = await camera.takePicture();
      // Samakan urutan dengan check-in: preview dihentikan dulu, baru foto
      // dibaca. Memanggil pausePreview tanpa await membuat OCR berjalan saat
      // sesi kamera masih berpindah mode sehingga hasil deteksi bisa kosong.
      await camera.pausePreview();
      if (!mounted) return;
      setState(() {
        _photoPath = file.path;
        _previewing = true;
        _capturing = false;
      });

      final recognizer = ref.read(plateRecognizerProvider);
      final bytes = await File(file.path).readAsBytes();
      final result = await recognizer.recognize(bytes);
      if (!mounted) return;

      if (result == null || result.text.isEmpty) {
        setState(() {
          _message =
              'Plat tidak terbaca pada foto ini. Foto ulang dengan plat '
              'memenuhi bingkai, atau ketik plat secara manual.';
        });
        return;
      }

      final plate = Validators.normalizePlate(result.text);
      setState(() {
        _scannedPlate = plate;
        _manualController.text = plate;
        _message = result.validFormat
            ? null
            : 'Hasil OCR: ${result.text}. Periksa plat sebelum mencari.';
      });
      if (result.validFormat) {
        AppSnackBar.success(context, 'Plat terdeteksi: ${result.text}');
      }
      await _lookup(plate);
    } catch (error) {
      if (!mounted) return;
      setState(() => _capturing = false);
      // Deteksi gagal karena galat (mis. model/kamera): beri tahu apa adanya
      // alih-alih menelan pesan kosong.
      AppSnackBar.error(context, 'Gagal memproses foto plat: $error');
    }
  }

  Future<void> _lookup(String plate) async {
    final clean = Validators.normalizePlate(plate);
    if (clean.isEmpty) {
      AppSnackBar.info(context, 'Masukkan plat nomor terlebih dahulu.');
      return;
    }

    setState(() {
      _isSearching = true;
      _searchError = null;
      _candidates = const [];
      _message = null;
    });

    try {
      final result = await ref
          .read(sessionRepositoryProvider)
          .lookup(plate: clean);
      if (!mounted) return;
      setState(() => _isSearching = false);

      if (result.session != null) {
        await _openCheckOut(result.session!, plate: clean);
        return;
      }
      if (result.candidates.isNotEmpty) {
        setState(() {
          _candidates = result.candidates;
          _message = null;
        });
        return;
      }
      setState(() {
        _message = (result.message?.isNotEmpty == true)
            ? result.message
            : 'Tidak ada kendaraan aktif dengan plat $clean.';
      });
    } on Failure catch (failure) {
      if (!mounted) return;
      setState(() {
        _isSearching = false;
        _searchError = failure.message;
      });
    }
  }

  Future<void> _selectCandidate(LookupCandidate candidate) async {
    setState(() => _isSearching = true);
    try {
      final detail = await ref
          .read(sessionRepositoryProvider)
          .session(candidate.sessionId);
      if (!mounted) return;
      setState(() => _isSearching = false);
      await _openCheckOut(
        detail,
        plate: _scannedPlate ?? _manualController.text,
      );
    } on Failure catch (failure) {
      if (!mounted) return;
      setState(() => _isSearching = false);
      AppSnackBar.error(context, failure.message);
    } catch (_) {
      if (!mounted) return;
      setState(() => _isSearching = false);
    }
  }

  /// Buka verifikasi dengan sesi terpilih; foto scan dipakai sebagai foto
  /// keluar sehingga tidak perlu memotret ulang kendaraan yang sama.
  Future<void> _openCheckOut(
    SessionDetail session, {
    required String plate,
  }) async {
    await _disposeCamera();
    if (!mounted) return;
    await Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => CheckOutPage(
          officerName: widget.officerName,
          officerRole: widget.officerRole,
          isSupervisor: widget.isSupervisor,
          parkingLot: widget.parkingLot,
          initialSession: session,
          scannedPlate: Validators.normalizePlate(plate),
          scanPhotoPath: _photoPath,
        ),
      ),
    );
    if (!mounted) return;
    setState(() {
      _previewing = false;
      _photoPath = null;
      _scannedPlate = null;
      _candidates = const [];
      _message = null;
      _searchError = null;
      _manualController.clear();
    });
    unawaited(_ensureCamera());
  }

  void _retake() {
    setState(() {
      _previewing = false;
      _photoPath = null;
      _scannedPlate = null;
      _candidates = const [];
      _message = null;
      _searchError = null;
    });
    unawaited(_ensureCamera());
  }

  Future<void> _toggleTorch() async {
    final camera = _camera;
    if (camera == null || !_camReady) return;
    try {
      final next = !_torchOn;
      await camera.setFlashMode(next ? FlashMode.torch : FlashMode.off);
      if (!mounted) return;
      setState(() => _torchOn = next);
    } catch (_) {
      // Tidak semua perangkat punya torch.
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.spBg,
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 460),
            child: Column(
              children: [
                PageAppBar(
                  title: 'Check-Out Kendaraan',
                  onBack: () => Navigator.of(context).pop(),
                  trailing: const ShiftActiveBadge(),
                ),
                Expanded(
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        _buildScannerCard(),
                        const SizedBox(height: 14),
                        _buildManualSearchCard(),
                        if (_isSearching) ...[
                          const SizedBox(height: 14),
                          const Center(
                            child: Padding(
                              padding: EdgeInsets.symmetric(vertical: 12),
                              child: CircularProgressIndicator(
                                color: AppColors.spPrimary,
                              ),
                            ),
                          ),
                        ],
                        if (_searchError != null) ...[
                          const SizedBox(height: 14),
                          ErrorBanner(
                            message: _searchError!,
                            onRetry: _isSearching
                                ? null
                                : () => _lookup(
                                      _scannedPlate ?? _manualController.text,
                                    ),
                          ),
                        ],
                        if (_candidates.isNotEmpty) ...[
                          const SizedBox(height: 14),
                          _buildCandidatesCard(),
                        ] else if (_message != null && !_isSearching) ...[
                          const SizedBox(height: 14),
                          _buildMessageBox(_message!),
                        ],
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildScannerCard() {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.spSurface,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.04),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: const [
              Icon(Icons.qr_code_scanner_rounded,
                  size: 18, color: AppColors.spPrimary),
              SizedBox(width: 8),
              Expanded(
                child: Text(
                  'SCAN PLAT KELUAR',
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 0.5,
                    color: AppColors.spPrimary,
                  ),
                ),
              ),
              Text(
                'ALPR',
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                  color: AppColors.spInk2,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Container(
            height: 220,
            clipBehavior: Clip.antiAlias,
            decoration: BoxDecoration(
              color: const Color(0xFF213145),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Stack(
              fit: StackFit.expand,
              children: [
                if (_previewing && _photoPath != null)
                  Image.file(
                    File(_photoPath!),
                    fit: BoxFit.cover,
                    errorBuilder: (ctx, err, stack) => Container(
                      color: const Color(0xFF213145),
                      child: const Center(
                        child: Icon(Icons.broken_image_outlined,
                            color: Colors.white24, size: 36),
                      ),
                    ),
                  )
                else if (_camera != null && _camReady)
                  CameraPreview(_camera!)
                else if (_camError != null)
                  Container(
                    color: const Color(0xFF213145),
                    alignment: Alignment.center,
                    padding: const EdgeInsets.symmetric(horizontal: 24),
                    child: Text(
                      _camError!,
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 14,
                        color: Colors.white.withValues(alpha: 0.8),
                        height: 1.4,
                      ),
                    ),
                  )
                else
                  const Center(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          Icons.photo_camera_outlined,
                          size: 32,
                          color: Colors.white38,
                        ),
                        SizedBox(height: 8),
                        Text(
                          'Menyiapkan kamera…',
                          style: TextStyle(fontSize: 14, color: Colors.white54),
                        ),
                      ],
                    ),
                  ),
                Positioned(
                  top: 10,
                  left: 10,
                  child: Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                    decoration: BoxDecoration(
                      color: const Color(0xD9213145),
                      borderRadius: BorderRadius.circular(4),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(Icons.photo_camera_outlined,
                            size: 12, color: Colors.white70),
                        const SizedBox(width: 4),
                        Text(
                          _previewing ? 'Foto Scan' : 'Kamera Live',
                          style: const TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w600,
                            color: Colors.white,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                if (!_previewing && _camReady)
                  Positioned(
                    top: 8,
                    right: 8,
                    child: InkWell(
                      onTap: () => unawaited(_toggleTorch()),
                      borderRadius: BorderRadius.circular(20),
                      child: Container(
                        width: 38,
                        height: 38,
                        decoration: BoxDecoration(
                          color: _torchOn
                              ? Colors.amber.withValues(alpha: 0.3)
                              : const Color(0xCC213145),
                          shape: BoxShape.circle,
                        ),
                        child: Icon(
                          _torchOn
                              ? Icons.flash_on_rounded
                              : Icons.flash_off_rounded,
                          size: 18,
                          color: _torchOn ? Colors.amber : Colors.white,
                        ),
                      ),
                    ),
                  ),
                if (_scannedPlate != null && !_isSearching)
                  Positioned(
                    bottom: 10,
                    left: 10,
                    right: 10,
                    child: Center(
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 12, vertical: 5),
                        decoration: BoxDecoration(
                          color: Colors.white.withValues(alpha: 0.92),
                          borderRadius: BorderRadius.circular(16),
                        ),
                        child: Text(
                          'Terbaca: $_scannedPlate',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w800,
                            fontFamily: 'monospace',
                            color: AppColors.spInk,
                          ),
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: _previewing
                    ? OutlinedButton.icon(
                        onPressed: _isSearching ? null : _retake,
                        icon: const Icon(Icons.refresh_rounded, size: 16),
                        label: const Text('Scan Ulang'),
                        style: OutlinedButton.styleFrom(
                          foregroundColor: AppColors.spPrimary600,
                          minimumSize: const Size.fromHeight(44),
                        ),
                      )
                    : FilledButton.icon(
                        onPressed:
                            _capturing ? null : () => unawaited(_scanPlate()),
                        icon: const Icon(Icons.camera_alt_rounded, size: 16),
                        label: Text(_capturing ? 'Memindai…' : 'Scan Plat'),
                        style: FilledButton.styleFrom(
                          minimumSize: const Size.fromHeight(44),
                        ),
                      ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          const Text(
            'Arahkan kamera ke plat kendaraan, lalu tekan Scan Plat. '
            'Deteksi plat memakai model yang sama dengan check-in.',
            style: TextStyle(fontSize: 13, color: AppColors.spInk3, height: 1.35),
          ),
        ],
      ),
    );
  }

  Widget _buildManualSearchCard() {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.spSurface,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.spBorder),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: const [
              Icon(Icons.search_rounded, size: 18, color: AppColors.spPrimary),
              SizedBox(width: 6),
              Expanded(
                child: Text(
                  'Cari Manual',
                  style: TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w800,
                    color: AppColors.spInk,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 4),
          const Text(
            'Plat tidak terbaca atau kandidat tidak cocok? Ketik plat '
            'kendaraan untuk mencari di semua sesi yang masih aktif.',
            style: TextStyle(fontSize: 13, color: AppColors.spInk3, height: 1.35),
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: TextField(
                  controller: _manualController,
                  textCapitalization: TextCapitalization.characters,
                  decoration: InputDecoration(
                    labelText: 'Plat Nomor',
                    labelStyle: const TextStyle(
                        fontSize: 14, color: AppColors.spInk3),
                    hintText: 'Contoh: N 1234 ABC',
                    hintStyle: const TextStyle(
                        fontSize: 14, color: AppColors.spInk4),
                    filled: true,
                    fillColor: AppColors.spTint1,
                    isDense: true,
                    contentPadding: const EdgeInsets.symmetric(
                        horizontal: 12, vertical: 10),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(8),
                      borderSide: const BorderSide(color: AppColors.spBorder),
                    ),
                  ),
                  onSubmitted: _isSearching ? null : _lookup,
                ),
              ),
              const SizedBox(width: 8),
              ElevatedButton(
                onPressed:
                    _isSearching ? null : () => _lookup(_manualController.text),
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.spPrimary,
                  foregroundColor: Colors.white,
                  padding:
                      const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(8)),
                  elevation: 0,
                ),
                child: const Text(
                  'Cari',
                  style: TextStyle(fontWeight: FontWeight.w700, fontSize: 15),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildCandidatesCard() {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppColors.spWarnBg,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.spWarn.withValues(alpha: 0.3)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Icons.info_outline,
                  size: 16, color: AppColors.spWarnInk),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  'Plat Mirip Ditemukan (${_candidates.length} kandidat)',
                  style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                    color: AppColors.spWarnInk,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          ..._candidates.map((candidate) {
            return Container(
              margin: const EdgeInsets.only(bottom: 6),
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: AppColors.spBorder),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          candidate.plateIn,
                          style: const TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.w800,
                            fontFamily: 'monospace',
                            color: AppColors.spInk,
                          ),
                        ),
                        Text(
                          'ID: #${candidate.sessionId} • Masuk: '
                          '${Formatters.time(candidate.checkedInAt)} • '
                          '${candidate.areaName}',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                              fontSize: 12, color: AppColors.spInk3),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 8),
                  ElevatedButton(
                    onPressed: _isSearching
                        ? null
                        : () => _selectCandidate(candidate),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.spPrimary600,
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(
                          horizontal: 10, vertical: 4),
                      minimumSize: const Size(60, 32),
                      shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(6)),
                    ),
                    child: const Text(
                      'Pilih',
                      style: TextStyle(
                          fontSize: 13, fontWeight: FontWeight.w700),
                    ),
                  ),
                ],
              ),
            );
          }),
          const Text(
            'Bukan kendaraan yang dimaksud? Cari manual lewat plat di atas.',
            style: TextStyle(fontSize: 12, color: AppColors.spWarnInk),
          ),
        ],
      ),
    );
  }

  Widget _buildMessageBox(String message) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppColors.spInfoBg,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: AppColors.spTint3),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Icon(Icons.search_off_rounded,
              size: 16, color: AppColors.spPrimary600),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              message,
              style: const TextStyle(fontSize: 14, color: AppColors.spInk2),
            ),
          ),
        ],
      ),
    );
  }
}
