import 'package:flutter/material.dart';
import '../models/expense.dart';
import '../services/db_service.dart';
import '../services/prefs_service.dart';
import '../widgets/expense_form.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  final _db = DbService();
  final _prefs = PrefsService();

  List<Expense> _expenses = [];
  String _currency = 'R\$';
  double _dailyLimit = 0;
  double _todayTotal = 0;

  @override
  void initState() {
    super.initState();
    _loadAll();
  }

  Future<void> _loadAll() async {
    final prefsCurrency = await _prefs.getCurrency();
    final prefsLimit = await _prefs.getDailyLimit();
    final items = await _db.listExpenses();

    // calcula total do dia
    final today = DateTime.now();
    final day = DateTime(today.year, today.month, today.day);
    double sum = 0;
    for (final e in items) {
      final d = DateTime(e.date.year, e.date.month, e.date.day);
      if (d == day) sum += e.value;
    }

    setState(() {
      _currency = prefsCurrency;
      _dailyLimit = prefsLimit;
      _expenses = items;
      _todayTotal = sum;
    });
  }

  Future<void> _addExpense() async {
    final created = await showModalBottomSheet<Expense?>(
      context: context,
      isScrollControlled: true,
      builder: (_) => const ExpenseForm(),
    );
    if (created != null) {
      try {
        await _db.insertExpense(created);
        await _loadAll();
        if (!mounted) return;
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(const SnackBar(content: Text('Despesa adicionada!')));
      } catch (e) {
        if (!mounted) return;
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text('Falha ao salvar: $e')));
      }
    }
  }

  Future<void> _deleteExpense(Expense e) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('Excluir despesa'),
        content: Text('Deseja realmente excluir "${e.description}"?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancelar'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Excluir', style: TextStyle(color: Colors.red)),
          ),
        ],
      ),
    );

    if (confirm == true) {
      await _db.deleteExpense(e.id!);
      await _loadAll();
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('Despesa excluída!')));
    }
  }

  String _formatValue(double v) => '$_currency ${v.toStringAsFixed(2)}';

  @override
  Widget build(BuildContext context) {
    final overLimit = _dailyLimit > 0 && _todayTotal > _dailyLimit;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Gastos de Viagem (offline)'),
        actions: [
          IconButton(
            tooltip: 'Configurações',
            onPressed: () async {
              await Navigator.pushNamed(context, '/settings');
              await _loadAll(); // recarrega prefs e totais
            },
            icon: const Icon(Icons.settings),
          ),
        ],
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(12.0),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Moeda padrão',
                      style: TextStyle(fontWeight: FontWeight.w600),
                    ),
                    Text(_currency),
                  ],
                ),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    const Text(
                      'Limite diário',
                      style: TextStyle(fontWeight: FontWeight.w600),
                    ),
                    Text(
                      _dailyLimit > 0
                          ? _formatValue(_dailyLimit)
                          : 'Sem limite',
                    ),
                  ],
                ),
              ],
            ),
          ),
          if (_dailyLimit > 0)
            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
              margin: const EdgeInsets.only(left: 12, right: 12, bottom: 6),
              decoration: BoxDecoration(
                color: overLimit
                    ? Colors.red.withOpacity(0.15)
                    : Colors.green.withOpacity(0.12),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Text(
                'Hoje: ${_formatValue(_todayTotal)}'
                ' / Limite: ${_formatValue(_dailyLimit)}'
                '${overLimit ? ' — Limite EXCEDIDO' : ''}',
                style: TextStyle(
                  fontWeight: FontWeight.w600,
                  color: overLimit ? Colors.red[800] : Colors.green[800],
                ),
              ),
            ),
          const Divider(height: 0),
          Expanded(
            child: _expenses.isEmpty
                ? const Center(
                    child: Text('Nenhuma despesa. Toque no + para adicionar.'),
                  )
                : ListView.builder(
                    itemCount: _expenses.length,
                    itemBuilder: (_, i) {
                      final e = _expenses[i];
                      final dateStr = DateTime(
                        e.date.year,
                        e.date.month,
                        e.date.day,
                      ).toLocal().toString().split(' ').first;
                      return ListTile(
                        title: Text(e.description),
                        subtitle: Text(dateStr),
                        trailing: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(_formatValue(e.value)),
                            IconButton(
                              icon: const Icon(Icons.delete, color: Colors.red),
                              tooltip: 'Excluir',
                              onPressed: () => _deleteExpense(e),
                            ),
                          ],
                        ),
                      );
                    },
                  ),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: _addExpense,
        child: const Icon(Icons.add),
      ),
    );
  }
}
