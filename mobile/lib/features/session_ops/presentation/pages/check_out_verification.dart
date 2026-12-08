part of 'check_out_page.dart';

extension _CheckOutVerification on _CheckOutPageState {
  Widget _buildLiveStatusBanner() {
    final isMatched = _isPlateMatched;

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: isMatched ? AppColors.spTint5 : AppColors.spDangerBg,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.04),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 48,
            height: 48,
            decoration: BoxDecoration(
              color: isMatched ? AppColors.spPrimary600 : AppColors.spDanger,
              borderRadius: BorderRadius.circular(12),
              boxShadow: [
                BoxShadow(
                  color: (isMatched ? AppColors.spPrimary600 : AppColors.spDanger)
                      .withValues(alpha: 0.25),
                  blurRadius: 6,
                  offset: const Offset(0, 2),
                ),
              ],
            ),
            child: Icon(
              isMatched ? Icons.shield_rounded : Icons.gpp_bad_rounded,
              color: Colors.white,
              size: 26,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  isMatched ? 'SESUAI' : 'PERLU VERIFIKASI',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 22,
                    fontWeight: FontWeight.w900,
                    letterSpacing: -0.3,
                    color: isMatched ? AppColors.spInkStrong : AppColors.spDangerInk,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  isMatched
                      ? 'Plat kendaraan keluar sesuai dengan data rekaman saat check-in.'
                      : 'Karakter plat nomor keluar berbeda dengan rekaman check-in. Perlu verifikasi manual petugas.',
                  style: TextStyle(
                    fontSize: 15,
                    height: 1.35,
                    color: isMatched ? AppColors.spPrimary800 : AppColors.spDangerInk,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildPlateComparisonCard() {
    return Container(
      padding: const EdgeInsets.all(16),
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
          // Header
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(
                child: Row(
                  children: const [
                    Icon(Icons.camera_alt_outlined, size: 18, color: AppColors.spPrimary),
                    SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        'PERBANDINGAN PLAT',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w800,
                          letterSpacing: 0.5,
                          color: AppColors.spPrimary,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: AppColors.spTint2,
                  borderRadius: BorderRadius.circular(AppRadius.pill),
                ),
                child: const Text(
                  'Kamera HP',
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    color: AppColors.spInk2,
                  ),
                ),
              ),
            ],
          ),

          const SizedBox(height: 14),

          // Vertikal: foto masuk di atas, kamera keluar di bawah.
          Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // 1. Saat Masuk
              Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: AppColors.spTint1,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: AppColors.spTint3),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Flexible(
                            child: const Text(
                              '1. MASUK',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w800,
                                color: AppColors.spPrimary600,
                              ),
                            ),
                          ),
                          const SizedBox(width: 4),
                          Text(
                            _checkInTime,
                            style: const TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w700,
                              color: AppColors.spInk2,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 6),

