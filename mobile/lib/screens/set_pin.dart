import 'package:flutter/material.dart';
import '../api.dart';
import '../theme.dart';
import 'login.dart';

class SetPinScreen extends StatefulWidget {
  final String phone;
  const SetPinScreen({super.key, required this.phone});
  @override State<SetPinScreen> createState() => _S();
}

class _S extends State<SetPinScreen> {
  final pin = TextEditingController(), code = TextEditingController();
  bool busy = false; String? err;

  Future<void> _submit() async {
    setState(() { busy = true; err = null; });
    try {
      await Api.post('/api/auth/set-pin', {
        'phone': widget.phone,
        'pin': pin.text.trim(),
        'code': code.text.trim(),
      }, auth: false);
      if (!mounted) return;
      Navigator.of(context).pushAndRemoveUntil(
          MaterialPageRoute(builder: (_) => const LoginScreen()), (_) => false);
    } catch (e) {
      setState(() => err = e.toString().replaceFirst('Exception: ', ''));
    } finally { if (mounted) setState(() => busy = false); }
  }

  @override Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('إنشاء رمز PIN')),
    body: Padding(padding: const EdgeInsets.all(20), child: Column(children: [
      TextField(controller: code, keyboardType: TextInputType.number, maxLength: 6,
          decoration: const InputDecoration(labelText: 'رمز التحقق', counterText: '')),
      const SizedBox(height: 12),
      TextField(controller: pin, obscureText: true, keyboardType: TextInputType.number,
          maxLength: 6,
          decoration: const InputDecoration(labelText: 'رمز PIN (4-6 أرقام)', counterText: '')),
      if (err != null) Padding(padding: const EdgeInsets.only(top: 12),
          child: Text(err!, style: const TextStyle(color: SyrianColors.red))),
      const SizedBox(height: 20),
      ElevatedButton(onPressed: busy ? null : _submit,
          child: Text(busy ? '...' : 'حفظ وإنشاء الحساب')),
    ])),
  );
}
