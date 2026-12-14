import 'package:material_ui/material_ui.dart';

import '../config.dart';

/// لوحة الإدارة — بتظهر لصاحب التطبيق بس (المسجلين في admin_roles)
class AdminScreen extends StatefulWidget {
  const AdminScreen({super.key});

  @override
  State<AdminScreen> createState() => _AdminScreenState();
}

class _AdminScreenState extends State<AdminScreen> {
  Map<String, dynamic>? stats;
  List<Map<String, dynamic>> pending = [];
  bool loading = true;

  final bankName = TextEditingController();
  final accountName = TextEditingController();
  final iban = TextEditingController();
  final note = TextEditingController();
  bool savingBank = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() => loading = true);
    try {
      final s = await supabase.rpc('admin_stats');
      final p = await supabase.rpc('admin_pending_payments');
      final settings = await supabase.from('app_settings').select();
      final map = {
        for (final r in settings) r['key'] as String: r['value'] as String?
      };
      bankName.text = map['bank_name'] ?? '';
      accountName.text = map['account_name'] ?? '';
      iban.text = map['iban'] ?? '';
      note.text = map['payment_note'] ?? '';
      if (!mounted) return;
      setState(() {
        stats = s == null ? null : Map<String, dynamic>.from(s as Map);
        pending = List<Map<String, dynamic>>.from(p as List);
      });
    } catch (e) {
      _snack('تعذر تحميل البيانات');
    } finally {
      if (mounted) setState(() => loading = false);
    }
  }

  Future<void> _saveBank() async {
    final cleanIban = iban.text.replaceAll(' ', '').toUpperCase();
    if (cleanIban.isNotEmpty &&
        !RegExp(r'^[A-Z]{2}[0-9]{2}[A-Z0-9]{10,30}$').hasMatch(cleanIban)) {
      _snack('رقم الآيبان شكله مش صحيح، راجعه');
      return;
    }
    setState(() => savingBank = true);
    try {
      final now = DateTime.now().toUtc().toIso8601String();
      await supabase.from('app_settings').upsert([
        {'key': 'bank_name', 'value': bankName.text.trim(), 'updated_at': now},
        {
          'key': 'account_name',
          'value': accountName.text.trim(),
          'updated_at': now
        },
        {'key': 'iban', 'value': cleanIban, 'updated_at': now},
        {'key': 'payment_note', 'value': note.text.trim(), 'updated_at': now},
      ]);
      iban.text = cleanIban;
      _snack('تم حفظ بيانات الحساب البنكي');
    } catch (_) {
      _snack('تعذر الحفظ');
    } finally {
      if (mounted) setState(() => savingBank = false);
    }
  }

  Future<void> _review(Map<String, dynamic> p, bool approve) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        title: Text(approve ? 'تأكيد الدفع' : 'رفض الطلب'),
        content: Text(approve
            ? 'اتأكدت إن مبلغ ${p['amount']} ريال وصل من ${p['payer_name']} برقم عملية ${p['transfer_ref']}؟ هيتمد الاشتراك شهر.'
            : 'هترفض طلب ${p['payer_name']}؟'),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text('إلغاء')),
          FilledButton(
              onPressed: () => Navigator.pop(context, true),
              child: Text(approve ? 'تأكيد' : 'رفض')),
        ],
      ),
    );
    if (ok != true) return;
    try {
      await supabase
          .rpc('approve_payment', params: {'p_id': p['id'], 'p_approve': approve});
      _snack(approve ? 'تم تفعيل الاشتراك' : 'تم رفض الطلب');
      _load();
    } catch (_) {
      _snack('تعذر تنفيذ العملية');
    }
  }

  void _snack(String m) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(m)));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        backgroundColor: AqarakColors.petrol,
        foregroundColor: Colors.white,
        title: const Text('لوحة الإدارة'),
        actions: [
          IconButton(onPressed: _load, icon: const Icon(Icons.refresh)),
        ],
      ),
      body: loading
          ? const Center(child: CircularProgressIndicator())
          : stats == null
              ? const Center(child: Text('الصفحة دي لمدير التطبيق بس'))
              : ListView(
                  padding: const EdgeInsets.all(16),
                  children: [
                    _title('الإحصائيات'),
                    GridView.count(
                      crossAxisCount: 3,
                      shrinkWrap: true,
                      physics: const NeverScrollableScrollPhysics(),
                      mainAxisSpacing: 8,
                      crossAxisSpacing: 8,
                      childAspectRatio: 1.3,
                      children: [
                        _stat('المستخدمين', stats!['users']),
                        _stat('المكاتب', stats!['offices']),
                        _stat('إعلانات منشورة', stats!['published']),
                        _stat('كل الإعلانات', stats!['all_listings']),
                        _stat('مدفوعات معلقة', stats!['pending_payments']),
                        _stat('الإيرادات (ريال)', stats!['revenue']),
                      ],
                    ),
                    _title('طلبات دفع محتاجة تأكيد (${pending.length})'),
                    if (pending.isEmpty)
                      const Text('مفيش طلبات جديدة'),
                    for (final p in pending)
                      Card(
                        color: Colors.white,
                        child: Padding(
                          padding: const EdgeInsets.all(12),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                  '${p['user_name'] ?? '-'} • ${p['user_email'] ?? ''}',
                                  style: const TextStyle(
                                      fontWeight: FontWeight.bold)),
                              const SizedBox(height: 4),
                              Text(
                                  'المبلغ: ${p['amount']} ريال • ${p['plan'] == 'office' ? 'مكتب' : 'فرد'}'),
                              Text('اسم المحوِّل: ${p['payer_name'] ?? '-'}'),
                              Text('رقم العملية: ${p['transfer_ref'] ?? '-'}'),
                              Text(
                                  'التاريخ: ${p['created_at'].toString().substring(0, 16).replaceAll('T', ' ')}',
                                  style: const TextStyle(color: Colors.grey)),
                              const SizedBox(height: 8),
                              Row(children: [
                                Expanded(
                                  child: FilledButton(
                                    style: FilledButton.styleFrom(
                                        backgroundColor: AqarakColors.petrol),
                                    onPressed: () => _review(p, true),
                                    child: const Text('وصل التحويل ✔'),
                                  ),
                                ),
                                const SizedBox(width: 8),
                                Expanded(
                                  child: OutlinedButton(
                                    onPressed: () => _review(p, false),
                                    child: const Text('رفض'),
                                  ),
                                ),
                              ]),
                            ],
                          ),
                        ),
                      ),
                    _title('الحساب البنكي لاستقبال الاشتراكات'),
                    const Text(
                      'البيانات دي هتظهر لأي مستخدم عايز يجدد اشتراكه.',
                      style: TextStyle(color: Colors.black54),
                    ),
                    const SizedBox(height: 10),
                    _field(bankName, 'اسم البنك'),
                    _field(accountName, 'اسم صاحب الحساب'),
                    _field(iban, 'رقم الآيبان (IBAN)', ltr: true),
                    _field(note, 'ملاحظة للمحوِّل (اختياري)', lines: 2),
                    FilledButton.icon(
                      style: FilledButton.styleFrom(
                          backgroundColor: AqarakColors.gold,
                          padding: const EdgeInsets.symmetric(vertical: 14)),
                      onPressed: savingBank ? null : _saveBank,
                      icon: const Icon(Icons.save),
                      label: const Text('حفظ بيانات الحساب'),
                    ),
                    const SizedBox(height: 30),
                  ],
                ),
    );
  }

  Widget _title(String t) => Padding(
        padding: const EdgeInsets.only(top: 20, bottom: 10),
        child: Text(t,
            style: const TextStyle(
                fontSize: 17,
                fontWeight: FontWeight.bold,
                color: AqarakColors.petrol)),
      );

  Widget _stat(String label, dynamic value) => Container(
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(12),
          border:
              Border.all(color: AqarakColors.petrol.withValues(alpha: 0.15)),
        ),
        padding: const EdgeInsets.all(8),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Text('${value ?? 0}',
                style: const TextStyle(
                    fontSize: 22,
                    fontWeight: FontWeight.bold,
                    color: AqarakColors.petrol)),
            Text(label,
                textAlign: TextAlign.center,
                style: const TextStyle(fontSize: 12, color: Colors.black54)),
          ],
        ),
      );

  Widget _field(TextEditingController c, String label,
          {bool ltr = false, int lines = 1}) =>
      Padding(
        padding: const EdgeInsets.only(bottom: 12),
        child: TextField(
          controller: c,
          maxLines: lines,
          textDirection: ltr ? TextDirection.ltr : null,
          decoration: InputDecoration(labelText: label),
        ),
      );
}
