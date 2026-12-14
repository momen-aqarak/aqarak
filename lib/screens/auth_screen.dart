import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:material_ui/material_ui.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../config.dart';

/// تسجيل الدخول وإنشاء حساب بالإيميل
/// (التسجيل برقم الجوال SMS هيتضاف لما نربط مزود رسائل مدفوع)
class AuthScreen extends StatefulWidget {
  const AuthScreen({super.key});

  @override
  State<AuthScreen> createState() => _AuthScreenState();
}

class _AuthScreenState extends State<AuthScreen> {
  bool signUp = false;
  bool loading = false;
  String? error;
  final name = TextEditingController();
  final email = TextEditingController();
  final password = TextEditingController();
  final formKey = GlobalKey<FormState>();

  Future<void> _submit() async {
    if (!formKey.currentState!.validate()) return;
    setState(() {
      loading = true;
      error = null;
    });
    try {
      if (signUp) {
        final res = await supabase.auth.signUp(
          email: email.text.trim(),
          password: password.text,
          data: {'full_name': name.text.trim()},
          // رابط التأكيد يرجّع المستخدم لنفس صفحة التطبيق
          emailRedirectTo: kIsWeb ? Uri.base.removeFragment().toString() : null,
        );
        if (res.session == null) {
          if (!mounted) return;
          await showDialog(
            context: context,
            builder: (_) => AlertDialog(
              title: const Text('تأكيد الإيميل'),
              content: const Text(
                  'بعتنالك رسالة على الإيميل. افتحها واضغط على رابط التأكيد، وبعدها سجّل دخول.'),
              actions: [
                TextButton(
                    onPressed: () => Navigator.pop(context),
                    child: const Text('تمام'))
              ],
            ),
          );
          setState(() => signUp = false);
          return;
        }
      } else {
        await supabase.auth.signInWithPassword(
            email: email.text.trim(), password: password.text);
      }
      if (mounted) Navigator.pop(context, true);
    } on AuthException catch (e) {
      setState(() => error = _arabicError(e.message));
    } catch (_) {
      setState(() => error = 'حصلت مشكلة في الاتصال، حاول تاني');
    } finally {
      if (mounted) setState(() => loading = false);
    }
  }

  String _arabicError(String m) {
    final s = m.toLowerCase();
    if (s.contains('invalid login')) return 'الإيميل أو كلمة المرور غلط';
    if (s.contains('already registered')) return 'الإيميل ده مسجل قبل كده';
    if (s.contains('not confirmed')) return 'لازم تأكد الإيميل الأول';
    if (s.contains('password')) return 'كلمة المرور لازم تكون 6 حروف على الأقل';
    return m;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        backgroundColor: AqarakColors.petrol,
        foregroundColor: Colors.white,
        title: Text(signUp ? 'إنشاء حساب' : 'تسجيل الدخول'),
      ),
      body: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 420),
            child: Form(
              key: formKey,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const Icon(Icons.home_work_rounded,
                      size: 64, color: AqarakColors.gold),
                  const SizedBox(height: 8),
                  const Text('عقارك',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                          fontSize: 26,
                          fontWeight: FontWeight.bold,
                          color: AqarakColors.petrol)),
                  const SizedBox(height: 24),
                  if (signUp) ...[
                    TextFormField(
                      controller: name,
                      decoration: const InputDecoration(labelText: 'الاسم'),
                      validator: (v) =>
                          (v ?? '').trim().isEmpty ? 'اكتب اسمك' : null,
                    ),
                    const SizedBox(height: 12),
                  ],
                  TextFormField(
                    controller: email,
                    keyboardType: TextInputType.emailAddress,
                    textDirection: TextDirection.ltr,
                    decoration: const InputDecoration(labelText: 'الإيميل'),
                    validator: (v) =>
                        (v ?? '').contains('@') ? null : 'اكتب إيميل صحيح',
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: password,
                    obscureText: true,
                    textDirection: TextDirection.ltr,
                    decoration:
                        const InputDecoration(labelText: 'كلمة المرور'),
                    validator: (v) => (v ?? '').length < 6
                        ? '6 حروف على الأقل'
                        : null,
                  ),
                  if (error != null) ...[
                    const SizedBox(height: 12),
                    Text(error!,
                        style: const TextStyle(color: Colors.red),
                        textAlign: TextAlign.center),
                  ],
                  const SizedBox(height: 20),
                  FilledButton(
                    style: FilledButton.styleFrom(
                        backgroundColor: AqarakColors.petrol,
                        padding: const EdgeInsets.symmetric(vertical: 14)),
                    onPressed: loading ? null : _submit,
                    child: loading
                        ? const SizedBox(
                            height: 20,
                            width: 20,
                            child: CircularProgressIndicator(
                                strokeWidth: 2, color: Colors.white))
                        : Text(signUp ? 'إنشاء الحساب' : 'دخول'),
                  ),
                  TextButton(
                    onPressed: () => setState(() {
                      signUp = !signUp;
                      error = null;
                    }),
                    child: Text(signUp
                        ? 'عندك حساب؟ سجّل دخول'
                        : 'معندكش حساب؟ اعمل حساب جديد (أول شهر مجاني)'),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
