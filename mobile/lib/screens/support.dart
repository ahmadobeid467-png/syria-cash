import 'package:flutter/material.dart';
import '../api.dart';
import '../theme.dart';

class SupportScreen extends StatefulWidget {
  const SupportScreen({super.key});
  @override State<SupportScreen> createState() => _S();
}

class _S extends State<SupportScreen> {
  final subject = TextEditingController(), body = TextEditingController();
  String type = 'inquiry';
  bool busy = false; String? err, ok;

  Future<void> _submit() async {
    setState(() { busy = true; err = null; ok = null; });
    try {
      await Api.post('/api/support', {
        'type': type, 'subject': subject.text.trim(), 'body': body.text.trim(),
      });
      setState(() => ok = 'تم إرسال طلبك — سنرد قريباً');
      subject.clear(); body.clear();
    } catch (e) {
      setState(() => err = e.toString().replaceFirst('Exception: ', ''));
    } finally { if (mounted) setState(() => busy = false); }
  }

  @override Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('الدعم الفني')),
    body: Padding(padding: const EdgeInsets.all(20), child: Column(children: [
      SegmentedButton<String>(
        segments: const [
          ButtonSegment(value: 'inquiry', label: Text('استفسار')),
          ButtonSegment(value: 'complaint', label: Text('شكوى')),
        ],
        selected: {type},
        onSelectionChanged: (s) => setState(() => type = s.first),
      ),
      const SizedBox(height: 16),
      TextField(controller: subject,
          decoration: const InputDecoration(labelText: 'الموضوع')),
      const SizedBox(height: 12),
      TextField(controller: body, maxLines: 5,
          decoration: const InputDecoration(labelText: 'التفاصيل')),
      if (err != null) Padding(padding: const EdgeInsets.only(top: 12),
          child: Text(err!, style: const TextStyle(color: SyrianColors.red))),
      if (ok != null) Padding(padding: const EdgeInsets.only(top: 12),
          child: Text(ok!, style: const TextStyle(color: SyrianColors.green))),
      const SizedBox(height: 20),
      ElevatedButton(onPressed: busy ? null : _submit,
          child: Text(busy ? '...' : 'إرسال')),
    ])),
  );
}
