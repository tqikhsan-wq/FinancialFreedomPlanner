import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../utils/format_rupiah.dart';

/// Mengubah nama kategori teknis dari API menjadi istilah sehari-hari yang mudah dipahami.
String namaKategoriRamah(String kategori) {
  switch (kategori) {
    case 'Saham ID':
      return 'Saham Indonesia';
    case 'Emas':
      return 'Emas';
    case 'Saham Global':
      return 'Saham Luar Negeri';
    case 'Obligasi':
      return 'Obligasi (Surat Utang)';
    case 'Kripto':
      return 'Kripto (Bitcoin)';
    default:
      return kategori;
  }
}

/// Palet warna fintech modern untuk setiap jenis aset.
Color warnaKategori(String kategori) {
  switch (kategori) {
    case 'Saham ID':
      return const Color(0xFF10B981); // Emerald
    case 'Emas':
      return const Color(0xFFF59E0B); // Amber Gold
    case 'Saham Global':
      return const Color(0xFF3B82F6); // Royal Blue
    case 'Obligasi':
      return const Color(0xFF6366F1); // Indigo
    case 'Kripto':
      return const Color(0xFFF43F5E); // Coral Rose
    default:
      return const Color(0xFF64748B);
  }
}

/// Lingkaran indikator persentase peluang sukses bergaya modern untuk Hero Card.
class GaugePeluangWidget extends StatelessWidget {
  const GaugePeluangWidget({
    super.key,
    required this.persen,
    this.ukuran = 104,
  });

  final double persen;
  final double ukuran;

