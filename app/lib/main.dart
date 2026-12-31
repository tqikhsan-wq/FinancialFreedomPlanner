import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'screens/tab_hasil.dart';
import 'screens/tab_prediksi_ml.dart';
import 'screens/tab_rencana.dart';
import 'services/api_service.dart';
import 'utils/format_rupiah.dart';
import 'widgets/duolingo_widgets.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  // Mode Full-Screen Edge-to-Edge di HP Android agar layar penuh dari ujung ke ujung
  SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
  SystemChrome.setSystemUIOverlayStyle(
    const SystemUiOverlayStyle(
      statusBarColor: Colors.transparent,
      statusBarIconBrightness: Brightness.dark,
      systemNavigationBarColor: Colors.transparent,
      systemNavigationBarIconBrightness: Brightness.dark,
    ),
  );
  runApp(const FinancialFreedomApp());
}

/// Aplikasi utama Financial Freedom Planner:
/// - Header logo lingkaran 'F' + 3 tombol navigasi kotak melayang (floating squares) khas Pinterest
/// - Alur form Rencana bertahap yang mudah ala Duolingo + karakter ekspresif
/// - Kartu saham & instrumen asli lengkap dengan logo sahamnya masing-masing.
class FinancialFreedomApp extends StatelessWidget {
  const FinancialFreedomApp({
    super.key,
    this.apiService,
    this.autoMuatEvaluasi = true,
  });

  final ApiService? apiService;
  final bool autoMuatEvaluasi;

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Financial Freedom Planner',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        useMaterial3: true,
        brightness: Brightness.light,
        colorScheme: ColorScheme.fromSeed(
          seedColor: WarnaDuo.hijau,
          primary: WarnaDuo.hijauBawah,
          secondary: WarnaDuo.biru,
          brightness: Brightness.light,
        ),
        scaffoldBackgroundColor: WarnaDuo.kanvasPutih,
      ),
      home: HalamanUtama(
        apiService: apiService,
        autoMuatEvaluasi: autoMuatEvaluasi,
      ),
    );
  }
}

class HalamanUtama extends StatefulWidget {
  const HalamanUtama({
    super.key,
    this.apiService,
    this.autoMuatEvaluasi = true,
  });

  final ApiService? apiService;
  final bool autoMuatEvaluasi;

  @override
  State<HalamanUtama> createState() => _HalamanUtamaState();
}

class _HalamanUtamaState extends State<HalamanUtama> {
  late final ApiService _api;
  final _setoranController = TextEditingController(text: '2.000.000');
  final _serverUrlController = TextEditingController();
  final _rencanaKey = GlobalKey<TabRencanaState>();

  int _tabAktif = 0;
  bool _memuatRekomendasi = false;
  bool _memuatEvaluasi = false;

  Map<String, dynamic>? _payloadTerakhir;
  Map<String, dynamic>? _hasilRekomendasi;
  Map<String, dynamic>? _hasilEvaluasi;
  String? _errorEvaluasi;

  @override
  void initState() {
    super.initState();
    _api = widget.apiService ?? ApiService();
    if (widget.autoMuatEvaluasi) {
      _muatEvaluasi();
    }
  }

  @override
  void dispose() {
    _setoranController.dispose();
    _serverUrlController.dispose();
    super.dispose();
  }

  Future<void> _muatEvaluasi() async {
    setState(() {
      _memuatEvaluasi = true;
      _errorEvaluasi = null;
    });
    try {
      final data = await _api.ambilEvaluasi();
      if (!mounted) return;
      setState(() {
        _hasilEvaluasi = data;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _errorEvaluasi = e.toString().replaceFirst('Exception: ', '');
      });
    } finally {
      if (mounted) {
        setState(() => _memuatEvaluasi = false);
      }
    }
  }

