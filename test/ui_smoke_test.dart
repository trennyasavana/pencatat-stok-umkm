import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pencatat_stok_umkm/data/repositories/in_memory_stock_repository.dart';
import 'package:pencatat_stok_umkm/main.dart';

void main() {
  testWidgets('Alur UI tambah barang dan pindah tab berjalan mulus', (
    tester,
  ) async {
    await tester.pumpWidget(
      StokUmkmApp(repository: InMemoryStockRepository()),
    );
    await tester.pumpAndSettle();

    expect(find.text('Belum ada barang'), findsOneWidget);

    await tester.tap(find.byType(FloatingActionButton));
    await tester.pumpAndSettle();

    await tester.enterText(
      find.byKey(const ValueKey('product_name_field')),
      'Kopi Sachet',
    );
    await tester.enterText(
      find.byKey(const ValueKey('product_unit_field')),
      'pack',
    );
    await tester.enterText(
      find.byKey(const ValueKey('product_min_stock_field')),
      '5',
    );
    await tester.tap(find.byKey(const ValueKey('product_save_button')));
    await tester.pumpAndSettle();

    expect(find.text('Kopi Sachet'), findsOneWidget);

    await tester.tap(find.text('Riwayat'));
    await tester.pumpAndSettle();

    expect(find.text('Riwayat Mutasi'), findsOneWidget);
  });
}