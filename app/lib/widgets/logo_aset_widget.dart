import 'dart:math' as math;

import 'package:flutter/material.dart';

import 'duolingo_widgets.dart';

/// Mengembalikan nama resmi saham/instrumen asli agar mudah dikenali dan tidak berubah.
String namaResmiAset(String kode, {String? namaDariApi}) {
  if (namaDariApi != null &&
      namaDariApi.trim().isNotEmpty &&
      namaDariApi.trim().toUpperCase() != kode.trim().toUpperCase()) {
    return namaDariApi;
  }
  switch (kode.toUpperCase()) {
    case 'BBCA.JK':
      return 'Bank Central Asia';
    case 'BBRI.JK':
      return 'Bank Rakyat Indonesia';
    case 'BMRI.JK':
      return 'Bank Mandiri';
    case 'BBNI.JK':
      return 'Bank Negara Indonesia';
    case 'TLKM.JK':
      return 'Telkom Indonesia';
    case 'ASII.JK':
      return 'Astra International';
    case 'UNVR.JK':
      return 'Unilever Indonesia';
    case 'ICBP.JK':
      return 'Indofood CBP';
    case 'ADRO.JK':
      return 'Adaro Energy';
    case 'PTBA.JK':
      return 'Bukit Asam';
    case '^JKSE':
      return 'IHSG Bursa Efek ID';
    case 'EMAS_IDR':
      return 'Emas Murni (IDR/gr)';
    case 'GC=F':
      return 'Emas Dunia (USD)';
    case 'GLD':
      return 'ETF Emas Global';
    case 'TLT':
      return 'Obligasi AS 20+ Th';
    case '^GSPC':
      return 'Indeks S&P 500 AS';
    case 'BTC-USD':
      return 'Bitcoin (BTC)';
    default:
      return kode;
  }
}

/// Kode ticker bersih tanpa akhiran .JK untuk lencana teks logo (kode asli tetap ditampilkan di kartu).
String kodeSingkatLogo(String kode) {
  final k = kode.toUpperCase();
  if (k.endsWith('.JK')) return k.substring(0, k.length - 3);
  if (k == 'EMAS_IDR' || k == 'GC=F' || k == 'GLD') return 'GOLD';
  if (k == 'BTC-USD') return 'BTC';
  if (k == '^GSPC') return 'S&P';
  if (k == '^JKSE') return 'IHSG';
  return k;
}

/// Logo khas masing-masing Saham Indonesia, Emas, Obligasi, Indeks Global, & Bitcoin.
/// Menampilkan warna identitas korporat asli + lambang vektor tajam (bukan gambar monster).
class LogoSahamAset extends StatelessWidget {
  const LogoSahamAset({
    super.key,
    required this.kode,
    this.kategori = '',
    this.ukuran = 56,
  });

  final String kode;
  final String kategori;
  final double ukuran;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: ukuran,
      height: ukuran,
      child: CustomPaint(
        painter: _LogoAsetPainter(
          kode: kode.toUpperCase(),
          kategori: kategori,
        ),
      ),
    );
  }
}

class _LogoAsetPainter extends CustomPainter {
  _LogoAsetPainter({required this.kode, required this.kategori});

  final String kode;
  final String kategori;

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    final rect = Offset.zero & size;
    final radius = Radius.circular(w * 0.28);
    final rrect = RRect.fromRectAndRadius(rect.deflate(1.2), radius);

    // Bayangan lembut di bawah lencana logo
    canvas.drawRRect(
      rrect.shift(const Offset(0, 2)),
      Paint()..color = Colors.black.withValues(alpha: 0.16),
    );

    switch (kode) {
      case 'BBCA.JK':
        _lukisBca(canvas, rrect, w, h);
      case 'BBRI.JK':
        _lukisBri(canvas, rrect, w, h);
      case 'BMRI.JK':
        _lukisMandiri(canvas, rrect, w, h);
      case 'BBNI.JK':
        _lukisBni(canvas, rrect, w, h);
      case 'TLKM.JK':
        _lukisTelkom(canvas, rrect, w, h);
      case 'ASII.JK':
        _lukisAstra(canvas, rrect, w, h);
      case 'UNVR.JK':
        _lukisUnilever(canvas, rrect, w, h);
      case 'ICBP.JK':
        _lukisIndofood(canvas, rrect, w, h);
      case 'ADRO.JK':
        _lukisAdaro(canvas, rrect, w, h);
      case 'PTBA.JK':
        _lukisPtba(canvas, rrect, w, h);
      case '^JKSE':
        _lukisIhsg(canvas, rrect, w, h);
      case 'EMAS_IDR':
      case 'GC=F':
      case 'GLD':
        _lukisEmas(canvas, rrect, w, h);
      case 'BTC-USD':
        _lukisBitcoin(canvas, rrect, w, h);
      case '^GSPC':
        _lukisSp500(canvas, rrect, w, h);
      case 'TLT':
        _lukisObligasi(canvas, rrect, w, h);
      default:
        _lukisDefault(canvas, rrect, w, h);
    }