                      // Ingress Photo Preview
                      Container(
                        height: 96,
                        clipBehavior: Clip.antiAlias,
                        decoration: BoxDecoration(
                          color: const Color(0xFF213145),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Stack(
                          fit: StackFit.expand,
                          children: [
                            if (_inPhotoBytes != null)
                              Image.memory(
                                _inPhotoBytes!,
                                fit: BoxFit.cover,
                                gaplessPlayback: true,
                                errorBuilder: (ctx, err, stack) => const Center(
                                  child: Icon(Icons.photo_camera,
                                      color: Colors.white24, size: 28),
                                ),
                              )
                            else
                              const Center(
                                child: Icon(Icons.photo_camera_outlined,
                                    color: Colors.white24, size: 28),
                              ),
                            Positioned(
                              left: 6,
                              bottom: 6,
                              child: Container(
                                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                                decoration: BoxDecoration(
                                  color: const Color(0xD9213145),
                                  borderRadius: BorderRadius.circular(4),
                                ),
                                child: const Text(
                                  'Foto Saat Masuk',
                                  style: TextStyle(
                                    fontSize: 11,
                                    fontWeight: FontWeight.w600,
                                    color: Colors.white,
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),

                      const SizedBox(height: 6),

                      // Plate Box
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.symmetric(vertical: 8),
                        decoration: BoxDecoration(
                          color: const Color(0xFF213145),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Column(
                          children: [
                            const Text(
                              'Plat Check-In',
                              style: TextStyle(
                                fontSize: 11,
                                color: Color(0xFFCBDBF5),
                                letterSpacing: 0.5,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              _checkInPlate,
                              style: const TextStyle(
                                fontSize: 18,
                                fontWeight: FontWeight.w800,
                                letterSpacing: 1.5,
                                color: Colors.white,
                                fontFamily: 'monospace',
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),

              const SizedBox(height: 8),

              // 2. Saat Keluar
              Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: _isPlateMatched ? AppColors.spTint1 : AppColors.spDangerBg.withValues(alpha: 0.3),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(
                      color: _isPlateMatched ? AppColors.spTint3 : AppColors.spDanger.withValues(alpha: 0.5),
                      width: _isPlateMatched ? 1 : 1.5,
                    ),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Flexible(
                            child: Text(
                              '2. KELUAR',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w800,
                                color: _isPlateMatched ? AppColors.spPrimary : AppColors.spDangerInk,
                              ),
                            ),
                          ),
                          const SizedBox(width: 4),
                          Text(
                            _checkOutTime,
                            style: const TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w700,
                              color: AppColors.spInk2,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 6),

                      // Egress Photo Preview — kamera inline, mirip check-in.
                      Container(
                        height: 200,
                        clipBehavior: Clip.antiAlias,
                        decoration: BoxDecoration(
                          color: const Color(0xFF213145),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Stack(
                          fit: StackFit.expand,
                          children: [
                            if (_outPreviewing && _outPhotoPath != null)
                              Image.file(
                                File(_outPhotoPath!),
                                fit: BoxFit.cover,
                                errorBuilder: (ctx, err, stack) => Container(
                                  color: const Color(0xFF213145),
                                  child: const Center(
                                    child: Icon(Icons.broken_image_outlined,
                                        color: Colors.white24, size: 36),
                                  ),
                                ),
                              )
                            else if (_outCamera != null && _outCamReady)
                              CameraPreview(_outCamera!)
                            else if (_outCamError != null)
                              Container(
                                color: const Color(0xFF213145),
                                alignment: Alignment.center,
                                padding: const EdgeInsets.symmetric(horizontal: 24),
                                child: Text(
                                  _outCamError!,
                                  textAlign: TextAlign.center,
                                  style: TextStyle(
                                    fontSize: 14,
                                    color: Colors.white.withValues(alpha: 0.8),
                                    height: 1.4,
                                  ),
                                ),
                              )
                            else
                              Container(
                                color: const Color(0xFF213145),
                                child: const Center(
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
                                        style: TextStyle(
                                          fontSize: 14,
                                          color: Colors.white54,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            // Label konteks (kiri atas).
                            Positioned(
                              top: 10,
                              left: 10,
                              child: Container(
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 8, vertical: 3),
                                decoration: BoxDecoration(
                                  color: const Color(0xD9213145),
                                  borderRadius: BorderRadius.circular(4),
                                ),
                                child: const Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Icon(Icons.photo_camera_outlined,
                                        size: 12, color: Colors.white70),
                                    SizedBox(width: 4),
                                    Text(
                                      'Foto Saat Keluar',
                                      style: TextStyle(
                                        fontSize: 11,
                                        fontWeight: FontWeight.w600,
                                        color: Colors.white,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),

                            // Toggle senter (kanan atas).
                            Positioned(
                              top: 8,
                              right: 8,
                              child: InkWell(
                                onTap: () => unawaited(_toggleOutTorch()),
                                borderRadius: BorderRadius.circular(20),
                                child: Container(
                                  width: 38,
                                  height: 38,
                                  decoration: BoxDecoration(
                                    color: _outTorchOn
                                        ? Colors.amber.withValues(alpha: 0.3)
                                        : const Color(0xCC213145),
                                    shape: BoxShape.circle,
                                  ),
                                  child: Icon(
                                    _outTorchOn
                                        ? Icons.flash_on_rounded
                                        : Icons.flash_off_rounded,
                                    size: 18,
                                    color: _outTorchOn ? Colors.amber : Colors.white,
                                  ),
                                ),
                              ),
                            ),

                            // Status (tengah bawah) — teks pendek + ellipsis agar tidak overflow.
                            Positioned(
                              bottom: 10,
                              left: 10,
                              right: 10,
                              child: Center(
                                child: Container(
                                  padding: const EdgeInsets.symmetric(
                                      horizontal: 10, vertical: 4),
                                  decoration: BoxDecoration(
                                    color: Colors.white.withValues(alpha: 0.92),
                                    borderRadius: BorderRadius.circular(16),
                                  ),
                                  child: Text(
                                    _outPreviewing
                                        ? 'Pratinjau'
                                        : _outCamReady
                                            ? 'Kamera Aktif'
                                            : (_outCamError != null
                                                ? 'Tanpa Kamera'
                                                : 'Menyiapkan…'),
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(
                                      fontSize: 12,
                                      fontWeight: FontWeight.w700,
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

                      // Tombol aksi kamera inline.
                      Row(
                        children: [
                          Expanded(
                            child: _outPreviewing
                                ? OutlinedButton.icon(
                                    onPressed: _retakeOutPhoto,
                                    icon: const Icon(Icons.refresh_rounded, size: 16),
                                    label: const Text('Foto Ulang'),
                                    style: OutlinedButton.styleFrom(
                                      foregroundColor: AppColors.spPrimary600,
                                      minimumSize: const Size.fromHeight(40),
                                    ),
                                  )
                                : FilledButton.icon(
                                    onPressed: _outCapturing
                                        ? null
                                        : () => unawaited(_captureOutPhotoInline()),
                                    icon: const Icon(Icons.camera_alt_rounded, size: 16),
                                    label: Text(
                                        _outCapturing ? 'Memotret…' : 'Ambil Foto'),
                                    style: FilledButton.styleFrom(
                                      minimumSize: const Size.fromHeight(40),
                                    ),
                                  ),
                          ),
                        ],
                      ),

                      const SizedBox(height: 6),

                      // Plate Box
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.symmetric(vertical: 8),
                        decoration: BoxDecoration(
                          color: const Color(0xFF213145),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Column(
                          children: [
                            const Text(
                              'Plat Check-Out',
                              style: TextStyle(
                                fontSize: 11,
                                color: Color(0xFFCBDBF5),
                                letterSpacing: 0.5,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              _currentCheckOutPlate.isNotEmpty
                                  ? _currentCheckOutPlate
                                  : 'TIDAK TERDETEKSI',
                              style: TextStyle(
                                fontSize: 18,
                                fontWeight:
                                    _isPlateMatched ? FontWeight.w800 : FontWeight.w900,
                                letterSpacing: 1.5,
                                color: _isPlateMatched
                                    ? Colors.white
                                    : AppColors.spDanger,
                                fontFamily: 'monospace',
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 6),
                      OutlinedButton.icon(
                        onPressed: _useSamePlate,
                        icon: const Icon(Icons.done_all_rounded, size: 16),
                        label: const Text('Plat Sama dengan Masuk'),
                        style: OutlinedButton.styleFrom(
                          foregroundColor: AppColors.spPrimary600,
                          side: BorderSide(
                            color: AppColors.spPrimary600.withValues(alpha: 0.5),
                          ),
                          minimumSize: const Size.fromHeight(40),
                        ),
                      ),
                    ],
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildActiveSessionMetadata() {
    final session = _session;
    if (session == null) return const SizedBox.shrink();
    return Container(
      padding: const EdgeInsets.all(16),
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
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(
                child: Row(
                  children: const [
                    Icon(Icons.storage_rounded, size: 18, color: AppColors.spPrimary),
                    SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        'Data Sesi Aktif',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w800,
                          color: AppColors.spInk,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: AppColors.spTint5,
                  borderRadius: BorderRadius.circular(AppRadius.pill),
                ),
                child: Text(
                  _sessionId,
                  style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    color: AppColors.spPrimary800,
                  ),
                ),
              ),
            ],
          ),

          const SizedBox(height: 12),

          // 2-column, 6-cell grid
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              _buildMetaCell('NIM', _currentNim, flexWidth: true),
              _buildMetaCell('PLAT CHECK-IN', _checkInPlate, flexWidth: true, isBrand: true),
              _buildMetaCell('WAKTU MASUK', _checkInTime, flexWidth: true),
              _buildMetaCell('WAKTU SCAN KELUAR', _checkOutTime, flexWidth: true),
              _buildMetaCell('DURASI', _durationText, flexWidth: true, isBrand: true),
              _buildMetaCell(
                'STATUS',
                _isPlateMatched ? 'Sesuai' : 'Perlu Verifikasi',
                flexWidth: true,
                isBrand: _isPlateMatched,
                isDanger: !_isPlateMatched,
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildManualVerificationSection() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.spSurface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.spDanger.withValues(alpha: 0.3)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.04),
            blurRadius: 6,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: const [
              Icon(Icons.assignment_late_outlined, color: AppColors.spDanger, size: 20),
              SizedBox(width: 8),
              Expanded(
                child: Text(
                  'Verifikasi Manual Petugas',
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 17,
                    fontWeight: FontWeight.w800,
                    color: AppColors.spDangerInk,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          const Text(
            'Plat berbeda dengan rekaman check-in. Untuk pelepasan manual, KTM wajib dicentang pada langkah di bawah dan catatan verifikasi fisik wajib diisi.',
            style: TextStyle(fontSize: 14, color: AppColors.spInk2),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _manualNoteController,
            maxLines: 3,
            decoration: InputDecoration(
              hintText: 'Tuliskan catatan verifikasi (contoh: STNK asli cocok dengan NIM, plat belakang pudar)...',
              hintStyle: const TextStyle(fontSize: 14, color: AppColors.spInk4),
              filled: true,
              fillColor: AppColors.spTint1,
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(8),
                borderSide: const BorderSide(color: AppColors.spBorder),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildActionControls() {
    return Column(
      children: [
        // KTM Inspection Checkbox Card — satu pintu wajib untuk semua sukses.
        InkWell(
          onTap: () {
            rebuild(() {
              _ktmChecked = !_ktmChecked;
            });
          },
          borderRadius: BorderRadius.circular(14),
          child: Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: AppColors.spSurface,
              borderRadius: BorderRadius.circular(14),
              border: const Border.fromBorderSide(
                BorderSide(color: AppColors.spBorderMid),
              ),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.03),
                  blurRadius: 6,
                  offset: const Offset(0, 2),
                ),
              ],
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Checkbox(
                  value: _ktmChecked,
                  onChanged: (val) {
                    rebuild(() {
                      _ktmChecked = val ?? false;
                    });
                  },
                  activeColor: AppColors.spPrimary,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(4)),
                ),
                const SizedBox(width: 8),
                const Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'KTM telah diperiksa secara visual',
                        style: TextStyle(
                          fontSize: 17,
                          fontWeight: FontWeight.w700,
                          color: AppColors.spInk,
                        ),
                      ),
                      SizedBox(height: 4),
                      Text(
                        'Pastikan KTM yang ditunjukkan sesuai dengan mahasiswa sebelum menyelesaikan Check-Out.',
                        style: TextStyle(
                          fontSize: 15,
                          color: AppColors.spInk2,
                          height: 1.35,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),

        const SizedBox(height: 12),

        // Confirm Button — satu pintu: enabled selama ada sesi & tidak submit.
        ElevatedButton.icon(
          onPressed: (_session != null && !_isSubmitting)
              ? _handleConfirmCheckOut
              : null,
          style: ElevatedButton.styleFrom(
            backgroundColor: AppColors.spPrimary,
            foregroundColor: Colors.white,
            disabledBackgroundColor: AppColors.spPrimary.withValues(alpha: 0.35),
            disabledForegroundColor: Colors.white70,
            elevation: _ktmChecked ? 2 : 0,
            minimumSize: const Size.fromHeight(56),
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
          ),
          icon: _isSubmitting
              ? const SizedBox(
                  width: 20,
                  height: 20,
                  child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                )
              : const Icon(Icons.check_circle_rounded, size: 20),
          label: Text(
            _isSubmitting ? 'Memproses...' : 'Konfirmasi Check-Out',
            style: const TextStyle(
              fontSize: 17,
              fontWeight: FontWeight.w800,
              letterSpacing: 0.3,
            ),
          ),
        ),

        const SizedBox(height: 10),

        // Action row for Tolak Keluar & Void
        Row(
          children: [
            Expanded(
              child: OutlinedButton.icon(
                onPressed: (_session == null || _isSubmitting) ? null : _showRejectDialog,
                style: OutlinedButton.styleFrom(
                  foregroundColor: AppColors.spDanger,
                  side: const BorderSide(color: AppColors.spDanger),
                  padding: const EdgeInsets.symmetric(vertical: 10),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                ),
                icon: const Icon(Icons.cancel_outlined, size: 16),
                label: const Text(
                  'Tolak Keluar',
                  style: TextStyle(fontWeight: FontWeight.w700, fontSize: 14),
                ),
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: OutlinedButton.icon(
                onPressed: (_session == null || _isSubmitting) ? null : _showVoidDialog,
                style: OutlinedButton.styleFrom(
                  foregroundColor: AppColors.spWarnInk,
                  side: const BorderSide(color: AppColors.spWarn),
                  padding: const EdgeInsets.symmetric(vertical: 10),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                ),
                icon: const Icon(Icons.delete_forever_outlined, size: 16),
                label: const Text(
                  'Batalkan (Void)',
                  style: TextStyle(fontWeight: FontWeight.w700, fontSize: 14),
                ),
              ),
            ),
          ],
        ),
      ],
    );
  }
}
