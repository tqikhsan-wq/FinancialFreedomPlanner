import 'dart:math' as math;

import 'package:flutter/material.dart';

/// Palet warna cerah pop-art sesuai poster karakter referensi & Duolingo.
class WarnaDuo {
  static const Color kanvasPutih = Color(0xFFFDFDFD);
  static const Color latarLembut = Color(0xFFF4F6F9);
  static const Color putih = Color(0xFFFFFFFF);
  static const Color garisHitam = Color(0xFF141416);
  static const Color bingkaiLuar = Color(0xFF0F0F12);
  static const Color abuGaris = Color(0xFFE4E4E7);
  static const Color abuGelap = Color(0xFF3F3F46);

  // Hijau Segar Duolingo
  static const Color hijau = Color(0xFF58CC02);
  static const Color hijauBawah = Color(0xFF46A302);
  static const Color hijauMuda = Color(0xFFD7FFB8);

  // Biru Langit Poster Karakter
  static const Color biru = Color(0xFF23A8F2);
  static const Color biruBawah = Color(0xFF1582C2);
  static const Color biruMuda = Color(0xFFDDF4FF);

  // Kuning Cerah Poster Karakter
  static const Color kuning = Color(0xFFFFE119);
  static const Color kuningBawah = Color(0xFFD9B800);
  static const Color kuningMuda = Color(0xFFFFF9C4);

  // Merah Coral Poster Karakter
  static const Color merah = Color(0xFFFF4B4B);
  static const Color merahBawah = Color(0xFFD92626);
  static const Color merahMuda = Color(0xFFFFE0E0);

  // Abu Poster Koleksi
  static const Color abuKartu = Color(0xFFC8C8CE);
}

/// 6 Karakter Monster Ekspresif yang diadaptasi dari gaya karakter pada gambar referensi:
/// tidak kaku, punya pose dinamis, sepatu/tanduk/telinga/antena unik!
enum JenisMonster {
  crimsonGhost, // Monster merah 3 mata + 2 antena mata + mahkota (kartu biru)
  greenBeans, // Monster kacang hijau 3 tumpuk melangkah pakai sepatu putih (kartu kuning)
  redBunny, // Kelinci merah bermahkota miring & alis tebal lucu (kartu abu)
  cyclopsHorn, // Monster hitam mata satu besar & bertanduk melengkung (kartu putih)
  blueFourHands, // Monster biru 4 tangan melambai ceria & sepatu sneaker (kartu merah)
  frogFiveEyes, // Monster katak hijau 5 mata berjejer & senyum lebar (kartu biru/hijau)
}

/// Alias kompatibilitas mood ke karakter monster unik agar tiap suasana tampil beda.
enum MoodMaskot { ceria, aman, seimbang, berani, pintar }

JenisMonster monsterDariMood(MoodMaskot mood) {
  switch (mood) {
    case MoodMaskot.ceria:
      return JenisMonster.greenBeans;
    case MoodMaskot.aman:
      return JenisMonster.frogFiveEyes;
    case MoodMaskot.seimbang:
      return JenisMonster.crimsonGhost;
    case MoodMaskot.berani:
      return JenisMonster.blueFourHands;
    case MoodMaskot.pintar:
      return JenisMonster.cyclopsHorn;
  }
}

/// Pembungkus interaktif yang membuat kartu & tombol membal empuk (tidak kaku!) saat disentuh.
class TekanEmpukDuo extends StatefulWidget {
  const TekanEmpukDuo({
    super.key,
    required this.anak,
    this.onTap,
    this.jarakTekan = 3.5,
  });

  final Widget anak;
  final VoidCallback? onTap;
  final double jarakTekan;

  @override
  State<TekanEmpukDuo> createState() => _TekanEmpukDuoState();
}

class _TekanEmpukDuoState extends State<TekanEmpukDuo> {
  bool _ditekan = false;

  @override
  Widget build(BuildContext context) {
    if (widget.onTap == null) return widget.anak;
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTapDown: (_) => setState(() => _ditekan = true),
      onTapUp: (_) => setState(() => _ditekan = false),
      onTapCancel: () => setState(() => _ditekan = false),
      onTap: widget.onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 110),
        curve: Curves.easeOutBack,
        transform: Matrix4.translationValues(
          0,
          _ditekan ? widget.jarakTekan : 0,
          0,
        ),
        child: widget.anak,
      ),
    );
  }
}

/// Tombol 3D empuk khas Duolingo yang membal saat ditekan.
class TombolDuo extends StatelessWidget {
  const TombolDuo({
    super.key,
    required this.teks,
    required this.onTap,
    this.warna = WarnaDuo.hijau,
    this.warnaBawah = WarnaDuo.hijauBawah,
    this.warnaTeks = Colors.white,
    this.ikon,
    this.penuh = true,
    this.padat = false,
    this.memuat = false,
  });

  final String teks;
  final VoidCallback? onTap;
  final Color warna;
  final Color warnaBawah;
  final Color warnaTeks;
  final IconData? ikon;
  final bool penuh;
  final bool padat;
  final bool memuat;

