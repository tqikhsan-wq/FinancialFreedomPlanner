import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:financial_freedom_app/main.dart';
import 'package:financial_freedom_app/widgets/logo_aset_widget.dart';

void main() {
  testWidgets(
    'Navigasi Pinterest 3 kotak melayang, logo saham asli, & alur Duolingo berjalan mulus',
    (WidgetTester tester) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      await tester.pumpWidget(
        const FinancialFreedomApp(autoMuatEvaluasi: false),
      );
      await tester.pumpAndSettle();

      // Header logo lingkaran 'F' + 3 tombol navigasi kotak melayang ala Pinterest muncul
      expect(find.text('F'), findsOneWidget);
      expect(find.text('Financial Freedom Planner'), findsOneWidget);
      expect(find.text('Rencana'), findsOneWidget);
      expect(find.text('Hasil'), findsOneWidget);
      expect(find.text('Prediksi'), findsOneWidget);

      // Langkah 1/4 s.d. 4/4 berjalan mulus
      expect(find.text('1/4'), findsOneWidget);
      await tester.tap(find.text('Pemula (< Rp1 Jt)'));
      await tester.pumpAndSettle();
      expect(
        find.textContaining('Lama waktu menabung: 23 tahun'),
        findsOneWidget,
      );

      await Scrollable.ensureVisible(
        tester.element(find.text('LANJUT')),
        alignment: 0.5,
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text('LANJUT'));
      await tester.pumpAndSettle();
      expect(find.text('2/4'), findsOneWidget);

      await Scrollable.ensureVisible(
        tester.element(find.text('LANJUT')),
        alignment: 0.5,
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text('LANJUT'));
      await tester.pumpAndSettle();
      expect(find.text('3/4'), findsOneWidget);

      await Scrollable.ensureVisible(
        tester.element(find.text('LANJUT')),
        alignment: 0.5,
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text('LANJUT'));
      await tester.pumpAndSettle();
      expect(find.text('4/4'), findsOneWidget);
      expect(find.text('SI SEIMBANG'), findsOneWidget);

      // Ketuk tombol kotak melayang Hasil ala Pinterest
      await tester.tap(find.text('Hasil'));
      await tester.pumpAndSettle();
      expect(find.text('MULAI BUAT RENCANA'), findsOneWidget);
    },
  );

  testWidgets('Logo khas saham & instrumen asli tergambar tanpa error', (
    WidgetTester tester,
  ) async {
    const daftarKode = [
      'BBCA.JK',
      'BBRI.JK',
      'BMRI.JK',
      'BBNI.JK',
      'TLKM.JK',
      'ASII.JK',
      'UNVR.JK',
      'ICBP.JK',
      'ADRO.JK',
      'PTBA.JK',
      '^JKSE',
      'EMAS_IDR',
      'BTC-USD',
      '^GSPC',
      'TLT',
    ];
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Wrap(
            children: daftarKode
                .map((k) => LogoSahamAset(kode: k, ukuran: 48))
                .toList(),
          ),
        ),
      ),
    );
    expect(find.byType(LogoSahamAset), findsNWidgets(daftarKode.length));
  });
}
