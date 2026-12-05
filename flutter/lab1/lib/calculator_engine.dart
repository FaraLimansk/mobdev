class CalculationException implements Exception {
  final String message;
  CalculationException(this.message);
  @override
  String toString() => message;
}

/// Recursive-descent parser: expression -> term -> unary -> primary.
/// Keeps arithmetic independent from the Flutter UI and handles precedence.
class CalculatorEngine {
  late String _input;
  int _position = 0;

  double evaluate(String expression) {
    final normalized = expression
        .replaceAll('×', '*')
        .replaceAll('÷', '/')
        .replaceAll(',', '.')
        .replaceAll(' ', '');
    if (normalized.isEmpty) throw CalculationException('Введите выражение');
    _input = normalized;
    _position = 0;
    final value = _parseExpression();
    if (_position != _input.length) {
      throw CalculationException('Недопустимый символ в выражении');
    }
    if (!value.isFinite) throw CalculationException('Результат не определён');
    return value;
  }

  double _parseExpression() {
    var value = _parseTerm();
    while (_match('+') || _match('-')) {
      final operation = _input[_position - 1];
      final right = _parseTerm();
      value = operation == '+' ? value + right : value - right;
    }
    return value;
  }

  double _parseTerm() {
    var value = _parseUnary();
    while (_match('*') || _match('/')) {
      final operation = _input[_position - 1];
      final right = _parseUnary();
      if (operation == '/' && right == 0) {
        throw CalculationException('Деление на ноль');
      }
      value = operation == '*' ? value * right : value / right;
    }
    return value;
  }

  double _parseUnary() {
    if (_match('+')) return _parseUnary();
    if (_match('-')) return -_parseUnary();
    return _parsePrimary();
  }

  double _parsePrimary() {
    if (_match('(')) {
      final value = _parseExpression();
      if (!_match(')')) throw CalculationException('Не хватает закрывающей скобки');
      return value;
    }
    final start = _position;
    var dots = 0;
    while (_position < _input.length &&
        (RegExp(r'[0-9.]').hasMatch(_input[_position]))) {
      if (_input[_position] == '.') dots++;
      _position++;
    }
    if (start == _position) {
      if (_position < _input.length && _input[_position] == ')') {
        throw CalculationException('Лишняя закрывающая скобка');
      }
      throw CalculationException('Ожидалось число');
    }
    if (dots > 1) throw CalculationException('В числе несколько точек');
    final value = double.tryParse(_input.substring(start, _position));
    if (value == null) throw CalculationException('Некорректное число');
    return value;
  }

  bool _match(String character) {
    if (_position < _input.length && _input[_position] == character) {
      _position++;
      return true;
    }
    return false;
  }
}

String formatNumber(double value) {
  if (value == value.roundToDouble()) return value.toInt().toString();
  return value.toStringAsFixed(10).replaceFirst(RegExp(r'0+$'), '').replaceFirst(RegExp(r'\.$'), '');
}
