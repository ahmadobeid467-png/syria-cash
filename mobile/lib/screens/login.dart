import 'package:flutter/material.dart';
import '../theme.dart';
import '../api.dart';
import 'register.dart';
import 'home.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});
  @override State<LoginScreen> createState() => _S();
}

class _S extends State<LoginScreen> {
  final phone = TextEditingController(), pass = TextEditingController();
  bool busy = false; String? err;

  Future<void> _submit() async {
    setState(() { busy = true; err = null; });
    try {
      final r = await Api.post('/api/auth/login',
          {'phone': phone.text.trim(), 'password': pass.text}, auth: false);
      await Api.saveTokens(r['access'], r['refresh']);
      if (!mounted) return;
      Navigator.of(context).pushReplacement(MaterialPageRoute(builder: (_) => const HomeScreen()));
    } catch (e) {
      setState(() => err = e.toString().replaceFirst('Exception: ', ''));
    } finally { if (mounted) setState(() => busy = false); }
  }

  @override Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('تسجيل الدخول')),
    body: Padding(padding: const EdgeInsets.all(20), child: Column(children: [
      const SizedBox(height: 20),
      TextField(controller: phone, keyboardType: TextInputType.phone,
          decoration: const InputDecoration(labelText: 'رقم الهاتف', hintText: '+9639XXXXXXXX')),
      const SizedBox(height: 14),
      TextField(controller: pass, obscureText: true,
          decoration: const InputDecoration(labelText: 'كلمة المرور')),
      if (err != null) Padding(padding: const EdgeInsets.only(top: 12),
          child: Text(err!, style: const TextStyle(color: SyrianColors.red))),
      const SizedBox(height: 24),
      ElevatedButton(onPressed: busy ? null : _submit,
          child: Text(busy ? 'جارٍ...' : 'دخول')),
      const SizedBox(height: 12),
      TextButton(
        onPressed: () => Navigator.of(context).push(
            MaterialPageRoute(builder: (_) => const RegisterScreen())),
        child: const Text('ليس لديك حساب؟ أنشئ حساباً'),
      ),
    ])),
  );
}