  @override
  Widget build(BuildContext context) {
    final warna = persen >= 70
        ? const Color(0xFF059669)
        : (persen >= 50 ? const Color(0xFFD97706) : const Color(0xFFE60023));

    return SizedBox(
      width: ukuran,
      height: ukuran,
      child: CustomPaint(
        painter: _GaugePainter(persen: persen, warna: warna),
        child: Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                '${persen.toStringAsFixed(0)}%',
                style: TextStyle(
                  fontSize: 23,
                  fontWeight: FontWeight.w900,
                  color: warna,
                  height: 1.05,
                ),
              ),
              const SizedBox(height: 2),
              const Text(
                'Peluang',
                style: TextStyle(fontSize: 10.5, color: Color(0xFF57534E)),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _GaugePainter extends CustomPainter {
  _GaugePainter({required this.persen, required this.warna});

  final double persen;
  final Color warna;

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final radius = math.min(size.width, size.height) / 2 - 7;
    const stroke = 9.5;

    final trackPaint = Paint()
      ..color = const Color(0x1F1C1917)
      ..style = PaintingStyle.stroke
      ..strokeWidth = stroke
      ..strokeCap = StrokeCap.round;

    canvas.drawCircle(center, radius, trackPaint);

    final nilai = (persen.clamp(0.0, 100.0) / 100.0) * 2 * math.pi;
    if (nilai <= 0) return;

    final arcPaint = Paint()
      ..color = warna
      ..style = PaintingStyle.stroke
      ..strokeWidth = stroke
      ..strokeCap = StrokeCap.round;

    canvas.drawArc(
      Rect.fromCircle(center: center, radius: radius),
      -math.pi / 2,
      nilai,
      false,
      arcPaint,
    );
  }

  @override
  bool shouldRepaint(covariant _GaugePainter oldDelegate) =>
      oldDelegate.persen != persen || oldDelegate.warna != warna;
}

/// Grafik Donat modern untuk menampilkan persentase pembagian uang investasi.
class DonutAlokasiChart extends StatelessWidget {
  const DonutAlokasiChart({
    super.key,
    required this.perJenis,
    this.ukuran = 155,
  });

  final List<Map<String, dynamic>> perJenis;
  final double ukuran;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: ukuran,
      height: ukuran,
      child: CustomPaint(
        painter: _DonutPainter(perJenis),
        child: Center(
          child: Container(
            width: ukuran * 0.56,
            height: ukuran * 0.56,
            decoration: BoxDecoration(
              color: const Color(0xFFF8FAFC),
              shape: BoxShape.circle,
              border: Border.all(color: const Color(0xFFE2E8F0)),
            ),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text(
                  '100%',
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w800,
                    color: const Color(0xFF0F172A),
                  ),
                ),
                const Text(
                  'Bagi Uang',
                  style: TextStyle(fontSize: 10.5, color: Color(0xFF64748B)),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _DonutPainter extends CustomPainter {
  _DonutPainter(this.perJenis);

  final List<Map<String, dynamic>> perJenis;

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final radius = math.min(size.width, size.height) / 2 - 14;
    const strokeWidth = 24.0;

    final total = perJenis.fold<double>(
      0,
      (sum, item) => sum + ((item['persen'] as num?)?.toDouble() ?? 0),
    );
    if (total <= 0) return;

    var sudutAwal = -math.pi / 2;
    for (final item in perJenis) {
      final persen = (item['persen'] as num?)?.toDouble() ?? 0;
      if (persen <= 0) continue;
      final sudutSapuan = (persen / total) * 2 * math.pi;

      final paint = Paint()
        ..color = warnaKategori(item['kategori']?.toString() ?? '')
        ..style = PaintingStyle.stroke
        ..strokeWidth = strokeWidth
        ..strokeCap = StrokeCap.butt;

      canvas.drawArc(
        Rect.fromCircle(center: center, radius: radius),
        sudutAwal,
        math.max(0.01, sudutSapuan - 0.03),
        false,
        paint,
      );
      sudutAwal += sudutSapuan;
    }
  }

  @override
  bool shouldRepaint(covariant _DonutPainter oldDelegate) =>
      oldDelegate.perJenis != perJenis;
}

/// Grafik garis perkiraan uang per tahun + daya beli setelah inflasi + rentang pasar + target.
class GrafikProyeksiChart extends StatelessWidget {
  const GrafikProyeksiChart({
    super.key,
    required this.proyeksiPerTahun,
    required this.targetDana,
  });

  final List<Map<String, dynamic>> proyeksiPerTahun;
  final double targetDana;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SizedBox(
          height: 230,
          width: double.infinity,
          child: CustomPaint(
            painter: _ProyeksiPainter(
              proyeksiPerTahun: proyeksiPerTahun,
              targetDana: targetDana,
            ),
          ),
        ),
        const SizedBox(height: 10),
        const Wrap(
          spacing: 14,
          runSpacing: 6,
          children: [
            _ItemLegenda(warna: Color(0xFF0D9488), label: 'Uang Nanti'),
            _ItemLegenda(
              warna: Color(0xFF6366F1),
              label: 'Nilai Hari Ini (Inflasi)',
            ),
            _ItemLegenda(
              warna: Color(0xFF93C5FD),
              label: 'Rentang Sepi – Bagus',
              isKotak: true,
            ),
            _ItemLegenda(warna: Color(0xFF94A3B8), label: 'Total Disetor'),
            _ItemLegenda(warna: Color(0xFFF43F5E), label: 'Target Kamu'),
          ],
        ),
      ],
    );
  }
}

class _ItemLegenda extends StatelessWidget {
  const _ItemLegenda({
    required this.warna,
    required this.label,
    this.isKotak = false,
  });

  final Color warna;
  final String label;
  final bool isKotak;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: isKotak ? 12 : 14,
          height: isKotak ? 10 : 3.5,
          decoration: BoxDecoration(
            color: warna,
            borderRadius: BorderRadius.circular(2),
          ),
        ),
        const SizedBox(width: 5),
        Text(
          label,
          style: const TextStyle(fontSize: 11, color: Color(0xFF475569)),
        ),
      ],
    );
  }
}

class _ProyeksiPainter extends CustomPainter {
  _ProyeksiPainter({
    required this.proyeksiPerTahun,
    required this.targetDana,
  });

  final List<Map<String, dynamic>> proyeksiPerTahun;
  final double targetDana;

