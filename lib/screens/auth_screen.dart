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
              title: Text(tr('تأكيد الإيميل', 'Confirm your email')),
              content: Text(tr(
                  'بعتنالك رسالة على الإيميل. افتحها واضغط على رابط التأكيد، وبعدها سجّل دخول.',
                  'We sent you an email. Open it, tap the confirmation link, then sign in.')),
              actions: [
                TextButton(
                    onPressed: () => Navigator.pop(context),
                    child: Text(tr('تمام', 'OK')))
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
      setState(() => error = tr('حصلت مشكلة في الاتصال، حاول تاني',
          'Connection problem, please try again'));
    } finally {
      if (mounted) setState(() => loading = false);
    }
  }

  String _arabicError(String m) {
    final s = m.toLowerCase();
    if (s.contains('invalid login')) return tr('الإيميل أو كلمة المرور غلط', 'Wrong email or password');
    if (s.contains('already registered')) return tr('الإيميل ده مسجل قبل كده', 'This email is already registered');
    if (s.contains('not confirmed')) return tr('لازم تأكد الإيميل الأول', 'Please confirm your email first');
    if (s.contains('password')) return tr('كلمة المرور لازم تكون 6 حروف على الأقل',
          'Password must be at least 6 characters');
    return m;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        backgroundColor: AqarakColors.petrol,
        foregroundColor: Colors.white,
        title: Text(signUp
            ? tr('إنشاء حساب', 'Create account')
            : tr('تسجيل الدخول', 'Sign in')),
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
                  Text(tr('عقارك', 'Aqarak'),
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                          fontSize: 26,
                          fontWeight: FontWeight.bold,
                          color: AqarakColors.petrol)),
                  const SizedBox(height: 24),
                  if (signUp) ...[
                    TextFormField(
                      controller: name,
                      decoration: InputDecoration(labelText: tr('الاسم', 'Name')),
                      validator: (v) =>
                          (v ?? '').trim().isEmpty
                              ? tr('اكتب اسمك', 'Enter your name')
                              : null,
                    ),
                    const SizedBox(height: 12),
                  ],
                  TextFormField(
                    controller: email,
                    keyboardType: TextInputType.emailAddress,
                    textDirection: TextDirection.ltr,
                    decoration:
                        InputDecoration(labelText: tr('الإيميل', 'Email')),
                    validator: (v) =>
                        (v ?? '').contains('@')
                        ? null
                        : tr('اكتب إيميل صحيح', 'Enter a valid email'),
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: password,
                    obscureText: true,
                    textDirection: TextDirection.ltr,
                    decoration:
                        InputDecoration(labelText: tr('كلمة المرور', 'Password')),
                    validator: (v) => (v ?? '').length < 6
                        ? tr('6 حروف على الأقل', 'At least 6 characters')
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
                        : Text(signUp
                            ? tr('إنشاء الحساب', 'Create account')
                            : tr('دخول', 'Sign in')),
                  ),
                  TextButton(
                    onPressed: () => setState(() {
                      signUp = !signUp;
                      error = null;
                    }),
                    child: Text(signUp
                        ? tr('عندك حساب؟ سجّل دخول', 'Have an account? Sign in')
                        : tr('معندكش حساب؟ اعمل حساب جديد (أول شهر مجاني)',
                            'New here? Create an account (first month free)')),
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
