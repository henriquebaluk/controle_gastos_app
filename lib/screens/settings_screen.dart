import 'package:flutter/material.dart';
import '../services/prefs_service.dart';

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  final _prefs = PrefsService();
  final _currencyOptions = const ['R\$', '€', '\$'];

  String _currency = 'R\$';
  final _limitCtrl = TextEditingController();

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final c = await _prefs.getCurrency();
    final l = await _prefs.getDailyLimit();

    final normalized = _currencyOptions.contains(c) ? c : 'R\$';

    if (normalized != c) {
      await _prefs.setCurrency(normalized);
    }

    setState(() {
      _currency = normalized;
      _limitCtrl.text = l > 0 ? l.toString() : '';
    });
  }

  Future<void> _save() async {
    await _prefs.setCurrency(_currency);
    final parsed = double.tryParse(_limitCtrl.text.replaceAll(',', '.')) ?? 0.0;
    await _prefs.setDailyLimit(parsed);
    if (!mounted) return;
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(const SnackBar(content: Text('Preferências salvas!')));
    // Volta pra Home para que ela recarregue e reflita as mudanças
    Navigator.pop(context, true);
  }

  @override
  void dispose() {
    _limitCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Configurações')),
      body: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Moeda padrão',
              style: TextStyle(fontWeight: FontWeight.w600),
            ),
            const SizedBox(height: 8),
            DropdownButton<String>(
              value: _currency,
              items: _currencyOptions
                  .map((c) => DropdownMenuItem(value: c, child: Text(c)))
                  .toList(),
              onChanged: (v) => setState(() => _currency = v ?? 'R\$'),
            ),
            const SizedBox(height: 16),
            const Text(
              'Limite diário (opcional)',
              style: TextStyle(fontWeight: FontWeight.w600),
            ),
            const SizedBox(height: 8),
            TextField(
              controller: _limitCtrl,
              keyboardType: const TextInputType.numberWithOptions(
                decimal: true,
              ),
              decoration: const InputDecoration(
                hintText: 'Ex.: 150.00',
                border: OutlineInputBorder(),
              ),
            ),
            const Spacer(),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton.icon(
                onPressed: _save,
                icon: const Icon(Icons.save),
                label: const Text('Salvar'),
              ),
            ),
            const SizedBox(height: 16),
          ],
        ),
      ),
    );
  }
}
