import 'package:flutter/material.dart';
import '../api.dart';
import '../theme.dart';
import 'set_pin.dart';

class VerifyOtpScreen extends StatefulWidget {
  final String phone;
  const VerifyOtpScreen({super.key, required this.phone});
  @override State<VerifyOtpScreen> createState() => _S();
}

class _S extends State<VerifyOtpScreen> {
  final code = TextEditingController();
  bool busy = false; String? err;

  Future<void> _submit() async {
    setState(() { busy = true; err = null; });
    try {
      final r = await Api.post('/api/auth/verify-otp',
          {'phone': widget.phone, 'code': code.text.trim()}, auth: false);
      if (!mounted) return;
      await showDialog(context: context, builder: (_) => AlertDialog(
        title: const Text('رمز PIN للتجربة'),
        content: Text('استخدم هذا الرمز في الشاشة التالية: ${r['pin_demo'] ?? '—'}'),
        actions: [TextButton(onPressed: () => Navigator.pop(context), child: const Text('حسناً'))],
      ));
      if (!mounted) return;
      Navigator.of(context).pushReplacement(MaterialPageRoute(
          builder: (_) => SetPinScreen(phone: widget.phone)));
    } catch (e) {
      setState(() => err = e.toString().replaceFirst('Exception: ', ''));
    } finally { if (mounted) setState(() => busy = false); }
  }

  @override Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('التحقق من الهاتف')),
    body: Padding(padding: const EdgeInsets.all(20), child: Column(children: [
      Text('أدخل الرمز المرسل إلى ${widget.phone}',
          style: const TextStyle(color: SyrianColors.muted)),
      const SizedBox(height: 20),
      TextField(controller: code, keyboardType: TextInputType.number,
          maxLength: 6, textAlign: TextAlign.center,
          style: const TextStyle(fontSize: 24, letterSpacing: 8),
          decoration: const InputDecoration(hintText: '••••••', counterText: '')),
      if (err != null) Padding(padding: const EdgeInsets.only(top: 12),
          child: Text(err!, style: const TextStyle(color: SyrianColors.red))),
      const SizedBox(height: 20),
      ElevatedButton(onPressed: busy ? null : _submit,
          child: Text(busy ? '...' : 'تحقق')),
    ])),
  );
}
