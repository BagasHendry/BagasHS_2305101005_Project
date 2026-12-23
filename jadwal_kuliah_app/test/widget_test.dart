
import 'package:flutter_test/flutter_test.dart';
import 'package:jadwal_kuliah_app/main.dart';

void main() {
  testWidgets('Tampilan awal SiJadwal', (tester) async {
    await tester.pumpWidget(const SiJadwalApp());

    expect(find.text('SiJadwal'), findsOneWidget);
    expect(find.text('Masuk'), findsOneWidget);
  });
}
