import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:air_quality_app/main.dart';

void main() {
  testWidgets('App tampil dengan judul dan ajakan mencari kota',
      (WidgetTester tester) async {
    // Penyimpanan palsu & kosong: tidak ada kota tersimpan, tidak ada panggilan API
    SharedPreferences.setMockInitialValues({});

    await tester.pumpWidget(const MyApp());
    await tester.pumpAndSettle();

    expect(find.text('Air Quality App'), findsOneWidget);
    expect(find.text('Cari kota untuk melihat kualitas udara'), findsOneWidget);
  });
}
