import 'package:flutter_test/flutter_test.dart';
import 'package:stock_ease/data/models.dart';

void main() {
  test('Item low stock check', () {
    final i = Item(name: 'Sugar', minStock: 10, stock: 5);
    expect(i.isLow, true);
    expect(Item(name: 'Rice', minStock: 10, stock: 50).isLow, false);
  });
}