    // Garis tepi tegas agar rapi di atas warna kartu apa pun
    canvas.drawRRect(
      rrect,
      Paint()
        ..color = WarnaDuo.garisHitam
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.0,
    );
  }

  void _gambarTeksLogo(
    Canvas canvas,
    String teks,
    Offset pusat,
    double ukuranFont, {
    Color warna = Colors.white,
    FontStyle gaya = FontStyle.normal,
    double spasi = -0.3,
  }) {
    final tp = TextPainter(
      text: TextSpan(
        text: teks,
        style: TextStyle(
          color: warna,
          fontSize: ukuranFont,
          fontWeight: FontWeight.w900,
          fontStyle: gaya,
          letterSpacing: spasi,
          height: 1.0,
        ),
      ),
      textAlign: TextAlign.center,
      textDirection: TextDirection.ltr,
    )..layout();
    tp.paint(canvas, Offset(pusat.dx - tp.width / 2, pusat.dy - tp.height / 2));
  }

  /// BBCA.JK — Biru Khas BCA + kelopak cengkeh putih + teks BCA tebal miring
  void _lukisBca(Canvas canvas, RRect rrect, double w, double h) {
    canvas.drawRRect(rrect, Paint()..color = const Color(0xFF005BAA));
    final putih = Paint()
      ..color = Colors.white
      ..style = PaintingStyle.stroke
      ..strokeWidth = w * 0.05
      ..strokeCap = StrokeCap.round;
    final c = Offset(w * 0.5, h * 0.34);
    canvas.drawArc(
      Rect.fromCenter(center: c, width: w * 0.34, height: h * 0.22),
      math.pi,
      math.pi,
      false,
      putih,
    );
    canvas.drawLine(Offset(c.dx, h * 0.20), Offset(c.dx, h * 0.42), putih);
    _gambarTeksLogo(
      canvas,
      'BCA',
      Offset(w * 0.5, h * 0.68),
      w * 0.28,
      gaya: FontStyle.italic,
    );
  }

  /// BBRI.JK — Biru BRI + lencana kotak monogram putih & aksen oranye BRI
  void _lukisBri(Canvas canvas, RRect rrect, double w, double h) {
    canvas.drawRRect(rrect, Paint()..color = const Color(0xFF00529C));
    final kotakB = RRect.fromRectAndRadius(
      Rect.fromCenter(
        center: Offset(w * 0.5, h * 0.33),
        width: w * 0.36,
        height: h * 0.25,
      ),
      const Radius.circular(5),
    );
    canvas.drawRRect(
      kotakB,
      Paint()
        ..color = Colors.white
        ..style = PaintingStyle.stroke
        ..strokeWidth = w * 0.048,
    );
    canvas.drawCircle(
      Offset(w * 0.75, h * 0.24),
      w * 0.055,
      Paint()..color = const Color(0xFFF37021),
    );
    _gambarTeksLogo(canvas, 'BRI', Offset(w * 0.5, h * 0.69), w * 0.28);
  }

  /// BMRI.JK — Biru Tua Mandiri + pita gelombang emas khas Mandiri di atas
  void _lukisMandiri(Canvas canvas, RRect rrect, double w, double h) {
    canvas.drawRRect(rrect, Paint()..color = const Color(0xFF003D79));
    final pita = Path()
      ..moveTo(w * 0.20, h * 0.38)
      ..quadraticBezierTo(w * 0.38, h * 0.18, w * 0.54, h * 0.34)
      ..quadraticBezierTo(w * 0.68, h * 0.46, w * 0.82, h * 0.25);
    canvas.drawPath(
      pita,
      Paint()
        ..color = const Color(0xFFFFB700)
        ..style = PaintingStyle.stroke
        ..strokeWidth = w * 0.085
        ..strokeCap = StrokeCap.round,
    );
    _gambarTeksLogo(canvas, 'BMRI', Offset(w * 0.5, h * 0.70), w * 0.23);
  }

  /// BBNI.JK — Toska BNI + blok aksen oranye 46
  void _lukisBni(Canvas canvas, RRect rrect, double w, double h) {
    canvas.drawRRect(rrect, Paint()..color = const Color(0xFF006677));
    final aksen = RRect.fromRectAndRadius(
      Rect.fromCenter(
        center: Offset(w * 0.5, h * 0.31),
        width: w * 0.42,
        height: h * 0.20,
      ),
      const Radius.circular(5),
    );
    canvas.drawRRect(aksen, Paint()..color = const Color(0xFFF15A23));
    _gambarTeksLogo(canvas, '46', Offset(w * 0.5, h * 0.31), w * 0.16);
    _gambarTeksLogo(canvas, 'BNI', Offset(w * 0.5, h * 0.69), w * 0.28);
  }

  /// TLKM.JK — Merah Telkom Indonesia + pancaran sinyal putih
  void _lukisTelkom(Canvas canvas, RRect rrect, double w, double h) {
    canvas.drawRRect(rrect, Paint()..color = const Color(0xFFE11D48));
    final sinyal = Paint()
      ..color = Colors.white
      ..style = PaintingStyle.stroke
      ..strokeWidth = w * 0.048
      ..strokeCap = StrokeCap.round;
    canvas.drawArc(
      Rect.fromCenter(
        center: Offset(w * 0.5, h * 0.44),
        width: w * 0.44,
        height: h * 0.36,
      ),
      -math.pi * 0.82,
      math.pi * 0.64,
      false,
      sinyal,
    );
    canvas.drawCircle(
      Offset(w * 0.5, h * 0.38),
      w * 0.055,
      Paint()..color = Colors.white,
    );
    _gambarTeksLogo(canvas, 'TLKM', Offset(w * 0.5, h * 0.70), w * 0.23);
  }

  /// ASII.JK — Biru Astra International + lintasan orbit global
  void _lukisAstra(Canvas canvas, RRect rrect, double w, double h) {
    canvas.drawRRect(rrect, Paint()..color = const Color(0xFF1D4ED8));
    canvas.save();
    canvas.translate(w * 0.5, h * 0.34);
    canvas.rotate(-0.35);
    canvas.drawOval(
      Rect.fromCenter(center: Offset.zero, width: w * 0.48, height: h * 0.18),
      Paint()
        ..color = const Color(0xFF93C5FD)
        ..style = PaintingStyle.stroke
        ..strokeWidth = w * 0.045,
    );
    canvas.restore();
    _gambarTeksLogo(canvas, 'ASII', Offset(w * 0.5, h * 0.70), w * 0.24);
  }

  /// UNVR.JK — Biru Tua Unilever + huruf U ikonik besar
  void _lukisUnilever(Canvas canvas, RRect rrect, double w, double h) {
    canvas.drawRRect(rrect, Paint()..color = const Color(0xFF1E3A8A));
    _gambarTeksLogo(canvas, 'U', Offset(w * 0.5, h * 0.38), w * 0.42);
    _gambarTeksLogo(
      canvas,
      'UNVR',
      Offset(w * 0.5, h * 0.76),
      w * 0.19,
      warna: const Color(0xFFBFDBFE),
    );
  }

  /// ICBP.JK — Merah-Biru Indofood CBP
  void _lukisIndofood(Canvas canvas, RRect rrect, double w, double h) {
    canvas.drawRRect(rrect, Paint()..color = const Color(0xFFDC2626));
    final pitaBiru = RRect.fromRectAndRadius(
      Rect.fromCenter(
        center: Offset(w * 0.5, h * 0.32),
        width: w * 0.56,
        height: h * 0.18,
      ),
      const Radius.circular(6),
    );
    canvas.drawRRect(pitaBiru, Paint()..color = const Color(0xFF1E3A8A));
    _gambarTeksLogo(canvas, 'CBP', Offset(w * 0.5, h * 0.32), w * 0.15);
    _gambarTeksLogo(canvas, 'ICBP', Offset(w * 0.5, h * 0.69), w * 0.23);
  }

  /// ADRO.JK — Hijau Energi Adaro
  void _lukisAdaro(Canvas canvas, RRect rrect, double w, double h) {
    canvas.drawRRect(rrect, Paint()..color = const Color(0xFF047857));
    final daun = Path()
      ..moveTo(w * 0.5, h * 0.17)
      ..quadraticBezierTo(w * 0.72, h * 0.28, w * 0.5, h * 0.46)
      ..quadraticBezierTo(w * 0.28, h * 0.28, w * 0.5, h * 0.17)
      ..close();
    canvas.drawPath(daun, Paint()..color = const Color(0xFFA7F3D0));
    _gambarTeksLogo(canvas, 'ADRO', Offset(w * 0.5, h * 0.70), w * 0.22);
  }

  /// PTBA.JK — Navy & Emas Tambang Bukit Asam
  void _lukisPtba(Canvas canvas, RRect rrect, double w, double h) {
    canvas.drawRRect(rrect, Paint()..color = const Color(0xFF1E293B));
    final berlian = Path()
      ..moveTo(w * 0.5, h * 0.17)
      ..lineTo(w * 0.67, h * 0.32)
      ..lineTo(w * 0.5, h * 0.47)
      ..lineTo(w * 0.33, h * 0.32)
      ..close();
    canvas.drawPath(berlian, Paint()..color = const Color(0xFFF59E0B));
    _gambarTeksLogo(canvas, 'PTBA', Offset(w * 0.5, h * 0.71), w * 0.22);
  }

  /// ^JKSE — Merah Putih Bursa Efek Indonesia (IHSG) + grafik naik
  void _lukisIhsg(Canvas canvas, RRect rrect, double w, double h) {
    canvas.drawRRect(rrect, Paint()..color = const Color(0xFFB91C1C));
    final tren = Path()
      ..moveTo(w * 0.22, h * 0.44)
      ..lineTo(w * 0.40, h * 0.32)
      ..lineTo(w * 0.54, h * 0.38)
      ..lineTo(w * 0.76, h * 0.20);
    canvas.drawPath(
      tren,
      Paint()
        ..color = Colors.white
        ..style = PaintingStyle.stroke
        ..strokeWidth = w * 0.06
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round,
    );
    _gambarTeksLogo(canvas, 'IHSG', Offset(w * 0.5, h * 0.71), w * 0.23);
  }

  /// EMAS_IDR / GC=F / GLD — Lencana Batangan Logam Mulia Emas 999.9 Berkilau
  void _lukisEmas(Canvas canvas, RRect rrect, double w, double h) {
    canvas.drawRRect(
      rrect,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: const [
            Color(0xFFFEF08A),
            Color(0xFFF59E0B),
            Color(0xFFB45309),
          ],
        ).createShader(rrect.outerRect),
    );
    // Bentuk trapesium emas batangan Antam
    final batang = Path()
      ..moveTo(w * 0.30, h * 0.22)
      ..lineTo(w * 0.70, h * 0.22)
      ..lineTo(w * 0.78, h * 0.46)
      ..lineTo(w * 0.22, h * 0.46)
      ..close();
    canvas.drawPath(batang, Paint()..color = const Color(0xFFFFFBEB));
    canvas.drawPath(
      batang,
      Paint()
        ..color = const Color(0xFF78350F)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.6,
    );
    _gambarTeksLogo(
      canvas,
      '999.9',
      Offset(w * 0.5, h * 0.34),
      w * 0.14,
      warna: const Color(0xFF78350F),
    );
    _gambarTeksLogo(
      canvas,
      kode == 'EMAS_IDR' ? 'EMAS' : kode,
      Offset(w * 0.5, h * 0.71),
      w * 0.22,
      warna: const Color(0xFF1C1917),
    );
  }

  /// BTC-USD — Koin Oranye Resmi Bitcoin (₿)
  void _lukisBitcoin(Canvas canvas, RRect rrect, double w, double h) {
    canvas.drawRRect(rrect, Paint()..color = const Color(0xFFF7931A));
    canvas.save();
    canvas.translate(w * 0.5, h * 0.48);
    canvas.rotate(0.16);
    _gambarTeksLogo(canvas, '₿', Offset.zero, w * 0.54);
    canvas.restore();
  }

  /// ^GSPC — Indeks Saham Amerika S&P 500
  void _lukisSp500(Canvas canvas, RRect rrect, double w, double h) {
    canvas.drawRRect(rrect, Paint()..color = const Color(0xFF0F172A));
    canvas.drawRect(
      Rect.fromLTWH(w * 0.16, h * 0.20, w * 0.68, h * 0.08),
      Paint()..color = const Color(0xFFEF4444),
    );
    _gambarTeksLogo(canvas, 'S&P', Offset(w * 0.5, h * 0.46), w * 0.25);
    _gambarTeksLogo(
      canvas,
      '500',
      Offset(w * 0.5, h * 0.73),
      w * 0.22,
      warna: const Color(0xFF38BDF8),
    );
  }

  /// TLT — Surat Utang / Obligasi Negara
  void _lukisObligasi(Canvas canvas, RRect rrect, double w, double h) {
    canvas.drawRRect(rrect, Paint()..color = const Color(0xFF4338CA));
    // Ikon pilar gedung perbendaharaan / surat berharga
    final putih = Paint()..color = const Color(0xFFE0E7FF);
    final atap = Path()
      ..moveTo(w * 0.5, h * 0.16)
      ..lineTo(w * 0.76, h * 0.30)
      ..lineTo(w * 0.24, h * 0.30)
      ..close();
    canvas.drawPath(atap, putih);
    for (final dx in [w * 0.33, w * 0.50, w * 0.67]) {
      canvas.drawRect(
        Rect.fromCenter(
          center: Offset(dx, h * 0.39),
          width: w * 0.07,
          height: h * 0.16,
        ),
        putih,
      );
    }
    _gambarTeksLogo(canvas, 'TLT', Offset(w * 0.5, h * 0.72), w * 0.24);
  }

  void _lukisDefault(Canvas canvas, RRect rrect, double w, double h) {
    canvas.drawRRect(rrect, Paint()..color = const Color(0xFF334155));
    _gambarTeksLogo(
      canvas,
      kodeSingkatLogo(kode),
      Offset(w * 0.5, h * 0.52),
      w * 0.24,
    );
  }

  @override
  bool shouldRepaint(covariant _LogoAsetPainter oldDelegate) =>
      oldDelegate.kode != kode || oldDelegate.kategori != kategori;
}