  @override
  Widget build(BuildContext context) {
    final aktif = onTap != null && !memuat;
    final isi = Container(
      padding: EdgeInsets.symmetric(
        vertical: padat ? 11 : 15,
        horizontal: padat ? 16 : 22,
      ),
      decoration: BoxDecoration(
        color: aktif ? warna : const Color(0xFFE5E5E5),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: WarnaDuo.garisHitam, width: 2.3),
        boxShadow: [
          BoxShadow(
            color: aktif ? warnaBawah : const Color(0xFFC4C4C4),
            offset: const Offset(0, 4.5),
          ),
        ],
      ),
      child: Row(
        mainAxisSize: penuh ? MainAxisSize.max : MainAxisSize.min,
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          if (memuat) ...[
            SizedBox(
              width: 18,
              height: 18,
              child: CircularProgressIndicator(
                strokeWidth: 2.4,
                color: warnaTeks,
              ),
            ),
            const SizedBox(width: 10),
          ] else if (ikon != null) ...[
            Icon(ikon, color: aktif ? warnaTeks : WarnaDuo.abuGelap, size: 21),
            const SizedBox(width: 8),
          ],
          Flexible(
            child: Text(
              teks,
              textAlign: TextAlign.center,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                color: aktif ? warnaTeks : const Color(0xFF9CA3AF),
                fontWeight: FontWeight.w900,
                fontSize: padat ? 13.5 : 15.5,
                letterSpacing: 0.4,
              ),
            ),
          ),
        ],
      ),
    );

    final dibungkus = penuh ? SizedBox(width: double.infinity, child: isi) : isi;
    return TekanEmpukDuo(
      onTap: aktif ? onTap : null,
      anak: dibungkus,
    );
  }
}

/// Kartu ber-outline hitam luwes dengan sudut membulat lembut (22px) dan efek tekan empuk.
class KartuDuo extends StatelessWidget {
  const KartuDuo({
    super.key,
    required this.anak,
    this.warna = WarnaDuo.putih,
    this.warnaBayangan = WarnaDuo.garisHitam,
    this.padding = const EdgeInsets.all(16),
    this.tebalGaris = 2.3,
    this.tinggiBayangan = 4.0,
    this.radius = 22.0,
    this.onTap,
  });

  final Widget anak;
  final Color warna;
  final Color warnaBayangan;
  final EdgeInsetsGeometry padding;
  final double tebalGaris;
  final double tinggiBayangan;
  final double radius;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final box = Container(
      width: double.infinity,
      padding: padding,
      decoration: BoxDecoration(
        color: warna,
        borderRadius: BorderRadius.circular(radius),
        border: Border.all(color: WarnaDuo.garisHitam, width: tebalGaris),
        boxShadow: [
          BoxShadow(
            color: warnaBayangan,
            offset: Offset(0, tinggiBayangan),
          ),
        ],
      ),
      child: anak,
    );
    return TekanEmpukDuo(onTap: onTap, anak: box);
  }
}

/// Progress bar bulat berkilau khas pelajaran Duolingo (lentur dengan animasi lebar halus).
class BarProgresDuo extends StatelessWidget {
  const BarProgresDuo({
    super.key,
    required this.langkahSekarang,
    required this.totalLangkah,
    this.onKembali,
  });

  final int langkahSekarang;
  final int totalLangkah;
  final VoidCallback? onKembali;

  @override
  Widget build(BuildContext context) {
    final rasio = (langkahSekarang / totalLangkah).clamp(0.0, 1.0);
    return Row(
      children: [
        if (onKembali != null) ...[
          TekanEmpukDuo(
            onTap: onKembali,
            jarakTekan: 2,
            anak: Container(
              width: 38,
              height: 38,
              decoration: BoxDecoration(
                color: Colors.white,
                shape: BoxShape.circle,
                border: Border.all(color: WarnaDuo.garisHitam, width: 2.1),
                boxShadow: const [
                  BoxShadow(color: WarnaDuo.garisHitam, offset: Offset(0, 2)),
                ],
              ),
              child: const Icon(
                Icons.arrow_back_rounded,
                color: WarnaDuo.garisHitam,
                size: 20,
              ),
            ),
          ),
          const SizedBox(width: 10),
        ],
        Expanded(
          child: Container(
            height: 18,
            decoration: BoxDecoration(
              color: const Color(0xFFE5E7EB),
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: WarnaDuo.garisHitam, width: 2.1),
            ),
            child: LayoutBuilder(
              builder: (ctx, constraints) {
                return Align(
                  alignment: Alignment.centerLeft,
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 280),
                    curve: Curves.easeOutBack,
                    width: constraints.maxWidth * rasio,
                    decoration: BoxDecoration(
                      color: WarnaDuo.hijau,
                      borderRadius: BorderRadius.circular(16),
                    ),
                    alignment: Alignment.topCenter,
                    child: Container(
                      margin: const EdgeInsets.fromLTRB(8, 2.5, 8, 0),
                      height: 3.5,
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: 0.48),
                        borderRadius: BorderRadius.circular(4),
                      ),
                    ),
                  ),
                );
              },
            ),
          ),
        ),
        const SizedBox(width: 10),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
          decoration: BoxDecoration(
            color: WarnaDuo.kuning,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: WarnaDuo.garisHitam, width: 2.0),
          ),
          child: Text(
            '$langkahSekarang/$totalLangkah',
            style: const TextStyle(
              fontWeight: FontWeight.w900,
              fontSize: 12,
              color: WarnaDuo.garisHitam,
            ),
          ),
        ),
      ],
    );
  }
}

