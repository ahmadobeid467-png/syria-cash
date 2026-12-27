import 'dart:math';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:mobile_scanner/mobile_scanner.dart';
import '../api.dart';
import '../theme.dart';

class TransferScreen extends StatefulWidget {
  const TransferScreen({super.key});
  @override State<TransferScreen> createState() => _S();
}

class _S extends State<TransferScreen> {
  final to = TextEditingController(), amount = TextEditingController(),
      desc = TextEditingController(), pin = TextEditingController();
  bool busy = false; String? err; String? _idemKey;
  String? _balance;

  @override void initState() { super.initState(); _loadBalance(); }

  Future<void> _loadBalance() async {
    try {
      final r = await Api.get('/api/wallet/me');
      if (mounted) setState(() => _balance = r['balance']?.toString());
    } catch (_) {}
  }

  Future<void> _scan() async {
    final result = await Navigator.of(context).push<String>(
      MaterialPageRoute(builder: (_) => const _QrScanPage()),
    );
    if (result != null && result.isNotEmpty) {
      setState(() => to.text = result.trim());
    }
  }

  Future<void> _paste() async {
    final data = await Clipboard.getData('text/plain');
    final text = data?.text?.trim();
    if (text == null || text.isEmpty) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('الحافظة فارغة')));
      return;
    }
    setState(() => to.text = text);
  }

  Future<void> _submit() async {
    setState(() { busy = true; err = null; });
    _idemKey ??= '${DateTime.now().microsecondsSinceEpoch}${Random().nextInt(99999)}';
    try {
      final r = await Api.post('/api/transfer', {
        'idempotency_key': _idemKey,
        'to': to.text.trim(),
        'amount': double.parse(amount.text.trim()).toString(),
        'description': desc.text.trim().isEmpty ? null : desc.text.trim(),
        'pin': pin.text.trim(),
      });
      if (!mounted) return;
      await showDialog(context: context, builder: (_) => AlertDialog(
        title: const Text('تم التحويل'),
        content: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('رقم العملية: ${r['ref']}'),
              Text('المبلغ: ${r['amount']} SYP'),
              Text('الرسوم: ${r['fee']} SYP'),
              Text('الرصيد بعد: ${r['from_balance_after']} SYP'),
            ]),
        actions: [TextButton(onPressed: () => Navigator.pop(context), child: const Text('تم'))],
      ));
      if (!mounted) return;
      Navigator.of(context).pop();
    } catch (e) {
      setState(() => err = e.toString().replaceFirst('Exception: ', ''));
      _idemKey = null;
    } finally { if (mounted) setState(() => busy = false); }
  }

  InputDecoration _fieldDeco({String? hint, Widget? prefix, Widget? suffix, String? suffixText}) {
    return InputDecoration(
      hintText: hint,
      prefixIcon: prefix,
      suffixIcon: suffix,
      suffixText: suffixText,
      suffixStyle: const TextStyle(fontWeight: FontWeight.w700,
          color: SyrianColors.green, fontSize: 16),
      filled: true,
      fillColor: SyrianColors.bg,
      contentPadding: const EdgeInsets.symmetric(vertical: 14, horizontal: 14),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: const BorderSide(color: Color(0xFFE5E7EB)),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: const BorderSide(color: Color(0xFFE5E7EB)),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: const BorderSide(color: SyrianColors.green, width: 2),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: SyrianColors.greenDark,
      appBar: AppBar(
        backgroundColor: SyrianColors.greenDark,
        foregroundColor: Colors.white,
        elevation: 0,
        title: const Text('إرسال الأموال'),
      ),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 20),
          children: [
            // ===== بطاقة الرصيد =====
            Container(
              padding: const EdgeInsets.all(18),
              decoration: BoxDecoration(
                color: SyrianColors.green,
                borderRadius: BorderRadius.circular(20),
                boxShadow: const [
                  BoxShadow(color: Colors.black26, blurRadius: 14, offset: Offset(0, 4)),
                ],
              ),
              child: Row(children: [
                Container(
                  width: 48, height: 48,
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(14),
                  ),
                  alignment: Alignment.center,
                  child: const Icon(Icons.account_balance_wallet_rounded,
                      color: SyrianColors.greenDark, size: 28),
                ),
                const SizedBox(width: 14),
                Expanded(child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text('الرصيد المتاح',
                        style: TextStyle(color: Colors.white70, fontSize: 12)),
                    const SizedBox(height: 2),
                    Text('${_balance ?? "..."} SYP',
                        style: const TextStyle(color: Colors.white,
                            fontSize: 22, fontWeight: FontWeight.w700)),
                  ],
                )),
                const Row(mainAxisSize: MainAxisSize.min, children: [
                  Icon(Icons.star, color: SyrianColors.red, size: 14),
                  SizedBox(width: 3),
                  Icon(Icons.star, color: SyrianColors.red, size: 14),
                  SizedBox(width: 3),
                  Icon(Icons.star, color: SyrianColors.red, size: 14),
                ]),
              ]),
            ),

            const SizedBox(height: 18),

            // ===== نموذج التحويل =====
            Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(22),
              ),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                // المستلم
                const Text('المستلم',
                    style: TextStyle(fontWeight: FontWeight.w700, fontSize: 14)),
                const SizedBox(height: 8),
                TextField(
                  controller: to,
                  decoration: _fieldDeco(
                    hint: '+9639XXXXXXXX أو SY...',
                    prefix: const Icon(Icons.person_outline, color: SyrianColors.green),
                    suffix: Row(mainAxisSize: MainAxisSize.min, children: [
                      IconButton(
                        icon: const Icon(Icons.qr_code_scanner, color: SyrianColors.green),
                        tooltip: 'مسح باركود',
                        onPressed: _scan,
                      ),
                      IconButton(
                        icon: const Icon(Icons.content_paste, color: SyrianColors.green),
                        tooltip: 'لصق',
                        onPressed: _paste,
                      ),
                    ]),
                  ),
                ),
                const SizedBox(height: 14),

                // المبلغ
                const Text('المبلغ',
                    style: TextStyle(fontWeight: FontWeight.w700, fontSize: 14)),
                const SizedBox(height: 8),
                TextField(
                  controller: amount,
                  keyboardType: TextInputType.number,
                  style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w700),
                  decoration: _fieldDeco(hint: '0', suffixText: 'SYP'),
                ),
                const SizedBox(height: 14),

                // الوصف
                const Text('وصف العملية (اختياري)',
                    style: TextStyle(fontWeight: FontWeight.w700, fontSize: 14)),
                const SizedBox(height: 8),
                TextField(
                  controller: desc,
                  decoration: _fieldDeco(hint: 'مثلاً: دفعة شهرية، هدية...'),
                ),
                const SizedBox(height: 14),

                // PIN
                const Text('رمز PIN',
                    style: TextStyle(fontWeight: FontWeight.w700, fontSize: 14)),
                const SizedBox(height: 8),
                TextField(
                  controller: pin,
                  obscureText: true,
                  keyboardType: TextInputType.number,
                  maxLength: 6,
                  textAlign: TextAlign.center,
                  style: const TextStyle(fontSize: 22, letterSpacing: 10,
                      fontWeight: FontWeight.w700),
                  decoration: _fieldDeco(hint: '••••').copyWith(counterText: ''),
                ),
              ]),
            ),

            if (err != null)
              Padding(
                padding: const EdgeInsets.only(top: 14),
                child: Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: Colors.red.withAlpha(38),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: Colors.redAccent.withAlpha(128)),
                  ),
                  child: Text(err!, style: const TextStyle(color: Colors.white)),
                ),
              ),

            const SizedBox(height: 18),

            // زر التأكيد
            ElevatedButton.icon(
              onPressed: busy ? null : _submit,
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.white,
                foregroundColor: SyrianColors.greenDark,
                minimumSize: const Size.fromHeight(56),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
              ),
              icon: busy
                  ? const SizedBox(width: 20, height: 20,
                      child: CircularProgressIndicator(strokeWidth: 2,
                          color: SyrianColors.greenDark))
                  : const Icon(Icons.send_rounded),
              label: Text(busy ? 'جارٍ التحويل...' : 'تأكيد التحويل',
                  style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 17)),
            ),

            const SizedBox(height: 14),
            const Center(child: Row(mainAxisSize: MainAxisSize.min, children: [
              Icon(Icons.star, color: SyrianColors.red, size: 12),
              SizedBox(width: 4),
              Icon(Icons.star, color: SyrianColors.red, size: 12),
              SizedBox(width: 4),
              Icon(Icons.star, color: SyrianColors.red, size: 12),
            ])),
          ],
        ),
      ),
    );
  }
}

