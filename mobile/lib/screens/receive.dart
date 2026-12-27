import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:qr_flutter/qr_flutter.dart';
import '../api.dart';
import '../theme.dart';

class ReceiveScreen extends StatefulWidget {
  const ReceiveScreen({super.key});
  @override State<ReceiveScreen> createState() => _S();
}

class _S extends State<ReceiveScreen> {
  Map<String, dynamic>? wallet;
  bool loading = true;
  String? err;

  @override void initState() { super.initState(); _load(); }

  Future<void> _load() async {
    try {
      final r = await Api.get('/api/wallet/me');
      setState(() { wallet = r; loading = false; });
    } catch (e) {
      setState(() { err = e.toString().replaceFirst('Exception: ', ''); loading = false; });
    }
  }

  Future<void> _copy() async {
    final wn = wallet?['wallet_number'];
    if (wn == null) return;
    await Clipboard.setData(ClipboardData(text: wn.toString()));
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('تم نسخ رقم المحفظة')));
  }

  @override Widget build(BuildContext context) {
    final wn = wallet?['wallet_number']?.toString();
    return Scaffold(
      appBar: AppBar(title: const Text('استقبال الأموال')),
      body: loading
        ? const Center(child: CircularProgressIndicator())
        : err != null
          ? Center(child: Padding(padding: const EdgeInsets.all(24),
              child: Text(err!, style: const TextStyle(color: SyrianColors.red))))
          : ListView(
              padding: const EdgeInsets.all(20),
              children: [
                const SizedBox(height: 8),
                const Text('امسح الرمز لإرسال الأموال إلى',
                    style: TextStyle(color: SyrianColors.muted), textAlign: TextAlign.center),
                const SizedBox(height: 16),
                Center(child: Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(color: const Color(0xFFE5E7EB)),
                    boxShadow: const [
                      BoxShadow(color: Colors.black12, blurRadius: 12, offset: Offset(0, 4)),
                    ],
                  ),
                  child: QrImageView(
                    data: wn ?? '',
                    version: QrVersions.auto,
                    size: 240,
                    backgroundColor: Colors.white,
                    foregroundColor: SyrianColors.black,
                    gapless: true,
                    errorCorrectionLevel: QrErrorCorrectLevel.M,
                  ),
                )),
                const SizedBox(height: 20),
                const Text('رقم المحفظة',
                    style: TextStyle(color: SyrianColors.muted), textAlign: TextAlign.center),
                const SizedBox(height: 6),
                Center(child: Text(wn ?? '—',
                    style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w700,
                        letterSpacing: 1.5))),
                const SizedBox(height: 20),
                ElevatedButton.icon(
                  onPressed: _copy,
                  icon: const Icon(Icons.copy),
                  label: const Text('نسخ رقم المحفظة'),
                ),
                const SizedBox(height: 16),
                const Text(
                  'شارك هذا الرمز أو رقم المحفظة مع من يريد أن يرسل لك أموالاً.',
                  textAlign: TextAlign.center,
                  style: TextStyle(color: SyrianColors.muted, fontSize: 13)),
              ],
            ),
    );
  }
}
