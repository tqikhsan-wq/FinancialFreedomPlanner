import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;

import 'local_engine_service.dart';

/// Layanan Hybrid (Server FastAPI + Mesin Mandiri Data Asli di HP):
/// 1. Mencoba menghubungi Server FastAPI (Render Cloud atau Wi-Fi Laptop) terlebih dahulu.
/// 2. Bila server belum dinyalakan / terhalang jaringan, OTOMATIS menjalankan perhitungan
///    memakai data asli 2010–2026 yang tertanam di HP sehingga tidak pernah gagal "Server Not Found".
class ApiService {
  ApiService({String? baseUrl})
    : baseUrl = rapikanUrlInput(baseUrl ?? deteksiUrlBawaan());

  static const String _urlDariBuild = String.fromEnvironment('API_URL');
  final LocalEngineService _mesinLokal = LocalEngineService();

  String baseUrl;
  bool memakaiMesinMandiri = false;

  static String deteksiUrlBawaan() {
    if (_urlDariBuild.trim().isNotEmpty) {
      return rapikanUrlInput(_urlDariBuild);
    }
    if (!kIsWeb && defaultTargetPlatform == TargetPlatform.android) {
      return 'http://10.0.2.2:8000';
    }
    return 'http://127.0.0.1:8000';
  }

  static String rapikanUrlInput(String input) {
    var teks = input.trim().replaceAll(RegExp(r'/+$'), '');
    if (teks.isEmpty) return deteksiUrlBawaan();

    if (!teks.startsWith('http://') && !teks.startsWith('https://')) {
      final isLokal =
          teks.startsWith('localhost') ||
          teks.startsWith('127.') ||
          teks.startsWith('10.') ||
          teks.startsWith('192.168.') ||
          teks.startsWith('172.');
      teks = '${isLokal ? 'http' : 'https'}://$teks';
    }
    return teks;
  }

  Duration get _durasiTimeout {
    final bersih = _bersihkanUrl(baseUrl);
    if (bersih.startsWith('https://')) {
      return const Duration(seconds: 75);
    }
    if (bersih.contains('10.0.2.2')) {
      return const Duration(seconds: 3);
    }
    return const Duration(seconds: 7);
  }

  /// Mengecek apakah server eksternal benar-benar aktif (tanpa fallback).
  Future<bool> cekServerEksternalAktif() async {
    try {
      final uri = Uri.parse('${_bersihkanUrl(baseUrl)}/');
      final resp = await http.get(uri).timeout(_durasiTimeout);
      if (resp.statusCode == 200) {
        memakaiMesinMandiri = false;
        return true;
      }
      return false;
    } catch (_) {
      return false;
    }
  }

  /// Mengambil evaluasi model ML dari server, atau otomatis dari data asli di HP jika server mati.
  Future<Map<String, dynamic>> ambilEvaluasi() async {
    final uri = Uri.parse('${_bersihkanUrl(baseUrl)}/evaluasi');
    try {
      final resp = await http.get(uri).timeout(_durasiTimeout);
      if (resp.statusCode == 200) {
        memakaiMesinMandiri = false;
        return jsonDecode(utf8.decode(resp.bodyBytes)) as Map<String, dynamic>;
      }
    } catch (_) {
      // Lanjut ke mesin mandiri berbasis data asli
    }
    memakaiMesinMandiri = true;
    return _mesinLokal.ambilEvaluasiLokal();
  }

  /// Menghitung rekomendasi dari server FastAPI, atau otomatis lewat mesin mandiri di HP bila server belum tersambung.
  Future<Map<String, dynamic>> hitungRekomendasi(
    Map<String, dynamic> payload,
  ) async {
    final uri = Uri.parse('${_bersihkanUrl(baseUrl)}/rekomendasi');
    try {
      final resp = await http
          .post(
            uri,
            headers: {'Content-Type': 'application/json'},
            body: jsonEncode(payload),
          )
          .timeout(_durasiTimeout);

      if (resp.statusCode == 200) {
        memakaiMesinMandiri = false;
        return jsonDecode(utf8.decode(resp.bodyBytes)) as Map<String, dynamic>;
      }
    } catch (_) {
      // Otomatis beralih ke mesin mandiri berbasis data asli 2010–2026
    }
    memakaiMesinMandiri = true;
    return _mesinLokal.hitungRekomendasiLokal(payload);
  }

  String _bersihkanUrl(String url) => rapikanUrlInput(url);
}
