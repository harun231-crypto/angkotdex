import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:angkot_medan/main.dart';

void main() {
  testWidgets('App smoke test', (WidgetTester tester) async {
    await tester.pumpWidget(const AngkotMedanApp());

    // Cek apakah komponen utama muncul
    expect(find.text('Angkot Medan'), findsOneWidget);
    expect(find.text('Naik angkot berapa?'), findsOneWidget);
  });
}