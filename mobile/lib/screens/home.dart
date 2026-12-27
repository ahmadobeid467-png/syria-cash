import 'package:flutter/material.dart';
import '../theme.dart';
import '../api.dart';
import 'transfer.dart';
import 'receive.dart';
import 'wallet.dart';
import 'notifications.dart';
import 'profile.dart';
import 'support.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});
  @override State<HomeScreen> createState() => _S();
}

class _S extends State<HomeScreen> {
  Map<String, dynamic>? wallet;
  bool hide = false;
  bool loading = true;

  @override void initState() { super.initState(); _load(); }

  Future<void> _load() async {
    try {
      final r = await Api.get('/api/wallet/me');
      setState(() { wallet = r; loading = false; });
    } catch (_) { setState(() => loading = false); }
  }

  void _go(Widget w) => Navigator.of(context).push(MaterialPageRoute(builder: (_) => w));

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('SYRIA CASH'),
        actions: [
          IconButton(onPressed: () => _go(const NotificationsScreen()),
              icon: const Icon(Icons.notifications_none)),
          IconButton(onPressed: () => _go(const ProfileScreen()),
              icon: const Icon(Icons.person_outline)),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: _load,
        child: ListView(padding: const EdgeInsets.all(16), children: [
          _cardBalance(),
          const SizedBox(height: 16),
          _grid(),
        ]),
      ),
    );
  }

  Widget _cardBalance() {
    return Container(
      padding: const EdgeInsets.all(22),
      decoration: BoxDecoration(
        gradient: const LinearGradient(colors: [SyrianColors.green, SyrianColors.greenDark]),
        borderRadius: BorderRadius.circular(22),
        boxShadow: const [BoxShadow(color: Colors.black26, blurRadius: 16, offset: Offset(0, 6))],
      ),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
          const Text('الرصيد المتاح',
              style: TextStyle(color: Colors.white70, fontSize: 14)),
          IconButton(
            onPressed: () => setState(() => hide = !hide),
            icon: Icon(hide ? Icons.visibility_off : Icons.visibility,
                color: Colors.white70),
          ),
        ]),
        Text(
          loading ? '...' : hide ? '••••• SYP' : '${wallet?['balance'] ?? '0.00'} SYP',
          style: const TextStyle(color: Colors.white, fontSize: 34, fontWeight: FontWeight.w700),
        ),
        const SizedBox(height: 10),
        Text('رقم المحفظة: ${wallet?['wallet_number'] ?? '—'}',
            style: const TextStyle(color: Colors.white70)),
        const SizedBox(height: 16),
        const Row(mainAxisAlignment: MainAxisAlignment.center, children: [
          Icon(Icons.star, color: SyrianColors.red, size: 16),
          SizedBox(width: 4),
          Icon(Icons.star, color: SyrianColors.red, size: 16),
          SizedBox(width: 4),
          Icon(Icons.star, color: SyrianColors.red, size: 16),
        ]),
      ]),
    );
  }

  Widget _grid() {
    final items = <_Action>[
      _Action(Icons.send_rounded, 'إرسال أموال', () => _go(const TransferScreen())),
      _Action(Icons.call_received_rounded, 'استقبال أموال', () => _go(const ReceiveScreen())),
      _Action(Icons.swap_horiz_rounded, 'تحويل', () => _go(const TransferScreen())),
      _Action(Icons.add_card_rounded, 'شحن رصيد', () => _go(const WalletScreen())),
      _Action(Icons.receipt_long_rounded, 'الفواتير', () => _go(const SupportScreen())),
      _Action(Icons.history_rounded, 'سجل العمليات', () => _go(const WalletScreen())),
    ];
    return GridView.count(
      crossAxisCount: 3, shrinkWrap: true,
      mainAxisSpacing: 12, crossAxisSpacing: 12,
      childAspectRatio: 0.95,
      physics: const NeverScrollableScrollPhysics(),
      children: items.map((a) => InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: a.onTap,
        child: Container(
          decoration: BoxDecoration(
            color: Colors.white, borderRadius: BorderRadius.circular(16),
            border: Border.all(color: const Color(0xFFE5E7EB)),
          ),
          child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: SyrianColors.green.withAlpha(26),
                shape: BoxShape.circle,
              ),
              child: Icon(a.icon, color: SyrianColors.green),
            ),
            const SizedBox(height: 8),
            Text(a.label, style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600),
                textAlign: TextAlign.center),
          ]),
        ),
      )).toList(),
    );
  }
}

class _Action {
  final IconData icon; final String label; final VoidCallback onTap;
  _Action(this.icon, this.label, this.onTap);
}
