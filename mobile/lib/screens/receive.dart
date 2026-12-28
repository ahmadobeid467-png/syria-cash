import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:qr_flutter/qr_flutter.dart';
import 'package:share_plus/share_plus.dart';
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
      final r = await Api.getCached('/api/wallet/me');
      setState(() { wallet = r; loading = false; });
    } catch (e) {
      setState(() { err = e.toString().replaceFirst('Exception: ', ''); loading = false; });
    }
  }

  String? get _wn => wallet?['wallet_number']?.toString();

  Future<void> _copy() async {
    final wn = _wn;
    if (wn == null) return;
    await Clipboard.setData(ClipboardData(text: wn));
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('تم نسخ رقم المحفظة')));
  }

  Future<void> _share() async {
    final wn = _wn;
    if (wn == null) return;
    await Share.share('رقم محفظتي في SYRIA CASH: $wn', subject: 'SYRIA CASH');
  }

  @override Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: SyrianColors.greenDark,
      appBar: AppBar(
        backgroundColor: SyrianColors.greenDark,
        foregroundColor: Colors.white,
        elevation: 0,
        title: const Text('استقبال الأموال'),
      ),
      body: loading
        ? const Center(child: CircularProgressIndicator(color: Colors.white))
        : err != null
          ? Center(child: Padding(padding: const EdgeInsets.all(24),
              child: Text(err!, style: const TextStyle(color: Colors.redAccent))))
          : SafeArea(child: ListView(
              padding: const EdgeInsets.fromLTRB(24, 8, 24, 24),
              children: [
                // ===== الشعار =====
                Center(child: Column(children: [
                  Container(
                    width: 84, height: 84,
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(22),
                      boxShadow: const [BoxShadow(color: Colors.black26, blurRadius: 16, offset: Offset(0, 6))],
                    ),
                    alignment: Alignment.center,
                    child: const Icon(Icons.account_balance_wallet_rounded,
                        size: 46, color: SyrianColors.green),
                  ),
                  const SizedBox(height: 10),
                  const Text('SYRIA CASH',
                      style: TextStyle(color: Colors.white, fontSize: 20,
                          fontWeight: FontWeight.w700, letterSpacing: 2)),
                  const SizedBox(height: 4),
                  const Row(mainAxisSize: MainAxisSize.min, children: [
                    Icon(Icons.star, color: SyrianColors.red, size: 14),
                    SizedBox(width: 4),
                    Icon(Icons.star, color: SyrianColors.red, size: 14),
                    SizedBox(width: 4),
                    Icon(Icons.star, color: SyrianColors.red, size: 14),
                  ]),
                ])),

                const SizedBox(height: 24),

                // ===== مربع QR =====
                Center(child: Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(28),
                  ),
                  child: QrImageView(
                    data: _wn ?? '',
                    version: QrVersions.auto,
                    size: 250,
                    backgroundColor: Colors.white,
                    foregroundColor: SyrianColors.black,
                    gapless: true,
                    errorCorrectionLevel: QrErrorCorrectLevel.M,
                  ),
                )),

                const SizedBox(height: 14),
                Center(child: Text(_wn ?? '—',
                    style: const TextStyle(color: Colors.white, fontSize: 18,
                        fontWeight: FontWeight.w700, letterSpacing: 1.5))),

                const SizedBox(height: 12),

                // ===== مشاركة (أيقونة مصغرة) =====
                Center(child: TextButton.icon(
                  onPressed: _share,
                  style: TextButton.styleFrom(foregroundColor: Colors.white),
                  icon: const Icon(Icons.share_outlined, size: 20),
                  label: const Text('مشاركة الرمز'),
                )),

                const SizedBox(height: 6),

                // ===== نسخ الرمز =====
                ElevatedButton.icon(
                  onPressed: _copy,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.white,
                    foregroundColor: SyrianColors.greenDark,
                    minimumSize: const Size.fromHeight(52),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                  ),
                  icon: const Icon(Icons.copy_rounded),
                  label: const Text('نسخ الرمز',
                      style: TextStyle(fontWeight: FontWeight.w700, fontSize: 16)),
                ),

                const SizedBox(height: 16),
                const Text('شارك الرمز أو رقم المحفظة مع من يريد إرسال أموال إليك.',
                    textAlign: TextAlign.center,
                    style: TextStyle(color: Colors.white70, fontSize: 13)),
              ],
            )),
    );
  }
}
