import 'package:cuaca_bmkg/main.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('Aplikasi Langit BMKG Indonesia berhasil dirender', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(const ProviderScope(child: CuacaBmkgApp()));
    await tester.pump();

    expect(find.text('BERANDA'), findsOneWidget);
    expect(find.text('GRAFIK'), findsOneWidget);
    expect(find.text('LOKASI'), findsOneWidget);
    expect(find.text('FAVORIT'), findsOneWidget);
    expect(find.text('SETELAN'), findsOneWidget);
  });
}