  Future<void> _hitungRekomendasi(Map<String, dynamic> payload) async {
    setState(() {
      _memuatRekomendasi = true;
      _payloadTerakhir = payload;
    });

    try {
      final hasil = await _api.hitungRekomendasi(payload);
      if (!mounted) return;
      setState(() {
        _hasilRekomendasi = hasil;
        _tabAktif = 1; // Otomatis buka tab Hasil
      });
    } catch (e) {
      if (!mounted) return;
      final pesan = e.toString().replaceFirst('Exception: ', '');
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(pesan),
          backgroundColor: WarnaDuo.merahBawah,
          behavior: SnackBarBehavior.floating,
          duration: const Duration(seconds: 5),
        ),
      );
    } finally {
      if (mounted) {
        setState(() => _memuatRekomendasi = false);
      }
    }
  }

  Future<void> _terapkanSaranSetoran(num setoranBaru) async {
    if (_payloadTerakhir == null) return;
    _setoranController.text =
        formatRupiah(setoranBaru).replaceFirst('Rp', '');
    final payloadBaru = Map<String, dynamic>.from(_payloadTerakhir!)
      ..['setoran_bulanan'] = setoranBaru;
    await _hitungRekomendasi(payloadBaru);
  }

  void _bukaMenuContohCepat() {
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: WarnaDuo.kanvasPutih,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      builder: (ctx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(18, 14, 18, 22),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Center(
                child: Container(
                  width: 44,
                  height: 5,
                  margin: const EdgeInsets.only(bottom: 14),
                  decoration: BoxDecoration(
                    color: WarnaDuo.garisHitam.withValues(alpha: 0.22),
                    borderRadius: BorderRadius.circular(6),
                  ),
                ),
              ),
              const Text(
                'Pilih Contoh Kasus Cepat (+)',
                style: TextStyle(
                  color: WarnaDuo.garisHitam,
                  fontWeight: FontWeight.w900,
                  fontSize: 18,
                ),
              ),
              const SizedBox(height: 4),
              const Text(
                'Ketuk satu kartu untuk langsung mengisi angka otomatis:',
                style: TextStyle(
                  color: WarnaDuo.abuGelap,
                  fontSize: 12.5,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: 12),
              _ItemSheetContohDuo(
                judul: 'Pemula (< Rp1 Juta / bln)',
                subjudul:
                    'Gaji Rp4,2 jt • Nabung Rp500 rb/bln • Fokus naikkan income',
                warna: WarnaDuo.kuning,
                monster: JenisMonster.greenBeans,
                onTap: () {
                  Navigator.pop(ctx);
                  setState(() => _tabAktif = 0);
                  _rencanaKey.currentState?.isiContohPemula();
                },
              ),
              const SizedBox(height: 10),
              _ItemSheetContohDuo(
                judul: 'Target Rp1 Miliar (15 Tahun)',
                subjudul: 'Umur 25 → 40 • Gaji Rp8 jt • Nabung Rp2 jt/bln',
                warna: WarnaDuo.biru,
                monster: JenisMonster.crimsonGhost,
                onTap: () {
                  Navigator.pop(ctx);
                  setState(() => _tabAktif = 0);
                  _rencanaKey.currentState?.isiContohSatuMiliar();
                },
              ),
              const SizedBox(height: 10),
              _ItemSheetContohDuo(
                judul: 'Hidup dari Penghasilan Pasif',
                subjudul: 'Umur 28 → 48 • Target uang bulanan Rp5 jt/bln (25×)',
                warna: WarnaDuo.hijauMuda,
                monster: JenisMonster.frogFiveEyes,
                onTap: () {
                  Navigator.pop(ctx);
                  setState(() => _tabAktif = 0);
                  _rencanaKey.currentState?.isiContohPasif();
                },
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _bukaDialogServer() async {
    _serverUrlController.text = _api.baseUrl;
    final statusTeks = _api.memakaiMesinMandiri
        ? 'Mode Aktif: Mesin Mandiri di HP (100% Data Asli 2010–2026, jalan lancar walau tanpa server)'
        : 'Mode Aktif: Tersambung ke Server (${_api.baseUrl})';

    final urlBaru = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: Colors.white,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(24),
          side: const BorderSide(color: WarnaDuo.garisHitam, width: 2.5),
        ),
        title: const Text(
          'Koneksi Server & Mode Mandiri',
          style: TextStyle(
            fontWeight: FontWeight.w900,
            fontSize: 17,
            color: WarnaDuo.garisHitam,
          ),
        ),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: _api.memakaiMesinMandiri
                      ? WarnaDuo.biruMuda
                      : WarnaDuo.hijauMuda,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: WarnaDuo.garisHitam, width: 1.8),
                ),
                child: Text(
                  statusTeks,
                  style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w800,
                    color: WarnaDuo.garisHitam,
                  ),
                ),
              ),
              const SizedBox(height: 10),
              const Text(
                'Opsional — sambungkan ke server FastAPI eksternal:\n'
                '• Wi-Fi Laptop: pastikan HP & Laptop satu Wi-Fi, pakai IP Wi-Fi aktif\n'
                '• Cloud Render: tempel link https:// yang sudah Live',
                style: TextStyle(
                  fontSize: 12,
                  height: 1.4,
                  fontWeight: FontWeight.w600,
                  color: WarnaDuo.abuGelap,
                ),
              ),
              const SizedBox(height: 10),
              Wrap(
                spacing: 6,
                runSpacing: 6,
                children: [
                  ActionChip(
                    label: const Text(
                      'IP Laptop (10.140.138.147)',
                      style: TextStyle(
                        fontSize: 11.2,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    onPressed: () {
                      _serverUrlController.text = 'http://10.140.138.147:8000';
                    },
                  ),
                  ActionChip(
                    label: const Text(
                      'Wi-Fi (192.168...)',
                      style: TextStyle(
                        fontSize: 11.2,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    onPressed: () {
                      _serverUrlController.text = 'http://192.168.';
                    },
                  ),
                  ActionChip(
                    label: const Text(
                      'Cloud Render',
                      style: TextStyle(
                        fontSize: 11.2,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    onPressed: () {
                      _serverUrlController.text = 'https://';
                    },
                  ),
                ],
              ),
              const SizedBox(height: 12),
              TextField(
                controller: _serverUrlController,
                keyboardType: TextInputType.url,
                style: const TextStyle(
                  fontWeight: FontWeight.w800,
                  fontSize: 13.5,
                ),
                decoration: InputDecoration(
                  labelText: 'Alamat Server (Opsional)',
                  hintText: 'http://10.140.138.147:8000',
                  isDense: true,
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(14),
                    borderSide: const BorderSide(
                      color: WarnaDuo.garisHitam,
                      width: 2.0,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text(
              'Tutup',
              style: TextStyle(
                fontWeight: FontWeight.w800,
                color: WarnaDuo.abuGelap,
              ),
            ),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: const Color(0xFFE60023),
              foregroundColor: Colors.white,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(14),
              ),
            ),
            onPressed: () =>
                Navigator.pop(ctx, _serverUrlController.text.trim()),
            child: const Text(
              'Hubungkan',
              style: TextStyle(fontWeight: FontWeight.w900),
            ),
          ),
        ],
      ),
    );

    if (urlBaru != null && urlBaru.isNotEmpty) {
      final rapi = ApiService.rapikanUrlInput(urlBaru);
      setState(() => _api.baseUrl = rapi);
      final serverHidup = await _api.cekServerEksternalAktif();
      await _muatEvaluasi();
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            serverHidup
                ? 'Tersambung langsung ke Server ($rapi)!'
                : 'Server $rapi belum terjangkau. Otomatis memakai Mesin Mandiri Data Asli di HP!',
          ),
          backgroundColor: serverHidup
              ? WarnaDuo.hijauBawah
              : WarnaDuo.biruBawah,
          behavior: SnackBarBehavior.floating,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final onlineLangsung = !_api.memakaiMesinMandiri && _hasilEvaluasi != null;
    final warnaIndikator = onlineLangsung
        ? const Color(0xFF22C55E)
        : const Color(0xFF38BDF8);
    final keyboardTerbuka = MediaQuery.viewInsetsOf(context).bottom > 0;

    final daftarHalaman = [
      TabRencana(
        key: _rencanaKey,
        sedangMemuat: _memuatRekomendasi,
        onHitung: _hitungRekomendasi,
        setoranControllerEksternal: _setoranController,
      ),
      TabHasil(
        hasil: _hasilRekomendasi,
        sedangMemuat: _memuatRekomendasi,
        onKeRencana: () => setState(() => _tabAktif = 0),
        onTerapkanSaranSetoran: _terapkanSaranSetoran,
      ),
      TabPrediksiMl(
        evaluasi: _hasilEvaluasi,
        sedangMemuat: _memuatEvaluasi,
        errorEvaluasi: _errorEvaluasi,
        onMuatUlang: _muatEvaluasi,
      ),
    ];

    return Scaffold(
      backgroundColor: WarnaDuo.kanvasPutih,
      body: Stack(
        fit: StackFit.expand,
        children: [
          // KANVAS FULL-SCREEN 100% LAYAR
          Column(
            children: [
              // HEADER LOGO LINGKARAN 'F' + TOMBOL '+' & CHAT/SERVER ALA PINTEREST KEMARIN
              SafeArea(
                bottom: false,
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(14, 8, 10, 4),
                  child: Row(
                    children: [
                      // Badge lingkaran logo 'F' miring ikonik ala Pinterest
                      Container(
                        width: 33,
                        height: 33,
                        alignment: Alignment.center,
                        decoration: const BoxDecoration(
                          color: Color(0xFFE60023),
                          shape: BoxShape.circle,
                          boxShadow: [
                            BoxShadow(
                              color: WarnaDuo.garisHitam,
                              offset: Offset(0, 2),
                            ),
                          ],
                        ),
                        child: const Text(
                          'F',
                          style: TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.w900,
                            fontSize: 19,
                            fontStyle: FontStyle.italic,
                            height: 1.0,
                          ),
                        ),
                      ),
                      const SizedBox(width: 10),
                      const Expanded(
                        child: Text(
                          'Financial Freedom Planner',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            color: WarnaDuo.garisHitam,
                            fontWeight: FontWeight.w900,
                            fontSize: 18,
                            letterSpacing: -0.5,
                          ),
                        ),
                      ),
                      // Tombol '+' Contoh Cepat berbentuk kotak berwarna kuning cerah
                      TekanEmpukDuo(
                        onTap: _bukaMenuContohCepat,
                        jarakTekan: 2.0,
                        anak: Tooltip(
                          message: 'Contoh Cepat (+)',
                          child: Container(
                            width: 38,
                            height: 38,
                            decoration: BoxDecoration(
                              color: WarnaDuo.kuning,
                              borderRadius: BorderRadius.circular(13),
                              border: Border.all(
                                color: WarnaDuo.garisHitam,
                                width: 2.0,
                              ),
                              boxShadow: const [
                                BoxShadow(
                                  color: WarnaDuo.garisHitam,
                                  offset: Offset(0, 2.5),
                                ),
                              ],
                            ),
                            child: const Icon(
                              Icons.add_rounded,
                              color: WarnaDuo.garisHitam,
                              size: 24,
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      // Tombol Koneksi Server / Mandiri berbentuk kotak berwarna hijau/biru cerah
                      TekanEmpukDuo(
                        onTap: _bukaDialogServer,
                        jarakTekan: 2.0,
                        anak: Tooltip(
                          message: 'Koneksi Server / Mode Mandiri',
                          child: Stack(
                            clipBehavior: Clip.none,
                            children: [
                              Container(
                                width: 38,
                                height: 38,
                                decoration: BoxDecoration(
                                  color: onlineLangsung
                                      ? WarnaDuo.hijauMuda
                                      : WarnaDuo.biruMuda,
                                  borderRadius: BorderRadius.circular(13),
                                  border: Border.all(
                                    color: WarnaDuo.garisHitam,
                                    width: 2.0,
                                  ),
                                  boxShadow: const [
                                    BoxShadow(
                                      color: WarnaDuo.garisHitam,
                                      offset: Offset(0, 2.5),
                                    ),
                                  ],
                                ),
                                child: const Icon(
                                  Icons.chat_bubble_outline_rounded,
                                  color: WarnaDuo.garisHitam,
                                  size: 19,
                                ),
                              ),
                              Positioned(
                                right: -2,
                                top: -2,
                                child: Container(
                                  width: 11,
                                  height: 11,
                                  decoration: BoxDecoration(
                                    color: warnaIndikator,
                                    shape: BoxShape.circle,
                                    border: Border.all(
                                      color: WarnaDuo.garisHitam,
                                      width: 1.5,
                                    ),
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              Expanded(
                child: IndexedStack(
                  index: _tabAktif,
                  children: daftarHalaman,
                ),
              ),
            ],
          ),

          // 3 TOMBOL NAVIGASI KOTAK MELAYANG ALA PINTEREST YANG BERWARNA CERAH!
          if (!keyboardTerbuka)
            Positioned(
              left: 0,
              right: 0,
              bottom: 0,
              child: SafeArea(
                top: false,
                child: Padding(
                  padding: const EdgeInsets.only(bottom: 12),
                  child: Center(
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        _TombolNavPinterest(
                          ikon: Icons.home_filled,
                          ikonPasif: Icons.home_outlined,
                          label: 'Rencana',
                          warnaAktif: WarnaDuo.hijau,
                          warnaPasif: WarnaDuo.hijauMuda,
                          warnaBayanganAktif: WarnaDuo.hijauBawah,
                          aktif: _tabAktif == 0,
                          onTap: () => setState(() => _tabAktif = 0),
                        ),
                        const SizedBox(width: 12),
                        _TombolNavPinterest(
                          ikon: Icons.search_rounded,
                          ikonPasif: Icons.search_rounded,
                          label: 'Hasil',
                          warnaAktif: WarnaDuo.kuning,
                          warnaPasif: WarnaDuo.kuningMuda,
                          warnaBayanganAktif: WarnaDuo.kuningBawah,
                          aktif: _tabAktif == 1,
                          adaNotif: _hasilRekomendasi != null && _tabAktif != 1,
                          onTap: () => setState(() => _tabAktif = 1),
                        ),
                        const SizedBox(width: 12),
                        _TombolNavPinterest(
                          ikon: Icons.person_rounded,
                          ikonPasif: Icons.person_outline_rounded,
                          label: 'Prediksi',
                          warnaAktif: WarnaDuo.biru,
                          warnaPasif: WarnaDuo.biruMuda,
                          warnaBayanganAktif: WarnaDuo.biruBawah,
                          aktif: _tabAktif == 2,
                          onTap: () {
                            setState(() => _tabAktif = 2);
                            if (_hasilEvaluasi == null && !_memuatEvaluasi) {
                              _muatEvaluasi();
                            }
                          },
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

/// Tombol navigasi kotak membulat melayang (Floating Rounded Square) ala Pinterest
/// dengan warna pop-art cerah (Hijau, Kuning, Biru), garis tepi hitam tegas, & efek timbul 3D.
class _TombolNavPinterest extends StatelessWidget {
  const _TombolNavPinterest({
    required this.ikon,
    required this.ikonPasif,
    required this.label,
    required this.warnaAktif,
    required this.warnaPasif,
    required this.warnaBayanganAktif,
    required this.aktif,
    required this.onTap,
    this.adaNotif = false,
  });

  final IconData ikon;
  final IconData ikonPasif;
  final String label;
  final Color warnaAktif;
  final Color warnaPasif;
  final Color warnaBayanganAktif;
  final bool aktif;
  final VoidCallback onTap;
  final bool adaNotif;

  @override
  Widget build(BuildContext context) {
    return TekanEmpukDuo(
      onTap: onTap,
      jarakTekan: 3.0,
      anak: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        curve: Curves.easeOutBack,
        transform: Matrix4.translationValues(0, aktif ? -4 : 0, 0),
        width: 72,
        height: 58,
        decoration: BoxDecoration(
          color: aktif ? warnaAktif : warnaPasif,
          borderRadius: BorderRadius.circular(19),
          border: Border.all(
            color: WarnaDuo.garisHitam,
            width: aktif ? 2.5 : 2.0,
          ),
          boxShadow: [
            BoxShadow(
              color: WarnaDuo.garisHitam,
              offset: Offset(0, aktif ? 4.5 : 2.8),
            ),
          ],
        ),
        child: Stack(
          alignment: Alignment.center,
          children: [
            // Kilau kecil putih di atas saat tab sedang aktif
            if (aktif)
              Positioned(
                top: 4,
                child: Container(
                  width: 20,
                  height: 3,
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.65),
                    borderRadius: BorderRadius.circular(4),
                  ),
                ),
              ),
            Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(
                  aktif ? ikon : ikonPasif,
                  color: WarnaDuo.garisHitam,
                  size: aktif ? 24 : 22,
                ),
                const SizedBox(height: 1),
                Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: WarnaDuo.garisHitam,
                    fontSize: 10,
                    fontWeight: aktif ? FontWeight.w900 : FontWeight.w800,
                  ),
                ),
              ],
            ),
            if (adaNotif)
              Positioned(
                top: 7,
                right: 12,
                child: Container(
                  width: 9.5,
                  height: 9.5,
                  decoration: BoxDecoration(
                    color: WarnaDuo.merah,
                    shape: BoxShape.circle,
                    border: Border.all(color: WarnaDuo.garisHitam, width: 1.4),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _ItemSheetContohDuo extends StatelessWidget {
  const _ItemSheetContohDuo({
    required this.judul,
    required this.subjudul,
    required this.warna,
    required this.monster,
    required this.onTap,
  });

  final String judul;
  final String subjudul;
  final Color warna;
  final JenisMonster monster;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return KartuDuo(
      onTap: onTap,
      warna: warna,
      padding: const EdgeInsets.all(12),
      tinggiBayangan: 3.5,
      anak: Row(
        children: [
          KarakterMonsterKoleksi(jenis: monster, ukuran: 52),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  judul,
                  style: const TextStyle(
                    color: WarnaDuo.garisHitam,
                    fontWeight: FontWeight.w900,
                    fontSize: 14.5,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  subjudul,
                  style: const TextStyle(
                    color: WarnaDuo.garisHitam,
                    fontWeight: FontWeight.w700,
                    fontSize: 11.8,
                  ),
                ),
              ],
            ),
          ),
          const Icon(
            Icons.chevron_right_rounded,
            color: WarnaDuo.garisHitam,
          ),
        ],
      ),
    );
  }
}