  @override
  void paint(Canvas canvas, Size size) {
    if (proyeksiPerTahun.length < 2) return;

    const kiri = 58.0;
    const kanan = 12.0;
    const atas = 14.0;
    const bawah = 28.0;
    final lebarPlot = size.width - kiri - kanan;
    final tinggiPlot = size.height - atas - bawah;

    var maxY = targetDana;
    for (final row in proyeksiPerTahun) {
      maxY = math.max(maxY, ((row['optimis_p90'] as num?)?.toDouble() ?? 0));
      maxY = math.max(
        maxY,
        ((row['kekayaan_proyeksi'] as num?)?.toDouble() ?? 0),
      );
    }
    if (maxY <= 0) maxY = 1;
    maxY *= 1.08;

    double posX(int idx) =>
        kiri + (idx / (proyeksiPerTahun.length - 1)) * lebarPlot;
    double posY(double nilai) =>
        atas + tinggiPlot - (nilai / maxY).clamp(0.0, 1.0) * tinggiPlot;

    // Grid horizontal & label sumbu Y
    final gridPaint = Paint()
      ..color = const Color(0xFFF1F5F9)
      ..strokeWidth = 1;
    for (var i = 0; i <= 4; i++) {
      final nilai = maxY * (i / 4);
      final y = posY(nilai);
      canvas.drawLine(Offset(kiri, y), Offset(kiri + lebarPlot, y), gridPaint);
      _gambarTeks(
        canvas,
        formatSingkat(nilai),
        Offset(2, y - 7),
        kiri - 6,
        TextAlign.right,
      );
    }

    // Label sumbu X memakai umur pengguna
    final indeksTampil = <int>{
      0,
      proyeksiPerTahun.length ~/ 2,
      proyeksiPerTahun.length - 1,
    };
    for (final idx in indeksTampil) {
      final umur = proyeksiPerTahun[idx]['umur'];
      final x = posX(idx);
      _gambarTeks(
        canvas,
        'Umur $umur',
        Offset((x - 28).clamp(kiri, size.width - 58), atas + tinggiPlot + 8),
        58,
        TextAlign.center,
      );
    }

    // Area rentang kemungkinan pasar (sepi s.d. bagus)
    final pitaPath = Path();
    for (var i = 0; i < proyeksiPerTahun.length; i++) {
      final x = posX(i);
      final y = posY((proyeksiPerTahun[i]['optimis_p90'] as num).toDouble());
      if (i == 0) {
        pitaPath.moveTo(x, y);
      } else {
        pitaPath.lineTo(x, y);
      }
    }
    for (var i = proyeksiPerTahun.length - 1; i >= 0; i--) {
      final x = posX(i);
      final y = posY((proyeksiPerTahun[i]['pesimis_p10'] as num).toDouble());
      pitaPath.lineTo(x, y);
    }
    pitaPath.close();
    canvas.drawPath(
      pitaPath,
      Paint()..color = const Color(0xFF3B82F6).withValues(alpha: 0.13),
    );

    // Garis target putus-putus
    final yTarget = posY(targetDana);
    final targetPaint = Paint()
      ..color = const Color(0xFFF43F5E)
      ..strokeWidth = 1.6;
    for (double x = kiri; x < kiri + lebarPlot; x += 10) {
      canvas.drawLine(
        Offset(x, yTarget),
        Offset(math.min(x + 6, kiri + lebarPlot), yTarget),
        targetPaint,
      );
    }

    // Garis Total Setoran
    _gambarGaris(
      canvas,
      proyeksiPerTahun,
      'total_setoran',
      posX,
      posY,
      const Color(0xFF94A3B8),
      1.6,
    );

    // Garis Nilai Hari Ini (setelah dipotong inflasi) jika tersedia
    if (proyeksiPerTahun.first['daya_beli_hari_ini'] != null) {
      _gambarGaris(
        canvas,
        proyeksiPerTahun,
        'daya_beli_hari_ini',
        posX,
        posY,
        const Color(0xFF6366F1),
        2.0,
      );
    }

    // Garis Perkiraan Utama + titik akhir
    _gambarGaris(
      canvas,
      proyeksiPerTahun,
      'kekayaan_proyeksi',
      posX,
      posY,
      const Color(0xFF0D9488),
      2.8,
      titikAkhir: true,
    );
  }

  void _gambarGaris(
    Canvas canvas,
    List<Map<String, dynamic>> data,
    String kunci,
    double Function(int) posX,
    double Function(double) posY,
    Color warna,
    double tebal, {
    bool titikAkhir = false,
  }) {
    final path = Path();
    Offset? titikTerakhir;
    for (var i = 0; i < data.length; i++) {
      final nilai = (data[i][kunci] as num?)?.toDouble() ?? 0;
      final x = posX(i);
      final y = posY(nilai);
      titikTerakhir = Offset(x, y);
      if (i == 0) {
        path.moveTo(x, y);
      } else {
        path.lineTo(x, y);
      }
    }
    canvas.drawPath(
      path,
      Paint()
        ..color = warna
        ..style = PaintingStyle.stroke
        ..strokeWidth = tebal
        ..strokeCap = StrokeCap.round,
    );
    if (titikAkhir && titikTerakhir != null) {
      canvas.drawCircle(titikTerakhir, 4.5, Paint()..color = warna);
      canvas.drawCircle(titikTerakhir, 2.0, Paint()..color = Colors.white);
    }
  }

