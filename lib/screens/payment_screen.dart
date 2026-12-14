import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../config.dart';

/// شاشة الدفع بالتحويل البنكي: بتعرض الحساب اللي حطه المدير،
/// والمستخدم يكتب رقم العملية بعد ما يحوّل، والمدير يأكد من لوحة الإدارة.
class PaymentScreen extends StatefulWidget {
  final Map subscription;
  const PaymentScreen({super.key, required this.subscription});

  @override
  State<PaymentScreen> createState() => _PaymentScreenState();
}

class _PaymentScreenState extends State<PaymentScreen> {
  Map<String, String?> settings = {};
  bool loading = true;
  bool sending = false;
  final ref = TextEditingController();
  final payer = TextEditingController();
  final formKey = GlobalKey<FormState>();

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final rows = await supabase.from('app_settings').select();
    if (!mounted) return;
    setState(() {
      settings = {for (final r in rows) r['key'] as String: r['value'] as String?};
      loading = false;
    });
  }

  num get amount => widget.subscription['monthly_price'] as num;

  Future<void> _send() async {
    if (!formKey.currentState!.validate()) return;
    setState(() => sending = true);
    try {
      await supabase.from('payments').insert({
        'subscription_id': widget.subscription['id'],
        'amount': amount,
        'currency': 'SAR',
        'provider': 'bank_transfer',
        'transfer_ref': ref.text.trim(),
        'payer_name': payer.text.trim(),
        'status': 'pending',
      });
      if (!mounted) return;
      await showDialog(
        context: context,
        builder: (_) => AlertDialog(
          title: const Text('تم إرسال طلبك'),
          content: const Text(
              'هنراجع التحويل ونفعّل اشتراكك في أقرب وقت. هيظهر التفعيل في صفحة حسابي.'),
          actions: [
            TextButton(
                onPressed: () => Navigator.pop(context),
                child: const Text('تمام'))
          ],
        ),
      );
      if (mounted) Navigator.pop(context, true);
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('تعذر إرسال الطلب، حاول تاني')));
      }
    } finally {
      if (mounted) setState(() => sending = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final iban = settings['iban'];
    return Scaffold(
      appBar: AppBar(
        backgroundColor: AqarakColors.petrol,
        foregroundColor: Colors.white,
        title: const Text('تجديد الاشتراك'),
      ),
      body: loading
          ? const Center(child: CircularProgressIndicator())
          : (iban == null || iban.isEmpty)
              ? const Center(
                  child: Padding(
                    padding: EdgeInsets.all(24),
                    child: Text(
                        'الدفع غير متاح حاليًا. تواصل مع إدارة عقارك.',
                        textAlign: TextAlign.center),
                  ),
                )
              : Form(
                  key: formKey,
                  child: ListView(
                    padding: const EdgeInsets.all(16),
                    children: [
                      Card(
                        color: AqarakColors.petrol,
                        child: Padding(
                          padding: const EdgeInsets.all(20),
                          child: Column(children: [
                            const Text('المبلغ المطلوب',
                                style: TextStyle(color: Colors.white70)),
                            const SizedBox(height: 6),
                            Text('$amount ريال',
                                style: const TextStyle(
                                    color: AqarakColors.gold,
                                    fontSize: 30,
                                    fontWeight: FontWeight.bold)),
                            const Text('اشتراك شهر',
                                style: TextStyle(color: Colors.white70)),
                          ]),
                        ),
                      ),
                      const SizedBox(height: 16),
                      const Text('حوّل المبلغ على الحساب ده (من البنك أو من برق):',
                          style: TextStyle(
                              fontSize: 16, fontWeight: FontWeight.bold)),
                      const SizedBox(height: 8),
                      _info('البنك', settings['bank_name']),
                      _info('اسم صاحب الحساب', settings['account_name']),
                      _info('رقم الآيبان (IBAN)', iban, copy: true),
                      if ((settings['payment_note'] ?? '').isNotEmpty)
                        Padding(
                          padding: const EdgeInsets.only(top: 8),
                          child: Text(settings['payment_note']!,
                              style: const TextStyle(
                                  color: Colors.black54, height: 1.6)),
                        ),
                      const Divider(height: 32),
                      const Text('بعد التحويل اكتب البيانات دي:',
                          style: TextStyle(
                              fontSize: 16, fontWeight: FontWeight.bold)),
                      const SizedBox(height: 10),
                      TextFormField(
                        controller: payer,
                        decoration: const InputDecoration(
                            labelText: 'اسم المحوِّل كما يظهر في البنك'),
                        validator: (v) =>
                            (v ?? '').trim().isEmpty ? 'مطلوب' : null,
                      ),
                      const SizedBox(height: 12),
                      TextFormField(
                        controller: ref,
                        decoration: const InputDecoration(
                            labelText: 'رقم العملية / الرقم المرجعي للتحويل'),
                        validator: (v) =>
                            (v ?? '').trim().length < 4 ? 'مطلوب' : null,
                      ),
                      const SizedBox(height: 20),
                      FilledButton(
                        style: FilledButton.styleFrom(
                            backgroundColor: AqarakColors.petrol,
                            padding: const EdgeInsets.symmetric(vertical: 14)),
                        onPressed: sending ? null : _send,
                        child: const Text('أرسلت التحويل'),
                      ),
                    ],
                  ),
                ),
    );
  }

  Widget _info(String label, String? value, {bool copy = false}) => Card(
        color: Colors.white,
        child: ListTile(
          title: Text(label,
              style: const TextStyle(fontSize: 13, color: Colors.black54)),
          subtitle: SelectableText(value ?? '-',
              textDirection: TextDirection.ltr,
              style: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w600,
                  color: Colors.black87)),
          trailing: copy && value != null
              ? IconButton(
                  icon: const Icon(Icons.copy),
                  onPressed: () {
                    Clipboard.setData(ClipboardData(text: value));
                    ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(content: Text('تم النسخ')));
                  },
                )
              : null,
        ),
      );
}
