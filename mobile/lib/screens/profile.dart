import 'package:flutter/material.dart';
import '../api.dart';
import '../theme.dart';
import 'login.dart';
import 'notifications.dart';

class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key});
  @override State<ProfileScreen> createState() => _S();
}

class _S extends State<ProfileScreen> {
  String? walletNumber;

  @override void initState() { super.initState(); _load(); }

  Future<void> _load() async {
    try {
      final w = await Api.get('/api/wallet/me');
      setState(() => walletNumber = w['wallet_number']);
    } catch (_) {}
  }

  Future<void> _logout() async {
    try {
      final rt = await Api.refreshToken;
      if (rt != null) await Api.post('/api/auth/logout', {'refresh_token': rt}, auth: false);
    } catch (_) {}
    await Api.clear();
    if (!mounted) return;
    Navigator.of(context).pushAndRemoveUntil(
        MaterialPageRoute(builder: (_) => const LoginScreen()), (_) => false);
  }

  @override Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('الملف الشخصي')),
    body: ListView(padding: const EdgeInsets.all(16), children: [
      const CircleAvatar(radius: 42, backgroundColor: SyrianColors.green,
          child: Icon(Icons.person, color: Colors.white, size: 48)),
      const SizedBox(height: 12),
      Card(child: ListTile(
        leading: const Icon(Icons.account_balance_wallet_outlined, color: SyrianColors.green),
        title: const Text('رقم المحفظة'),
        subtitle: Text(walletNumber ?? '...'),
      )),
      Card(child: ListTile(
        leading: const Icon(Icons.lock_outline, color: SyrianColors.green),
        title: const Text('تغيير كلمة المرور'),
        trailing: const Icon(Icons.chevron_left),
        onTap: () => _changePasswordDialog(context),
      )),
      Card(child: ListTile(
        leading: const Icon(Icons.pin_outlined, color: SyrianColors.green),
        title: const Text('تغيير رمز PIN'),
        trailing: const Icon(Icons.chevron_left),
        onTap: () => _changePinDialog(context),
      )),
      Card(child: ListTile(
        leading: const Icon(Icons.notifications_outlined, color: SyrianColors.green),
        title: const Text('الإشعارات'),
        trailing: const Icon(Icons.chevron_left),
        onTap: () => Navigator.of(context).push(MaterialPageRoute(
            builder: (_) => const NotificationsScreen())),
      )),
      const SizedBox(height: 20),
      ElevatedButton(onPressed: _logout,
          style: ElevatedButton.styleFrom(backgroundColor: SyrianColors.red),
          child: const Text('تسجيل الخروج')),
    ]),
  );

  Future<void> _changePasswordDialog(BuildContext ctx) async {
    final cur = TextEditingController(), nw = TextEditingController();
    final ok = await showDialog<bool>(context: ctx, builder: (_) => AlertDialog(
      title: const Text('تغيير كلمة المرور'),
      content: Column(mainAxisSize: MainAxisSize.min, children: [
        TextField(controller: cur, obscureText: true,
            decoration: const InputDecoration(labelText: 'الحالية')),
        const SizedBox(height: 8),
        TextField(controller: nw, obscureText: true,
            decoration: const InputDecoration(labelText: 'الجديدة (8+)')),
      ]),
      actions: [
        TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('إلغاء')),
        TextButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('تغيير')),
      ],
    ));
    if (ok != true) return;
    try {
      await Api.post('/api/auth/password/change',
          {'current_password': cur.text, 'new_password': nw.text});
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('تم تغيير كلمة المرور')));
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
          content: Text(e.toString().replaceFirst('Exception: ', ''))));
    }
  }

  Future<void> _changePinDialog(BuildContext ctx) async {
    final cur = TextEditingController(), nw = TextEditingController();
    final ok = await showDialog<bool>(context: ctx, builder: (_) => AlertDialog(
      title: const Text('تغيير PIN'),
      content: Column(mainAxisSize: MainAxisSize.min, children: [
        TextField(controller: cur, obscureText: true, keyboardType: TextInputType.number,
            maxLength: 6, decoration: const InputDecoration(labelText: 'الحالي', counterText: '')),
        const SizedBox(height: 8),
        TextField(controller: nw, obscureText: true, keyboardType: TextInputType.number,
            maxLength: 6, decoration: const InputDecoration(labelText: 'الجديد', counterText: '')),
      ]),
      actions: [
        TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('إلغاء')),
        TextButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('تغيير')),
      ],
    ));
    if (ok != true) return;
    try {
      await Api.post('/api/auth/pin/change', {'current_pin': cur.text, 'new_pin': nw.text});
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('تم تغيير PIN')));
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
          content: Text(e.toString().replaceFirst('Exception: ', ''))));
    }
  }
}
