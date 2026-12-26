import 'package:flutter/material.dart';
import '../api.dart';
import '../theme.dart';

class WalletScreen extends StatefulWidget {
  const WalletScreen({super.key});
  @override State<WalletScreen> createState() => _S();
}

class _S extends State<WalletScreen> {
  List<dynamic> ledger = []; bool loading = true;

  @override void initState() { super.initState(); _load(); }

  Future<void> _load() async {
    try {
      final r = await Api.get('/api/wallet/ledger');
      setState(() { ledger = r as List<dynamic>; loading = false; });
    } catch (_) { setState(() => loading = false); }
  }

  @override Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('المحفظة')),
    body: RefreshIndicator(onRefresh: _load, child: ListView(
      padding: const EdgeInsets.all(16),
      children: loading
        ? [const Center(child: Padding(padding: EdgeInsets.all(24), child: CircularProgressIndicator()))]
        : ledger.isEmpty
          ? [const Center(child: Padding(padding: EdgeInsets.all(24),
              child: Text('لا توجد حركات بعد', style: TextStyle(color: SyrianColors.muted))))]
          : ledger.map((e) => Card(child: ListTile(
              leading: Icon(
                e['direction'] == 'credit' ? Icons.arrow_downward : Icons.arrow_upward,
                color: e['direction'] == 'credit' ? SyrianColors.green : SyrianColors.red),
              title: Text('${e['amount']} SYP'),
              subtitle: Text(e['description'] ?? ''),
              trailing: Text('${e['balance_after']} SYP',
                  style: const TextStyle(fontWeight: FontWeight.w600)),
            ))).toList(),
    )),
  );
}