  void _gambarTeks(
    Canvas canvas,
    String teks,
    Offset posisi,
    double lebarMaks,
    TextAlign align,
  ) {
    final tp = TextPainter(
      text: TextSpan(
        text: teks,
        style: const TextStyle(fontSize: 10, color: Color(0xFF64748B)),
      ),
      textAlign: align,
      textDirection: TextDirection.ltr,
    )..layout(minWidth: lebarMaks, maxWidth: lebarMaks);
    tp.paint(canvas, posisi);
  }

  @override
  bool shouldRepaint(covariant _ProyeksiPainter oldDelegate) =>
      oldDelegate.proyeksiPerTahun != proyeksiPerTahun ||
      oldDelegate.targetDana != targetDana;
}

/// Grafik batang bergradasi untuk pertumbuhan perkiraan uang bagi hasil (dividen) per bulan.
class GrafikDividenChart extends StatelessWidget {
  const GrafikDividenChart({super.key, required this.perTahun});

  final List<Map<String, dynamic>> perTahun;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 170,
      width: double.infinity,
      child: CustomPaint(painter: _DividenPainter(perTahun)),
    );
  }
}

class _DividenPainter extends CustomPainter {
  _DividenPainter(this.perTahun);

  final List<Map<String, dynamic>> perTahun;

  @override
  void paint(Canvas canvas, Size size) {
    if (perTahun.isEmpty) return;

    const kiri = 56.0;
    const kanan = 8.0;
    const atas = 12.0;
    const bawah = 24.0;
    final lebarPlot = size.width - kiri - kanan;
    final tinggiPlot = size.height - atas - bawah;

    var maxY = 0.0;
    for (final row in perTahun) {
      maxY = math.max(maxY, (row['dividen_per_bulan'] as num).toDouble());
    }
    if (maxY <= 0) maxY = 1;
    maxY *= 1.15;

    final gridPaint = Paint()
      ..color = const Color(0xFFF1F5F9)
      ..strokeWidth = 1;
    for (var i = 0; i <= 3; i++) {
      final nilai = maxY * (i / 3);
      final y = atas + tinggiPlot - (nilai / maxY) * tinggiPlot;
      canvas.drawLine(Offset(kiri, y), Offset(kiri + lebarPlot, y), gridPaint);
      final tp = TextPainter(
        text: TextSpan(
          text: formatSingkat(nilai),
          style: const TextStyle(fontSize: 10, color: Color(0xFF64748B)),
        ),
        textAlign: TextAlign.right,
        textDirection: TextDirection.ltr,
      )..layout(minWidth: kiri - 6, maxWidth: kiri - 6);
      tp.paint(canvas, Offset(0, y - 7));
    }

    final slot = lebarPlot / perTahun.length;
    final lebarBatang = (slot * 0.62).clamp(3.5, 22.0);

    for (var i = 0; i < perTahun.length; i++) {
      final nilai = (perTahun[i]['dividen_per_bulan'] as num).toDouble();
      final tinggi = (nilai / maxY) * tinggiPlot;
      final x = kiri + i * slot + (slot - lebarBatang) / 2;
      final y = atas + tinggiPlot - tinggi;
      final rect = Rect.fromLTWH(x, y, lebarBatang, tinggi);

      final barPaint = Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color(0xFF14B8A6), Color(0xFF0F766E)],
        ).createShader(rect);

      canvas.drawRRect(
        RRect.fromRectAndCorners(
          rect,
          topLeft: const Radius.circular(5),
          topRight: const Radius.circular(5),
        ),
        barPaint,
      );

      if (i == 0 || i == perTahun.length ~/ 2 || i == perTahun.length - 1) {
        final tp = TextPainter(
          text: TextSpan(
            text: 'Th ${perTahun[i]['tahun']}',
            style: const TextStyle(fontSize: 10, color: Color(0xFF64748B)),
          ),
          textAlign: TextAlign.center,
          textDirection: TextDirection.ltr,
        )..layout(minWidth: 34, maxWidth: 34);
        tp.paint(
          canvas,
          Offset(
            (x + lebarBatang / 2 - 17).clamp(kiri, size.width - 36),
            atas + tinggiPlot + 6,
          ),
        );
      }
    }
  }

  @override
  bool shouldRepaint(covariant _DividenPainter oldDelegate) =>
      oldDelegate.perTahun != perTahun;
}
