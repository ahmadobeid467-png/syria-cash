import 'dart:math';
import 'package:flutter/material.dart';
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

  @override Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('تحويل الأموال')),
    body: Padding(padding: const EdgeInsets.all(20), child: Column(children: [
      TextField(controller: to,
          decoration: const InputDecoration(labelText: 'المستلم', hintText: '+9639XXXXXXXX أو SY...')),
      const SizedBox(height: 12),
      TextField(controller: amount, keyboardType: TextInputType.number,
          decoration: const InputDecoration(labelText: 'المبلغ (SYP)', suffixText: 'SYP')),
      const SizedBox(height: 12),
      TextField(controller: desc,
          decoration: const InputDecoration(labelText: 'وصف العملية (اختياري)')),
      const SizedBox(height: 12),
      TextField(controller: pin, obscureText: true, keyboardType: TextInputType.number,
          maxLength: 6,
          decoration: const InputDecoration(labelText: 'رمز PIN', counterText: '')),
      if (err != null) Padding(padding: const EdgeInsets.only(top: 12),
          child: Text(err!, style: const TextStyle(color: SyrianColors.red))),
      const SizedBox(height: 12),
      ElevatedButton(onPressed: busy ? null : _submit,
          child: Text(busy ? 'جارٍ التحويل...' : 'تأكيد التحويل')),
    ])),
  );
}
