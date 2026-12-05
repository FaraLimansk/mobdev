import 'package:flutter_test/flutter_test.dart';
import '../lib/calculator_engine.dart';

void main() {
  final engine = CalculatorEngine();
  test('respects precedence and parentheses', () {
    expect(engine.evaluate('12 + 5 × 3'), 27);
    expect(engine.evaluate('(12 + 5) × 3'), 51);
  });
  test('supports decimals and errors', () {
    expect(engine.evaluate('15.5 × 2'), 31);
    expect(() => engine.evaluate('2 / 0'), throwsA(isA<CalculationException>()));
    expect(() => engine.evaluate('(2 + 3'), throwsA(isA<CalculationException>()));
    expect(() => engine.evaluate('2 +'), throwsA(isA<CalculationException>()));
  });
}
