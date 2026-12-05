import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'calculator_engine.dart';

void main() => runApp(const CalculatorApp());

class CalculatorApp extends StatelessWidget {
  const CalculatorApp({super.key});
  @override
  Widget build(BuildContext context) => MaterialApp(
        debugShowCheckedModeBanner: false,
        theme: ThemeData(colorSchemeSeed: Colors.indigo, useMaterial3: true),
        home: const CalculatorPage(),
      );
}

class CalculatorPage extends StatefulWidget {
  const CalculatorPage({super.key});
  @override
  State<CalculatorPage> createState() => _CalculatorPageState();
}

class _CalculatorPageState extends State<CalculatorPage> {
  static const _expressionKey = 'expression', _resultKey = 'result', _memoryKey = 'memory', _errorKey = 'error', _historyKey = 'history';
  final _engine = CalculatorEngine();
  String _expression = '', _result = '', _error = '';
  double _memory = 0;
  List<String> _history = [];

  @override
  void initState() { super.initState(); _restore(); }

  Future<void> _restore() async {
    final p = await SharedPreferences.getInstance();
    if (!mounted) return;
    setState(() {
      _expression = p.getString(_expressionKey) ?? '';
      _result = p.getString(_resultKey) ?? '';
      _memory = p.getDouble(_memoryKey) ?? 0;
      _error = p.getString(_errorKey) ?? '';
      _history = p.getStringList(_historyKey) ?? [];
    });
  }

  Future<void> _save() async {
    final p = await SharedPreferences.getInstance();
    await p.setString(_expressionKey, _expression); await p.setString(_resultKey, _result);
    await p.setDouble(_memoryKey, _memory); await p.setString(_errorKey, _error);
    await p.setStringList(_historyKey, _history);
  }

  void _input(String value) { setState(() { _expression += value; _error = ''; }); _save(); }
  void _clear() { setState(() { _expression = ''; _result = ''; _error = ''; }); _save(); }
  void _backspace() { if (_expression.isNotEmpty) { setState(() { _expression = _expression.substring(0, _expression.length - 1); _error = ''; }); _save(); } }
  void _calculate() {
    try {
      final value = _engine.evaluate(_expression);
      final formatted = formatNumber(value);
      setState(() { _result = formatted; _error = ''; _history = ['$_expression = $formatted', ..._history].take(10).toList(); });
    } on CalculationException catch (e) { setState(() { _error = e.message; _result = ''; }); }
    _save();
  }
  void _percent() {
    if (_expression.isEmpty) return;
    try { final value = _engine.evaluate(_expression) / 100; setState(() { _expression = formatNumber(value); _error = ''; }); _save(); }
    on CalculationException catch (e) { setState(() => _error = e.message); }
  }
  void _sign() { if (_expression.isNotEmpty) _input(_expression.startsWith('-(') ? _expression.substring(2, _expression.length - 1) : '-($_expression)'); }
  void _memoryAction(String action) {
    try {
      final value = _engine.evaluate(_expression.isEmpty ? (_result.isEmpty ? '0' : _result) : _expression);
      setState(() { if (action == 'add') _memory += value; if (action == 'sub') _memory -= value; if (action == 'recall') _expression = formatNumber(_memory); if (action == 'clear') _memory = 0; }); _save();
    } on CalculationException catch (e) { setState(() => _error = e.message); }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: const Text('Продвинутый калькулятор'), actions: [IconButton(onPressed: () => _showHistory(context), icon: const Icon(Icons.history))]),
        body: SafeArea(child: Column(children: [
          Expanded(flex: 2, child: Container(width: double.infinity, padding: const EdgeInsets.fromLTRB(20, 8, 20, 8), alignment: Alignment.bottomRight, child: Column(mainAxisAlignment: MainAxisAlignment.end, crossAxisAlignment: CrossAxisAlignment.end, children: [Text(_expression.isEmpty ? '0' : _expression, maxLines: 2, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 30)), if (_result.isNotEmpty) Text('= $_result', style: TextStyle(fontSize: 24, color: Theme.of(context).colorScheme.primary)), if (_error.isNotEmpty) Text(_error, textAlign: TextAlign.right, maxLines: 2, overflow: TextOverflow.ellipsis, style: const TextStyle(color: Colors.red, fontSize: 14))]))),
          Expanded(flex: 5, child: Column(children: [
            for (final keys in [['MC','MR','M−','M+'], ['C','⌫','%','±'], ['7','8','9','÷'], ['4','5','6','×'], ['1','2','3','−'], ['(', '0', '.', ')'], ['+','=']]) Expanded(child: _keyRow(keys)),
          ])),
        ])),
      );

  Widget _keyRow(List<String> keys) => Row(children: keys.map((key) => Expanded(child: Padding(padding: const EdgeInsets.all(2), child: FilledButton.tonal(style: FilledButton.styleFrom(minimumSize: Size.zero, padding: EdgeInsets.zero, tapTargetSize: MaterialTapTargetSize.shrinkWrap, visualDensity: VisualDensity.compact), onPressed: () { if (key == '=') return _calculate(); if (key == 'C') return _clear(); if (key == '⌫') return _backspace(); if (key == '%') return _percent(); if (key == '±') return _sign(); if (key == 'MC') return _memoryAction('clear'); if (key == 'MR') return _memoryAction('recall'); if (key == 'M+') return _memoryAction('add'); if (key == 'M−') return _memoryAction('sub'); _input(key); }, child: Text(key, style: const TextStyle(fontSize: 18)))))).toList());
  void _showHistory(BuildContext context) => showModalBottomSheet(context: context, builder: (_) => ListView(children: _history.isEmpty ? [const ListTile(title: Text('История пуста'))] : _history.map((item) => ListTile(title: Text(item), onTap: () { final expression = item.split(' = ').first; setState(() { _expression = expression; _error = ''; }); _save(); Navigator.pop(context); })).toList()));
}
