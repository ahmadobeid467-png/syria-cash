import 'package:flutter/material.dart';
import '../api.dart';
import '../theme.dart';

class NotificationsScreen extends StatefulWidget {
  const NotificationsScreen({super.key});
  @override State<NotificationsScreen> createState() => _S();
}

class _S extends State<NotificationsScreen> {
  List<dynamic> list = []; bool loading = true;

  @override void initState() { super.initState(); _load(); }

  Future<void> _load() async {
    try {
      final r = await Api.get('/api/wallet/notifications');
      setState(() { list = r as List<dynamic>; loading = false; });
    } catch (_) { setState(() => loading = false); }
  }

  @override Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('الإشعارات')),
    body: RefreshIndicator(onRefresh: _load, child: ListView(
      padding: const EdgeInsets.all(16),
      children: loading
        ? [const Center(child: CircularProgressIndicator())]
        : list.isEmpty
          ? [const Center(child: Padding(padding: EdgeInsets.all(24),
              child: Text('لا توجد إشعارات', style: TextStyle(color: SyrianColors.muted))))]
          : list.map((n) => Card(child: ListTile(
              leading: Icon(
                n['read'] ? Icons.notifications_none : Icons.notifications_active,
                color: n['read'] ? SyrianColors.muted : SyrianColors.green),
              title: Text(n['title'] as String, style: TextStyle(
                  fontWeight: n['read'] ? FontWeight.normal : FontWeight.w700)),
              subtitle: Text(n['body'] as String),
              trailing: Text(
                  (n['created_at'] as String).substring(0, 16).replaceFirst('T', ' '),
                  style: const TextStyle(fontSize: 12, color: SyrianColors.muted)),
            ))).toList(),
    )),
  );
}
