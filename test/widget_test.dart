import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:air_quality_app/main.dart';

void main() {
  testWidgets('App tampil dengan judul dan ajakan mencari kota',
      (WidgetTester tester) async {
    // Penyimpanan palsu & kosong: tidak ada kota tersimpan, tidak ada panggilan API
    SharedPreferences.setMockInitialValues({});

    await tester.pumpWidget(const MyApp());
    // pumpAndSettle tidak dipakai: latar angin beranimasi tanpa henti
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));

    expect(find.text('Air Quality'), findsOneWidget);
    expect(find.textContaining('Cek udara'), findsOneWidget);
    expect(find.text('Makassar'), findsOneWidget); // chip kota populer
  });
}