/// Kartu Koleksi Saham & Instrumen Asli:
/// Mempertahankan nama & kode saham asli (BBCA.JK, BBRI.JK, EMAS_IDR, BTC-USD, dll.)
/// lengkap dengan Logo Khas Saham/Instrumen di tengah kartu dan gaya modern ber-border tegas.
class KartuSahamKoleksi extends StatelessWidget {
  const KartuSahamKoleksi({
    super.key,
    required this.kodeAset,
    required this.namaAset,
    required this.kategoriLabel,
    required this.nilaiUtama,
    required this.subNilai,
    required this.labelBawah,
    required this.warnaKartu,
    this.onTap,
  });

  final String kodeAset;
  final String namaAset;
  final String kategoriLabel;
  final String nilaiUtama;
  final String subNilai;
  final String labelBawah;
  final Color warnaKartu;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return TekanEmpukDuo(
      onTap: onTap,
      anak: Container(
        padding: const EdgeInsets.fromLTRB(10, 10, 10, 9),
        decoration: BoxDecoration(
          color: warnaKartu,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: WarnaDuo.garisHitam, width: 2.3),
          boxShadow: const [
            BoxShadow(
              color: WarnaDuo.garisHitam,
              offset: Offset(0, 3.5),
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Kode ticker saham asli & kategori
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Flexible(
                  child: Text(
                    kodeAset,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 12.5,
                      fontWeight: FontWeight.w900,
                      letterSpacing: -0.2,
                      color: WarnaDuo.garisHitam,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 1),
            Text(
              namaAset,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 10,
                fontWeight: FontWeight.w800,
                color: WarnaDuo.garisHitam.withValues(alpha: 0.78),
              ),
            ),
            const SizedBox(height: 9),

            // Tengah kartu: Logo Resmi/Khas Saham & Lencana Persentase/Return
            Center(
              child: LogoSahamAset(
                kode: kodeAset,
                kategori: kategoriLabel,
                ukuran: 56,
              ),
            ),
            const SizedBox(height: 9),

            // Pill nilai utama putih ber-border hitam
            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 5),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: WarnaDuo.garisHitam, width: 1.9),
              ),
              child: Column(
                children: [
                  Text(
                    nilaiUtama,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontWeight: FontWeight.w900,
                      fontSize: 13.5,
                      color: WarnaDuo.garisHitam,
                      height: 1.05,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    subNilai,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontWeight: FontWeight.w800,
                      fontSize: 10,
                      color: WarnaDuo.abuGelap,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 6),

            // Kaki kartu: kategori singkat / info dividen
            Row(
              children: [
                Container(
                  width: 7,
                  height: 7,
                  decoration: const BoxDecoration(
                    color: WarnaDuo.garisHitam,
                    shape: BoxShape.circle,
                  ),
                ),
                const SizedBox(width: 4),
                Expanded(
                  child: Text(
                    labelBawah,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    textAlign: TextAlign.right,
                    style: const TextStyle(
                      fontSize: 9.8,
                      fontWeight: FontWeight.w900,
                      color: WarnaDuo.garisHitam,
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