/// Maskot panggung ekspresif dengan balon obrolan organik (tidak kaku!) + animasi pop lembut.
class MaskotBicaraDuo extends StatelessWidget {
  const MaskotBicaraDuo({
    super.key,
    required this.pesan,
    this.subPesan,
    this.mood = MoodMaskot.ceria,
    this.monster,
    this.warnaBalon = Colors.white,
    this.ukuranMonster = 84,
  });

  final String pesan;
  final String? subPesan;
  final MoodMaskot mood;
  final JenisMonster? monster;
  final Color warnaBalon;
  final double ukuranMonster;

  @override
  Widget build(BuildContext context) {
    final jenis = monster ?? monsterDariMood(mood);
    return TweenAnimationBuilder<double>(
      key: ValueKey('$jenis-$pesan'),
      tween: Tween(begin: 0.92, end: 1.0),
      duration: const Duration(milliseconds: 260),
      curve: Curves.easeOutBack,
      builder: (context, skala, child) => Transform.scale(
        scale: skala,
        child: child,
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          KarakterMonsterKoleksi(jenis: jenis, ukuran: ukuranMonster),
          const SizedBox(width: 10),
          Expanded(
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 15, vertical: 13),
              decoration: BoxDecoration(
                color: warnaBalon,
                borderRadius: const BorderRadius.only(
                  topLeft: Radius.circular(22),
                  topRight: Radius.circular(22),
                  bottomRight: Radius.circular(22),
                  bottomLeft: Radius.circular(6),
                ),
                border: Border.all(color: WarnaDuo.garisHitam, width: 2.2),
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
                  Text(
                    pesan,
                    style: const TextStyle(
                      fontWeight: FontWeight.w900,
                      fontSize: 14.5,
                      color: WarnaDuo.garisHitam,
                      height: 1.28,
                    ),
                  ),
                  if (subPesan != null) ...[
                    const SizedBox(height: 4),
                    Text(
                      subPesan!,
                      style: const TextStyle(
                        fontSize: 12.2,
                        fontWeight: FontWeight.w600,
                        color: WarnaDuo.abuGelap,
                        height: 1.35,
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Kartu Poster Koleksi Otentik bergaya "BIGD MONSTER FRIENDS":
/// - Teks poster bertumpuk tebal di kiri atas sebagai latar
/// - Karakter monster besar & hidup berdiri di tengah (sedikit menumpuk di depan judul agar tidak kaku!)
/// - Pill nilai kontras tinggi + baris kaki kartu dengan ikon mata oval khas poster referensi.
class KartuPosterKoleksi extends StatelessWidget {
  const KartuPosterKoleksi({
    super.key,
    required this.kategoriAtas,
    required this.judulUtama,
    required this.nilaiTengah,
    required this.subNilai,
    required this.labelBawah,
    required this.warnaKartu,
    this.mood = MoodMaskot.ceria,
    this.monster,
    this.onTap,
  });

  final String kategoriAtas;
  final String judulUtama;
  final String nilaiTengah;
  final String subNilai;
  final String labelBawah;
  final Color warnaKartu;
  final MoodMaskot mood;
  final JenisMonster? monster;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final jenis = monster ?? monsterDariMood(mood);
    return TekanEmpukDuo(
      onTap: onTap,
      anak: Container(
        padding: const EdgeInsets.fromLTRB(9, 9, 9, 9),
        decoration: BoxDecoration(
          color: warnaKartu,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: WarnaDuo.garisHitam, width: 2.4),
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
            // Bagian Poster: Judul tebal di kiri atas + Karakter Monster besar menumpuk organik di tengah
            SizedBox(
              height: 118,
              child: Stack(
                clipBehavior: Clip.none,
                children: [
                  // Judul Poster Bertumpuk ala "BIGD MONSTER FRIENDS"
                  Positioned(
                    left: 0,
                    top: 0,
                    right: 0,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          kategoriAtas.toUpperCase(),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontSize: 8.8,
                            fontWeight: FontWeight.w900,
                            letterSpacing: 0.2,
                            color: WarnaDuo.garisHitam,
                            height: 1.05,
                          ),
                        ),
                        Text(
                          judulUtama.toUpperCase(),
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontSize: 13.2,
                            fontWeight: FontWeight.w900,
                            letterSpacing: -0.4,
                            color: WarnaDuo.garisHitam,
                            height: 1.06,
                          ),
                        ),
                      ],
                    ),
                  ),

                  // Karakter Monster Ekspresif Besar di Tengah Poster
                  Positioned(
                    left: 0,
                    right: 0,
                    bottom: 2,
                    child: Center(
                      child: KarakterMonsterKoleksi(
                        jenis: jenis,
                        ukuran: 78,
                      ),
                    ),
                  ),

                  // Lencana Angka Miring / Mengambang di Kanan Bawah Karakter
                  Positioned(
                    right: -2,
                    bottom: 0,
                    child: Transform.rotate(
                      angle: -0.05,
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 7,
                          vertical: 3.5,
                        ),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(11),
                          border: Border.all(
                            color: WarnaDuo.garisHitam,
                            width: 1.9,
                          ),
                          boxShadow: const [
                            BoxShadow(
                              color: WarnaDuo.garisHitam,
                              offset: Offset(0, 2),
                            ),
                          ],
                        ),
                        child: Text(
                          nilaiTengah,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontWeight: FontWeight.w900,
                            fontSize: 11.5,
                            color: WarnaDuo.garisHitam,
                            height: 1.05,
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 5),

            // Sub-nilai ringkas (misal Rp500 rb/bln atau Sinyal Naik)
            Text(
              subNilai,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                fontWeight: FontWeight.w900,
                fontSize: 11.2,
                color: WarnaDuo.garisHitam,
              ),
            ),
            const SizedBox(height: 5),

            // Baris kaki poster dengan ikon mata oval hitam khas BIGD MONSTER FRIENDS
            Row(
              children: [
                Container(
                  width: 18,
                  height: 11,
                  decoration: BoxDecoration(
                    color: WarnaDuo.garisHitam,
                    borderRadius: BorderRadius.circular(10),
                  ),
                  alignment: Alignment.center,
                  child: Container(
                    width: 6,
                    height: 6,
                    decoration: const BoxDecoration(
                      color: Colors.white,
                      shape: BoxShape.circle,
                    ),
                    alignment: Alignment.center,
                    child: Container(
                      width: 2.6,
                      height: 2.6,
                      decoration: const BoxDecoration(
                        color: WarnaDuo.garisHitam,
                        shape: BoxShape.circle,
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 5),
                Expanded(
                  child: Text(
                    labelBawah,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    textAlign: TextAlign.right,
                    style: const TextStyle(
                      fontSize: 9.8,
                      fontWeight: FontWeight.w800,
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

/// Widget kompatibilitas lama yang otomatis memetakan mood ke 6 karakter baru.
class KarakterMonsterDuo extends StatelessWidget {
  const KarakterMonsterDuo({
    super.key,
    this.mood = MoodMaskot.ceria,
    this.monster,
    this.ukuran = 68,
  });

  final MoodMaskot mood;
  final JenisMonster? monster;
  final double ukuran;

  @override
  Widget build(BuildContext context) {
    return KarakterMonsterKoleksi(
      jenis: monster ?? monsterDariMood(mood),
      ukuran: ukuran,
    );
  }
}

/// Widget utama penggambar 6 Karakter Monster unik bergaya ilustrasi buku koleksi.
class KarakterMonsterKoleksi extends StatelessWidget {
  const KarakterMonsterKoleksi({
    super.key,
    required this.jenis,
    this.ukuran = 80,
  });

  final JenisMonster jenis;
  final double ukuran;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: ukuran,
      height: ukuran,
      child: CustomPaint(
        painter: _MonsterFriendsPainter(jenis),
      ),
    );
  }
}

class _MonsterFriendsPainter extends CustomPainter {
  _MonsterFriendsPainter(this.jenis);

  final JenisMonster jenis;

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    final garis = Paint()
      ..color = WarnaDuo.garisHitam
      ..style = PaintingStyle.stroke
      ..strokeWidth = (math.min(w, h) * 0.034).clamp(1.8, 3.0)
      ..strokeJoin = StrokeJoin.round
      ..strokeCap = StrokeCap.round;

    // Bayangan pijakan hitam oval di bawah karakter (khas kartu referensi)
    canvas.drawOval(
      Rect.fromCenter(
        center: Offset(w * 0.5, h * 0.92),
        width: w * 0.56,
        height: h * 0.09,
      ),
      Paint()..color = WarnaDuo.garisHitam,
    );

    // Kilau bintang kecil 4-sudut khas poster
    _gambarBintangKecil(canvas, Offset(w * 0.86, h * 0.18), w * 0.055);

    switch (jenis) {
      case JenisMonster.crimsonGhost:
        _gambarCrimsonGhost(canvas, w, h, garis);
      case JenisMonster.greenBeans:
        _gambarGreenBeans(canvas, w, h, garis);
      case JenisMonster.redBunny:
        _gambarRedBunny(canvas, w, h, garis);
      case JenisMonster.cyclopsHorn:
        _gambarCyclopsHorn(canvas, w, h, garis);
      case JenisMonster.blueFourHands:
        _gambarBlueFourHands(canvas, w, h, garis);
      case JenisMonster.frogFiveEyes:
        _gambarFrogFiveEyes(canvas, w, h, garis);
    }
  }

  void _gambarBintangKecil(Canvas canvas, Offset c, double r) {
    final path = Path()
      ..moveTo(c.dx, c.dy - r)
      ..quadraticBezierTo(c.dx, c.dy, c.dx + r, c.dy)
      ..quadraticBezierTo(c.dx, c.dy, c.dx, c.dy + r)
      ..quadraticBezierTo(c.dx, c.dy, c.dx - r, c.dy)
      ..quadraticBezierTo(c.dx, c.dy, c.dx, c.dy - r)
      ..close();
    canvas.drawPath(path, Paint()..color = WarnaDuo.kuning);
    canvas.drawPath(
      path,
      Paint()
        ..color = WarnaDuo.garisHitam
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.3,
    );
  }

  void _gambarMataBulat(
    Canvas canvas,
    Offset pusat,
    double radius,
    Paint garis, {
    Offset arahPupil = const Offset(0.8, 0),
  }) {
    canvas.drawCircle(pusat, radius, Paint()..color = Colors.white);
    canvas.drawCircle(pusat, radius, garis);
    canvas.drawCircle(
      pusat + arahPupil,
      radius * 0.44,
      Paint()..color = WarnaDuo.garisHitam,
    );
  }

  void _gambarMahkotaMiring(
    Canvas canvas,
    Offset pusat,
    double lebar,
    double tinggi,
    double sudut,
    Paint garis,
  ) {
    canvas.save();
    canvas.translate(pusat.dx, pusat.dy);
    canvas.rotate(sudut);
    final p = Path()
      ..moveTo(-lebar * 0.45, 0)
      ..lineTo(-lebar * 0.54, -tinggi)
      ..lineTo(-lebar * 0.18, -tinggi * 0.55)
      ..lineTo(0, -tinggi * 1.1)
      ..lineTo(lebar * 0.18, -tinggi * 0.55)
      ..lineTo(lebar * 0.54, -tinggi)
      ..lineTo(lebar * 0.45, 0)
      ..close();
    canvas.drawPath(p, Paint()..color = WarnaDuo.kuning);
    canvas.drawPath(p, garis);
    canvas.restore();
  }

  /// 1. Crimson Eyes Ghost: Monster merah bulat, 3 mata tengah, 2 tangkai mata antena, mahkota & sepatu kuning.
  void _gambarCrimsonGhost(Canvas canvas, double w, double h, Paint garis) {
    final merah = Paint()..color = WarnaDuo.merah;
    final kuning = Paint()..color = WarnaDuo.kuning;

    // Kaki & sepatu boot kuning
    for (final dx in [-w * 0.11, w * 0.11]) {
      final tungkai = Rect.fromCenter(
        center: Offset(w * 0.5 + dx, h * 0.78),
        width: w * 0.10,
        height: h * 0.18,
      );
      canvas.drawRect(tungkai, merah);
      canvas.drawRect(tungkai, garis);

      final sepatu = RRect.fromRectAndRadius(
        Rect.fromCenter(
          center: Offset(w * 0.5 + dx * 1.15, h * 0.88),
          width: w * 0.16,
          height: h * 0.08,
        ),
        const Radius.circular(6),
      );
      canvas.drawRRect(sepatu, kuning);
      canvas.drawRRect(sepatu, garis);
    }

    // Lengan hitam melengkung lucu
    final lenganKiri = Path()
      ..moveTo(w * 0.25, h * 0.52)
      ..quadraticBezierTo(w * 0.12, h * 0.60, w * 0.18, h * 0.72);
    final lenganKanan = Path()
      ..moveTo(w * 0.75, h * 0.52)
      ..quadraticBezierTo(w * 0.88, h * 0.60, w * 0.82, h * 0.72);
    final catLengan = Paint()
      ..color = WarnaDuo.garisHitam
      ..style = PaintingStyle.stroke
      ..strokeWidth = w * 0.065
      ..strokeCap = StrokeCap.round;
    canvas.drawPath(lenganKiri, catLengan);
    canvas.drawPath(lenganKanan, catLengan);

    // Tangkai mata antena kiri & kanan atas
    for (final arah in [-1.0, 1.0]) {
      final pangkal = Offset(w * 0.5 + arah * w * 0.18, h * 0.33);
      final ujung = Offset(w * 0.5 + arah * w * 0.28, h * 0.22);
      canvas.drawLine(pangkal, ujung, garis);
      _gambarMataBulat(canvas, ujung, w * 0.055, garis);
    }

    // Mahkota emas di puncak kepala
    _gambarMahkotaMiring(
      canvas,
      Offset(w * 0.5, h * 0.27),
      w * 0.26,
      h * 0.12,
      0.0,
      garis,
    );

    // Badan bulat merah besar
    final c = Offset(w * 0.5, h * 0.51);
    final r = w * 0.27;
    canvas.drawCircle(c, r, merah);
    canvas.drawCircle(c, r, garis);

    // 3 Mata berjejer horizontal di tengah wajah
    for (final dx in [-r * 0.52, 0.0, r * 0.52]) {
      _gambarMataBulat(canvas, Offset(c.dx + dx, c.dy - r * 0.12), r * 0.21, garis);
    }

    // Senyum mungil & rona pipi
    canvas.drawArc(
      Rect.fromCenter(
        center: Offset(c.dx, c.dy + r * 0.32),
        width: r * 0.42,
        height: r * 0.26,
      ),
      0.2,
      math.pi - 0.4,
      false,
      garis,
    );
  }

  /// 2. Three Green Beans: Monster kacang hijau 3 bulatan bertumpuk sedang melangkah santai pakai sneaker putih.
  void _gambarGreenBeans(Canvas canvas, double w, double h, Paint garis) {
    final hijau = Paint()..color = const Color(0xFF4ADE80);
    final putih = Paint()..color = Colors.white;

    // Kaki melangkah dinamis + sepatu sneaker putih
    final sepatuBelakang = RRect.fromRectAndRadius(
      Rect.fromCenter(
        center: Offset(w * 0.60, h * 0.85),
        width: w * 0.17,
        height: h * 0.10,
      ),
      const Radius.circular(7),
    );
    canvas.drawRRect(sepatuBelakang, putih);
    canvas.drawRRect(sepatuBelakang, garis);

    final sepatuDepan = RRect.fromRectAndRadius(
      Rect.fromCenter(
        center: Offset(w * 0.40, h * 0.88),
        width: w * 0.19,
        height: h * 0.09,
      ),
      const Radius.circular(7),
    );
    canvas.drawRRect(sepatuDepan, putih);
    canvas.drawRRect(sepatuDepan, garis);

    // 3 Bulatan kacang bertumpuk organik agak condong ke depan
    final b3 = Offset(w * 0.48, h * 0.68);
    final b2 = Offset(w * 0.46, h * 0.49);
    final b1 = Offset(w * 0.51, h * 0.30);

    canvas.drawCircle(b3, w * 0.16, hijau);
    canvas.drawCircle(b3, w * 0.16, garis);
    canvas.drawCircle(b2, w * 0.15, hijau);
    canvas.drawCircle(b2, w * 0.15, garis);
    canvas.drawCircle(b1, w * 0.16, hijau);
    canvas.drawCircle(b1, w * 0.16, garis);

    // Jambul ungu lucu di kepala
    final jambul = Path()
      ..moveTo(b1.dx - w * 0.04, b1.dy - w * 0.15)
      ..quadraticBezierTo(b1.dx, b1.dy - w * 0.27, b1.dx + w * 0.10, b1.dy - w * 0.20)
      ..quadraticBezierTo(b1.dx + w * 0.05, b1.dy - w * 0.14, b1.dx + w * 0.03, b1.dy - w * 0.14)
      ..close();
    canvas.drawPath(jambul, Paint()..color = const Color(0xFFA855F7));
    canvas.drawPath(jambul, garis);

    // Mata unik di tiap segmen kacang (persis gaya Three Green Beans!)
    _gambarMataBulat(
      canvas,
      Offset(b1.dx - w * 0.05, b1.dy - w * 0.02),
      w * 0.058,
      garis,
      arahPupil: const Offset(-1, 0),
    );
    _gambarMataBulat(
      canvas,
      Offset(b2.dx - w * 0.06, b2.dy),
      w * 0.052,
      garis,
      arahPupil: const Offset(-1, 0),
    );
    _gambarMataBulat(
      canvas,
      Offset(b3.dx - w * 0.04, b3.dy + w * 0.01),
      w * 0.048,
      garis,
      arahPupil: const Offset(-1, 0),
    );

    // Mulut senyum di kacang bawah
    canvas.drawArc(
      Rect.fromCenter(
        center: Offset(b1.dx + w * 0.04, b1.dy + w * 0.05),
        width: w * 0.11,
        height: h * 0.07,
      ),
      0.1,
      math.pi - 0.2,
      false,
      garis,
    );
  }

  /// 3. Red Bunny: Kelinci merah gembul dengan telinga panjang terkulai, mahkota miring, & paruh kuning ekspresif.
  void _gambarRedBunny(Canvas canvas, double w, double h, Paint garis) {
    final merah = Paint()..color = const Color(0xFFF43F5E);
    final putih = Paint()..color = Colors.white;

    // Telinga panjang melengkung
    final telingaKiri = RRect.fromRectAndRadius(
      Rect.fromCenter(
        center: Offset(w * 0.40, h * 0.24),
        width: w * 0.13,
        height: h * 0.26,
      ),
      const Radius.circular(14),
    );
    final telingaKanan = RRect.fromRectAndRadius(
      Rect.fromCenter(
        center: Offset(w * 0.54, h * 0.25),
        width: w * 0.13,
        height: h * 0.24,
      ),
      const Radius.circular(14),
    );
    canvas.drawRRect(telingaKiri, merah);
    canvas.drawRRect(telingaKiri, garis);
    canvas.drawRRect(telingaKanan, merah);
    canvas.drawRRect(telingaKanan, garis);

    // Mahkota miring di samping kanan kepala
    _gambarMahkotaMiring(
      canvas,
      Offset(w * 0.66, h * 0.34),
      w * 0.22,
      h * 0.10,
      0.45,
      garis,
    );

    // Ekor bulat putih di kanan bawah
    canvas.drawCircle(Offset(w * 0.72, h * 0.72), w * 0.075, putih);
    canvas.drawCircle(Offset(w * 0.72, h * 0.72), w * 0.075, garis);

    // Badan + kepala menyatu gembul
    final badan = RRect.fromRectAndRadius(
      Rect.fromCenter(
        center: Offset(w * 0.49, h * 0.58),
        width: w * 0.44,
        height: h * 0.52,
      ),
      Radius.circular(w * 0.22),
    );
    canvas.drawRRect(badan, merah);
    canvas.drawRRect(badan, garis);

    // Sepatu putih di bawah
    final kaki = RRect.fromRectAndRadius(
      Rect.fromCenter(
        center: Offset(w * 0.46, h * 0.86),
        width: w * 0.26,
        height: h * 0.09,
      ),
      const Radius.circular(8),
    );
    canvas.drawRRect(kaki, putih);
    canvas.drawRRect(kaki, garis);

    // 2 Mata besar + alis tebal keren
    _gambarMataBulat(canvas, Offset(w * 0.39, h * 0.48), w * 0.068, garis);
    _gambarMataBulat(canvas, Offset(w * 0.52, h * 0.48), w * 0.068, garis);
    canvas.drawLine(
      Offset(w * 0.32, h * 0.41),
      Offset(w * 0.60, h * 0.42),
      Paint()
        ..color = WarnaDuo.garisHitam
        ..strokeWidth = w * 0.045
        ..strokeCap = StrokeCap.round,
    );

    // Bibir/paruh kuning bulat lucu
    final paruh = RRect.fromRectAndRadius(
      Rect.fromCenter(
        center: Offset(w * 0.43, h * 0.59),
        width: w * 0.17,
        height: h * 0.08,
      ),
      const Radius.circular(8),
    );
    canvas.drawRRect(paruh, Paint()..color = WarnaDuo.kuning);
    canvas.drawRRect(paruh, garis);
  }

  /// 4. Cyclops Horn ("Mr. Eyes"): Monster arang bertanduk melengkung dengan 1 mata raksasa tajam & sepatu putih.
  void _gambarCyclopsHorn(Canvas canvas, double w, double h, Paint garis) {
    final gelap = Paint()..color = const Color(0xFF27272A);
    final putih = Paint()..color = Colors.white;

    // Tanduk melengkung kiri & kanan
    for (final arah in [-1.0, 1.0]) {
      final tanduk = Path()
        ..moveTo(w * 0.5 + arah * w * 0.18, h * 0.36)
        ..quadraticBezierTo(
          w * 0.5 + arah * w * 0.36,
          h * 0.28,
          w * 0.5 + arah * w * 0.27,
          h * 0.16,
        )
        ..quadraticBezierTo(
          w * 0.5 + arah * w * 0.22,
          h * 0.26,
          w * 0.5 + arah * w * 0.10,
          h * 0.33,
        )
        ..close();
      canvas.drawPath(tanduk, gelap);
      canvas.drawPath(tanduk, garis);
    }

    // Kaki belang & sepatu putih
    for (final dx in [-w * 0.10, w * 0.10]) {
      final kaki = Rect.fromCenter(
        center: Offset(w * 0.5 + dx, h * 0.77),
        width: w * 0.09,
        height: h * 0.18,
      );
      canvas.drawRect(kaki, putih);
      canvas.drawRect(kaki, garis);

      final sepatu = RRect.fromRectAndRadius(
        Rect.fromCenter(
          center: Offset(w * 0.5 + dx, h * 0.87),
          width: w * 0.15,
          height: h * 0.08,
        ),
        const Radius.circular(6),
      );
      canvas.drawRRect(sepatu, putih);
      canvas.drawRRect(sepatu, garis);
    }

    // Badan kubah lebar
    final badan = RRect.fromRectAndRadius(
      Rect.fromCenter(
        center: Offset(w * 0.5, h * 0.51),
        width: w * 0.54,
        height: h * 0.38,
      ),
      Radius.circular(w * 0.24),
    );
    canvas.drawRRect(badan, gelap);
    canvas.drawRRect(badan, garis);

    // 1 Mata Siklop Raksasa di tengah
    final pusatMata = Offset(w * 0.5, h * 0.50);
    canvas.drawCircle(pusatMata, w * 0.13, putih);
    canvas.drawCircle(pusatMata, w * 0.13, garis);
    canvas.drawCircle(pusatMata, w * 0.058, Paint()..color = WarnaDuo.garisHitam);
    canvas.drawCircle(
      pusatMata.translate(w * 0.02, -w * 0.02),
      w * 0.018,
      putih,
    );

    // Anting emas kecil
    canvas.drawCircle(
      Offset(w * 0.65, h * 0.65),
      w * 0.026,
      Paint()..color = WarnaDuo.kuning,
    );
  }

  /// 5. Four-Hands Bluestar: Monster biru ekspresif dengan 4 tangan melambai ke atas & sneaker putih besar.
  void _gambarBlueFourHands(Canvas canvas, double w, double h, Paint garis) {
    final biru = Paint()..color = WarnaDuo.biru;
    final putih = Paint()..color = Colors.white;

    // 4 Lengan melambai enerjik (2 atas seperti antena tangan, 2 samping)
    final catBiruTebal = Paint()
      ..color = WarnaDuo.garisHitam
      ..style = PaintingStyle.stroke
      ..strokeWidth = w * 0.085
      ..strokeCap = StrokeCap.round;
    final catIsiBiru = Paint()
      ..color = WarnaDuo.biru
      ..style = PaintingStyle.stroke
      ..strokeWidth = w * 0.05
      ..strokeCap = StrokeCap.round;

    final daftarLengan = [
      Path()
        ..moveTo(w * 0.35, h * 0.38)
        ..quadraticBezierTo(w * 0.24, h * 0.20, w * 0.34, h * 0.16),
      Path()
        ..moveTo(w * 0.65, h * 0.38)
        ..quadraticBezierTo(w * 0.78, h * 0.20, w * 0.68, h * 0.16),
      Path()
        ..moveTo(w * 0.28, h * 0.56)
        ..quadraticBezierTo(w * 0.12, h * 0.50, w * 0.16, h * 0.40),
      Path()
        ..moveTo(w * 0.72, h * 0.56)
        ..quadraticBezierTo(w * 0.88, h * 0.52, w * 0.84, h * 0.64),
    ];

    for (final p in daftarLengan) {
      canvas.drawPath(p, catBiruTebal);
      canvas.drawPath(p, catIsiBiru);
    }

    // Sepatu sneaker putih tebal
    for (final dx in [-w * 0.11, w * 0.11]) {
      final sneaker = RRect.fromRectAndRadius(
        Rect.fromCenter(
          center: Offset(w * 0.5 + dx, h * 0.86),
          width: w * 0.19,
          height: h * 0.10,
        ),
        const Radius.circular(8),
      );
      canvas.drawRRect(sneaker, putih);
      canvas.drawRRect(sneaker, garis);
    }

    // Badan biru organik membulat
    final badan = RRect.fromRectAndRadius(
      Rect.fromCenter(
        center: Offset(w * 0.5, h * 0.56),
        width: w * 0.46,
        height: h * 0.44,
      ),
      Radius.circular(w * 0.19),
    );
    canvas.drawRRect(badan, biru);
    canvas.drawRRect(badan, garis);

    // Mata santai percaya diri + seringai lucu
    _gambarMataBulat(canvas, Offset(w * 0.43, h * 0.50), w * 0.056, garis);
    _gambarMataBulat(canvas, Offset(w * 0.56, h * 0.50), w * 0.056, garis);
    canvas.drawArc(
      Rect.fromCenter(
        center: Offset(w * 0.51, h * 0.61),
        width: w * 0.18,
        height: h * 0.07,
      ),
      0.1,
      math.pi * 0.8,
      false,
      garis,
    );
  }

  /// 6. Five-Eyes Frog Strange: Monster katak hijau lebar dengan 5 mata berjejer di atas & bibir senyum coral lebar.
  void _gambarFrogFiveEyes(Canvas canvas, double w, double h, Paint garis) {
    final hijau = Paint()..color = const Color(0xFF22C55E);
    final putih = Paint()..color = Colors.white;

    // 3 Kaki pilar putih lucu di bawah
    for (final dx in [-w * 0.13, 0.0, w * 0.13]) {
      final kaki = RRect.fromRectAndRadius(
        Rect.fromCenter(
          center: Offset(w * 0.5 + dx, h * 0.79),
          width: w * 0.11,
          height: h * 0.22,
        ),
        const Radius.circular(6),
      );
      canvas.drawRRect(kaki, putih);
      canvas.drawRRect(kaki, garis);
    }

    // Kepala katak oval lebar
    final kepala = Rect.fromCenter(
      center: Offset(w * 0.5, h * 0.53),
      width: w * 0.68,
      height: h * 0.32,
    );
    canvas.drawOval(kepala, hijau);
    canvas.drawOval(kepala, garis);

    // Bibir senyum merah muda/coral lebar khas Five-Eyes Frog
    final bibir = RRect.fromRectAndRadius(
      Rect.fromCenter(
        center: Offset(w * 0.5, h * 0.56),
        width: w * 0.56,
        height: h * 0.12,
      ),
      const Radius.circular(14),
    );
    canvas.drawRRect(bibir, Paint()..color = const Color(0xFFFB7185));
    canvas.drawRRect(bibir, garis);
    canvas.drawLine(
      Offset(w * 0.26, h * 0.56),
      Offset(w * 0.74, h * 0.56),
      garis,
    );

    // 5 Mata berjejer rapi di puncak kepala
    for (var i = 0; i < 5; i++) {
      final dx = (i - 2) * (w * 0.105);
      _gambarMataBulat(
        canvas,
        Offset(w * 0.5 + dx, h * 0.37),
        w * 0.052,
        garis,
      );
    }
  }

  @override
  bool shouldRepaint(covariant _MonsterFriendsPainter oldDelegate) =>
      oldDelegate.jenis != jenis;
}
