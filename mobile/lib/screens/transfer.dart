import 'dart:math';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:mobile_scanner/mobile_scanner.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:image_picker/image_picker.dart';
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
  String? _resolvedName, _resolvedWallet, _resolvedPhone;
  bool _resolving = false;
  String? _resolveError;
  DateTime? _lastLookup;

  @override void initState() { super.initState(); _loadBalance(); }

  Future<void> _loadBalance() async {
    try {
      final r = await Api.get('/api/wallet/me');
      if (mounted) setState(() => _balance = r['balance']?.toString());
    } catch (_) {}
  }

  Future<void> _scan() async {
    final choice = await showModalBottomSheet<String>(
      context: context,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) => SafeArea(
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          Container(width: 40, height: 4,
              margin: const EdgeInsets.symmetric(vertical: 10),
              decoration: BoxDecoration(color: const Color(0xFFE5E7EB),
                  borderRadius: BorderRadius.circular(2))),
          const Padding(
            padding: EdgeInsets.only(bottom: 10),
            child: Text('اختر طريقة المسح',
                style: TextStyle(fontWeight: FontWeight.w700, fontSize: 16)),
          ),
          ListTile(
            leading: const Icon(Icons.qr_code_scanner, color: SyrianColors.green),
            title: const Text('مسح بالكاميرا'),
            subtitle: const Text('افتح الكاميرا ووجّهها نحو الرمز'),
            onTap: () => Navigator.pop(ctx, 'camera'),
          ),
          ListTile(
            leading: const Icon(Icons.image_outlined, color: SyrianColors.green),
            title: const Text('اختيار صورة من المعرض'),
            subtitle: const Text('اختر صورة QR محفوظة'),
            onTap: () => Navigator.pop(ctx, 'gallery'),
          ),
          ListTile(
            leading: const Icon(Icons.content_paste, color: SyrianColors.green),
            title: const Text('لصق من الحافظة'),
            onTap: () => Navigator.pop(ctx, 'paste'),
          ),
          const SizedBox(height: 6),
        ]),
      ),
    );
    if (!mounted) return;
    if (choice == 'camera') {
      final result = await Navigator.of(context).push<String>(
        MaterialPageRoute(builder: (_) => const _QrScanPage()),
      );
      if (result != null && result.isNotEmpty) {
        setState(() => to.text = result.trim());
        await _resolveRecipient();
      }
    } else if (choice == 'gallery') {
      await _scanFromGallery();
    } else if (choice == 'paste') {
      await _paste();
    }
  }

  Future<void> _scanFromGallery() async {
    final picker = ImagePicker();
    XFile? file;
    try {
      file = await picker.pickImage(source: ImageSource.gallery);
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('تعذّر فتح المعرض: $e')));
      }
      return;
    }
    if (file == null || !mounted) return;
    MobileScannerController? tempController;
    try {
      tempController = MobileScannerController(autoStart: false);
      final result = await tempController.analyzeImage(file.path);
      if (result != null && result.barcodes.isNotEmpty) {
        for (final b in result.barcodes) {
          final v = b.rawValue;
          if (v != null && v.isNotEmpty) {
            setState(() => to.text = v.trim());
            await _resolveRecipient();
            return;
          }
        }
      }
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('لم يتم العثور على باركود في الصورة')));
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('فشل قراءة الصورة: $e')));
      }
    } finally {
      try { await tempController?.dispose(); } catch (_) {}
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
    await _resolveRecipient();
  }

  Future<void> _resolveRecipient() async {
    final q = to.text.trim();
    if (q.length < 6) {
      setState(() { _resolvedName = null; _resolveError = null; });
      return;
    }
    final now = DateTime.now();
    if (_lastLookup != null && now.difference(_lastLookup!).inMilliseconds < 400) return;
    _lastLookup = now;
    setState(() { _resolving = true; _resolveError = null; });
    try {
      final r = await Api.get('/api/wallet/resolve?q=${Uri.encodeQueryComponent(q)}');
      setState(() {
        _resolvedName = r['full_name']?.toString();
        _resolvedWallet = r['wallet_number']?.toString();
        _resolvedPhone = r['phone_masked']?.toString();
      });
    } catch (e) {
      setState(() {
        _resolvedName = null;
        _resolveError = e.toString().replaceFirst('Exception: ', '');
      });
    } finally {
      if (mounted) setState(() => _resolving = false);
    }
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
        'to_name': _resolvedName,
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
                  onChanged: (_) => _resolveRecipient(),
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

                if (_resolving)
                  const Padding(
                    padding: EdgeInsets.only(top: 10),
                    child: Row(children: [
                      SizedBox(width: 14, height: 14,
                          child: CircularProgressIndicator(strokeWidth: 2,
                              color: SyrianColors.green)),
                      SizedBox(width: 8),
                      Text('جارٍ التحقق من المستلم...',
                          style: TextStyle(color: SyrianColors.muted, fontSize: 12)),
                    ]),
                  )
                else if (_resolvedName != null)
                  Padding(
                    padding: const EdgeInsets.only(top: 10),
                    child: Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: SyrianColors.green.withAlpha(26),
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: SyrianColors.green.withAlpha(80)),
                      ),
                      child: Row(children: [
                        const Icon(Icons.verified_user, color: SyrianColors.green, size: 20),
                        const SizedBox(width: 10),
                        Expanded(child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text('أنت سترسل إلى',
                                style: TextStyle(fontSize: 11, color: SyrianColors.muted)),
                            Text(_resolvedName!,
                                style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 15)),
                            Text('${_resolvedWallet ?? ''}${_resolvedPhone != null ? ' · ${_resolvedPhone!}' : ''}',
                                style: const TextStyle(fontSize: 11, color: SyrianColors.muted)),
                          ],
                        )),
                      ]),
                    ),
                  )
                else if (_resolveError != null)
                  Padding(
                    padding: const EdgeInsets.only(top: 10),
                    child: Container(
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(
                        color: SyrianColors.red.withAlpha(30),
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(color: SyrianColors.red.withAlpha(120)),
                      ),
                      child: Row(children: [
                        const Icon(Icons.error_outline, color: SyrianColors.red, size: 18),
                        const SizedBox(width: 8),
                        Expanded(child: Text(_resolveError!,
                            style: const TextStyle(color: SyrianColors.red, fontSize: 12))),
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
    autoStart: false,
    detectionSpeed: DetectionSpeed.noDuplicates,
    facing: CameraFacing.back,
  );
  bool _done = false;
  bool _granted = false;
  bool _checking = true;
  bool _starting = false;
  String? _diag;

  @override
  void initState() {
    super.initState();
    _initFlow();
  }

  Future<void> _initFlow() async {
    setState(() { _checking = true; _diag = null; });
    try {
      var status = await Permission.camera.status;
      if (!status.isGranted) {
        status = await Permission.camera.request();
      }
      if (!mounted) return;
      setState(() {
        _granted = status.isGranted;
        _checking = false;
        _diag = status.isGranted ? null : 'permission: ${status.toString()}';
      });
      if (status.isGranted) {
        WidgetsBinding.instance.addPostFrameCallback((_) => _startScanner());
      }
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _checking = false;
        _granted = false;
        _diag = 'permission error: $e';
      });
    }
  }

  Future<void> _startScanner() async {
    if (_starting) return;
    _starting = true;
    if (mounted) setState(() => _diag = null);
    await Future.delayed(const Duration(milliseconds: 500));
    for (int attempt = 1; attempt <= 3; attempt++) {
      if (!mounted) { _starting = false; return; }
      try {
        await controller.start();
        _starting = false;
        return;
      } catch (e) {
        if (attempt == 3) {
          if (mounted) setState(() => _diag = 'start[$attempt]: $e');
        } else {
          await Future.delayed(Duration(milliseconds: 500 * attempt));
        }
      }
    }
    _starting = false;
  }

  Future<void> _pickFromGallery() async {
    final picker = ImagePicker();
    XFile? file;
    try {
      file = await picker.pickImage(source: ImageSource.gallery);
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('تعذّر فتح المعرض: $e')));
      }
      return;
    }
    if (file == null || !mounted) return;
    MobileScannerController? tmp;
    try {
      tmp = MobileScannerController(autoStart: false);
      final result = await tmp.analyzeImage(file.path);
      if (result != null && result.barcodes.isNotEmpty) {
        for (final b in result.barcodes) {
          final v = b.rawValue;
          if (v != null && v.isNotEmpty) {
            if (mounted) Navigator.of(context).pop(v);
            return;
          }
        }
      }
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('لم يتم العثور على باركود')));
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('فشل تحليل الصورة: $e')));
      }
    } finally {
      try { await tmp?.dispose(); } catch (_) {}
    }
  }

  @override
  void dispose() { controller.dispose(); super.dispose(); }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('مسح باركود')),
      backgroundColor: Colors.black,
      body: _checking
          ? const Center(child: CircularProgressIndicator(color: Colors.white))
          : !_granted
              ? _buildPermissionUI()
              : Stack(children: [
                  MobileScanner(
                    controller: controller,
                    errorBuilder: (context, error, child) => _buildScanError(error),
                    onDetect: (capture) {
                      if (_done) return;
                      if (capture.barcodes.isEmpty) return;
                      final v = capture.barcodes.first.rawValue;
                      if (v == null || v.isEmpty) return;
                      _done = true;
                      Navigator.of(context).pop(v);
                    },
                  ),
                  IgnorePointer(
                    child: Center(
                      child: Container(
                        width: 220, height: 220,
                        decoration: BoxDecoration(
                          border: Border.all(color: Colors.white, width: 3),
                          borderRadius: BorderRadius.circular(18),
                        ),
                      ),
                    ),
                  ),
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

  Widget _buildPermissionUI() {
    return Center(child: Padding(
      padding: const EdgeInsets.all(24),
      child: Column(mainAxisSize: MainAxisSize.min, children: [
        const Icon(Icons.no_photography, color: Colors.redAccent, size: 56),
        const SizedBox(height: 12),
        const Text('إذن الكاميرا مطلوب',
            style: TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.w700)),
        if (_diag != null) Padding(
          padding: const EdgeInsets.only(top: 8),
          child: Text(_diag!, textAlign: TextAlign.center,
              style: const TextStyle(color: Colors.white54, fontSize: 11)),
        ),
        const SizedBox(height: 20),
        ElevatedButton.icon(
          onPressed: () => openAppSettings(),
          icon: const Icon(Icons.settings),
          label: const Text('فتح الإعدادات'),
        ),
        const SizedBox(height: 10),
        ElevatedButton.icon(
          onPressed: _pickFromGallery,
          style: ElevatedButton.styleFrom(
            backgroundColor: SyrianColors.green, foregroundColor: Colors.white),
          icon: const Icon(Icons.image_outlined),
          label: const Text('اختيار صورة من المعرض'),
        ),
        const SizedBox(height: 10),
        TextButton(
          onPressed: _initFlow,
          child: const Text('إعادة المحاولة', style: TextStyle(color: Colors.white)),
        ),
      ]),
    ));
  }

  Widget _buildScanError(MobileScannerException error) {
    String msg = '—';
    String ext = '—';
    try {
      final d = error.errorDetails;
      if (d != null) {
        try { msg = (d as dynamic).message?.toString() ?? '—'; } catch (_) {}
        try { ext = (d as dynamic).details?.toString() ?? '—'; } catch (_) {}
      }
    } catch (_) {}
    return Center(child: Padding(
      padding: const EdgeInsets.all(16),
      child: SingleChildScrollView(child: Column(mainAxisSize: MainAxisSize.min, children: [
        const Icon(Icons.error_outline, color: Colors.redAccent, size: 48),
        const SizedBox(height: 10),
        const Text('تعذّر تشغيل الكاميرا',
            style: TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.w700)),
        const SizedBox(height: 6),
        Text('Code: ${error.errorCode.name}',
            textAlign: TextAlign.center,
            style: const TextStyle(color: Colors.white70, fontSize: 12)),
        const SizedBox(height: 4),
        Text('Message: $msg',
            textAlign: TextAlign.center,
            style: const TextStyle(color: Colors.white70, fontSize: 11)),
        const SizedBox(height: 4),
        Text('Details: $ext',
            textAlign: TextAlign.center,
            style: const TextStyle(color: Colors.white54, fontSize: 10)),
        const SizedBox(height: 14),
        ElevatedButton.icon(
          onPressed: _startScanner,
          icon: const Icon(Icons.refresh),
          label: const Text('إعادة المحاولة'),
        ),
        const SizedBox(height: 8),
        ElevatedButton.icon(
          onPressed: _pickFromGallery,
          style: ElevatedButton.styleFrom(
            backgroundColor: SyrianColors.green, foregroundColor: Colors.white),
          icon: const Icon(Icons.image_outlined),
          label: const Text('اختيار صورة من المعرض'),
        ),
      ])),
    ));
  }
}
