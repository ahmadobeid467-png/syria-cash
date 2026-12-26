import 'package:flutter/material.dart';
import '../api.dart';
import '../theme.dart';
import 'verify_otp.dart';

class RegisterScreen extends StatefulWidget {
  const RegisterScreen({super.key});
  @override State<RegisterScreen> createState() => _S();
}

class _S extends State<RegisterScreen> {
  final phone = TextEditingController(), name = TextEditingController(), pass = TextEditingController();
  bool busy = false; String? err;

  Future<void> _submit() async {
    setState(() { busy = true; err = null; });
    try {
      final r = await Api.post('/api/auth/register', {
        'phone': phone.text.trim(),
        'full_name': name.text.trim(),
        'password': pass.text,
      }, auth: false);
      if (!mounted) return;
      await showDialog(context: context, builder: (_) => AlertDialog(
        title: const Text('رمز التحقق'),
        content: Text('رمز OTP (للتجربة): ${r['otp_demo']}'),
        actions: [TextButton(onPressed: () => Navigator.pop(context), child: const Text('حسناً'))],
      ));
      if (!mounted) return;
      Navigator.of(context).pushReplacement(MaterialPageRoute(
          builder: (_) => VerifyOtpScreen(phone: phone.text.trim())));
    } catch (e) {
      setState(() => err = e.toString().replaceFirst('Exception: ', ''));
    } finally { if (mounted) setState(() => busy = false); }
  }

  @override Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('إنشاء حساب')),
    body: Padding(padding: const EdgeInsets.all(20), child: Column(children: [
      TextField(controller: phone, keyboardType: TextInputType.phone,
          decoration: const InputDecoration(labelText: 'رقم الهاتف', hintText: '+9639XXXXXXXX')),
      const SizedBox(height: 12),
      TextField(controller: name, decoration: const InputDecoration(labelText: 'الاسم الكامل')),
      const SizedBox(height: 12),
      TextField(controller: pass, obscureText: true,
          decoration: const InputDecoration(labelText: 'كلمة المرور')),
      if (err != null) Padding(padding: const EdgeInsets.only(top: 10),
          child: Text(err!, style: const TextStyle(color: SyrianColors.red))),
      const SizedBox(height: 20),
      ElevatedButton(onPressed: busy ? null : _submit,
          child: Text(busy ? '...' : 'إنشاء الحساب')),
    ])),
  );
}