class _QrScanPage extends StatefulWidget {
  const _QrScanPage();
  @override State<_QrScanPage> createState() => _QrScanPageState();
}

class _QrScanPageState extends State<_QrScanPage> {
  final MobileScannerController controller = MobileScannerController(
    detectionSpeed: DetectionSpeed.noDuplicates,
  );
  bool _done = false;

  @override void dispose() { controller.dispose(); super.dispose(); }

  @override Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('مسح باركود')),
      body: Stack(children: [
        MobileScanner(
          controller: controller,
          onDetect: (capture) {
            if (_done) return;
            if (capture.barcodes.isEmpty) return;
            final value = capture.barcodes.first.rawValue;
            if (value == null || value.isEmpty) return;
            _done = true;
            Navigator.of(context).pop(value);
          },
        ),
        IgnorePointer(child: Center(child: Container(
          width: 220, height: 220,
          decoration: BoxDecoration(
            border: Border.all(color: Colors.white, width: 3),
            borderRadius: BorderRadius.circular(18),
          ),
        ))),
        const Positioned(
          left: 0, right: 0, bottom: 40,
          child: Text('وجّه الكاميرا نحو رمز QR',
              textAlign: TextAlign.center,
              style: TextStyle(color: Colors.white, fontSize: 15,
                  shadows: [Shadow(color: Colors.black, blurRadius: 6)])),
        ),
      ]),
    );
  }
}
