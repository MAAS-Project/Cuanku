import 'package:cuanku/utils.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('format rupiah', () {
    expect(rp(12500), 'Rp 12.500');
    expect(rp(1000000), 'Rp 1.000.000');
    expect(rp(-750), '-Rp 750');
    expect(parseAmount('Rp 25.000'), 25000);
  });

  test('tambah bulan aman', () {
    expect(addMonths(DateTime(2026, 1, 31), 1), DateTime(2026, 2, 28));
  });
}
