import 'package:material_ui/material_ui.dart';

import '../config.dart';
import '../widgets/listing_card.dart';
import 'admin_screen.dart';
import 'auth_screen.dart';
import 'payment_screen.dart';

class AccountScreen extends StatefulWidget {
  const AccountScreen({super.key});

  @override
  State<AccountScreen> createState() => _AccountScreenState();
}

class _AccountScreenState extends State<AccountScreen> {
  Future<Map<String, dynamic>>? future;

  @override
  void initState() {
    super.initState();
    _reload();
  }

  void _reload() {
    final user = supabase.auth.currentUser;
    setState(() {
      future = user == null
          ? null
          : () async {
              final profile = await supabase
                  .from('profiles')
                  .select()
                  .eq('id', user.id)
                  .maybeSingle();
              final subs = await supabase
                  .from('subscriptions')
                  .select()
                  .eq('profile_id', user.id)
                  .order('ends_at', ascending: false)
                  .limit(1);
              final mine = await supabase
                  .from('properties')
                  .select()
                  .eq('owner_id', user.id)
                  .order('created_at', ascending: false);
              final admin = await supabase
                  .from('admin_roles')
                  .select('user_id')
                  .eq('user_id', user.id);
              return {
                'isAdmin': (admin as List).isNotEmpty,
                'profile': profile,
                'sub': (subs as List).isEmpty ? null : subs.first,
                'mine': List<Map<String, dynamic>>.from(mine),
              };
            }();
    });
  }

  @override
  Widget build(BuildContext context) {
    final user = supabase.auth.currentUser;
    return Scaffold(
      appBar: AppBar(
        backgroundColor: AqarakColors.petrol,
        foregroundColor: Colors.white,
        title: Text(tr('حسابي', 'My account')),
        actions: [
          const LangButton(),
          if (user != null)
            IconButton(
              tooltip: tr('تسجيل الخروج', 'Sign out'),
              icon: const Icon(Icons.logout),
              onPressed: () async {
                await supabase.auth.signOut();
                _reload();
              },
            ),
        ],
      ),
      body: user == null
          ? Center(
              child: FilledButton(
                style:
                    FilledButton.styleFrom(backgroundColor: AqarakColors.petrol),
                onPressed: () async {
                  final ok = await Navigator.push<bool>(context,
                      MaterialPageRoute(builder: (_) => const AuthScreen()));
                  if (ok == true) _reload();
                },
                child: Text(tr('تسجيل الدخول / إنشاء حساب', 'Sign in / Create account')),
              ),
            )
          : FutureBuilder<Map<String, dynamic>>(
              future: future,
              builder: (context, snap) {
                if (snap.connectionState != ConnectionState.done) {
                  return const Center(child: CircularProgressIndicator());
                }
                if (snap.hasError) {
                  return Center(
                      child: Text(tr('تعذر تحميل بيانات الحساب',
                          'Could not load account details')));
                }
                final profile = snap.data!['profile'] as Map?;
                final sub = snap.data!['sub'] as Map?;
                final mine =
                    snap.data!['mine'] as List<Map<String, dynamic>>;
                return RefreshIndicator(
                  onRefresh: () async => _reload(),
                  child: ListView(
                    padding: const EdgeInsets.all(16),
                    children: [
                      Card(
                        color: Colors.white,
                        child: ListTile(
                          leading: const CircleAvatar(
                            backgroundColor: AqarakColors.gold,
                            child: Icon(Icons.person, color: Colors.white),
                          ),
                          title: Text(profile?['full_name'] ?? tr('مستخدم عقارك', 'Aqarak user')),
                          subtitle: Text(user.email ?? ''),
                        ),
                      ),
                      if (snap.data!['isAdmin'] == true) ...[
                        const SizedBox(height: 8),
                        FilledButton.icon(
                          style: FilledButton.styleFrom(
                              backgroundColor: AqarakColors.gold,
                              padding:
                                  const EdgeInsets.symmetric(vertical: 14)),
                          onPressed: () async {
                            await Navigator.push(
                                context,
                                MaterialPageRoute(
                                    builder: (_) => const AdminScreen()));
                            _reload();
                          },
                          icon: const Icon(Icons.admin_panel_settings),
                          label: Text(tr('لوحة الإدارة', 'Admin panel')),
                        ),
                      ],
                      const SizedBox(height: 8),
                      _subscriptionCard(sub,
                          isOwner: snap.data!['isAdmin'] == true),
                      if (sub != null && snap.data!['isAdmin'] != true)
                        OutlinedButton.icon(
                          onPressed: () async {
                            await Navigator.push(
                                context,
                                MaterialPageRoute(
                                    builder: (_) =>
                                        PaymentScreen(subscription: sub)));
                            _reload();
                          },
                          icon: const Icon(Icons.account_balance),
                          label: Text(tr('تجديد الاشتراك (تحويل بنكي)',
                              'Renew subscription (bank transfer)')),
                        ),
                      const SizedBox(height: 16),
                      Text('${tr('إعلاناتي', 'My listings')} (${mine.length})',
                          style: const TextStyle(
                              fontSize: 16, fontWeight: FontWeight.bold)),
                      const SizedBox(height: 8),
                      if (mine.isEmpty)
                        Text(tr('لسه مضفتش إعلانات', 'No listings yet')),
                      for (final m in mine) ...[
                        Stack(children: [
                          ListingCard(item: m),
                          PositionedDirectional(
                            top: 8,
                            end: 8,
                            child: _statusChip(m['status']),
                          ),
                        ]),
                        const SizedBox(height: 10),
                      ],
                    ],
                  ),
                );
              },
            ),
    );
  }

  Widget _statusChip(String? s) {
    final names = {
      'draft': tr('مسودة', 'Draft'),
      'published': tr('منشور', 'Published'),
      'hidden': tr('مخفي', 'Hidden'),
      'sold': tr('تم البيع', 'Sold'),
      'rented': tr('تم التأجير', 'Rented'),
    };
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
      decoration: BoxDecoration(
        color: s == 'published' ? AqarakColors.petrol : Colors.grey,
        borderRadius: BorderRadius.circular(8),
      ),
      child: Text(names[s] ?? s ?? '',
          style: const TextStyle(color: Colors.white, fontSize: 11)),
    );
  }

  Widget _subscriptionCard(Map? sub, {bool isOwner = false}) {
    if (isOwner) {
      return Card(
        color: Colors.white,
        child: ListTile(
          leading: const Icon(Icons.verified_user, color: AqarakColors.gold),
          title: Text(tr('حساب المالك', 'Owner account')),
          subtitle: Text(tr('مجاني دائمًا • كل الصلاحيات مفتوحة',
              'Always free • Full access')),
        ),
      );
    }
    if (sub == null) return const SizedBox.shrink();
    final ends = DateTime.parse(sub['ends_at']).toLocal();
    final graceEnds = ends.add(const Duration(days: 2));
    final now = DateTime.now();
    final daysLeft = ends.difference(now).inDays;
    final active = now.isBefore(graceEnds);
    final trial = sub['status'] == 'trial';
    return Card(
      color: active
          ? AqarakColors.petrol.withValues(alpha: 0.08)
          : Colors.red.withValues(alpha: 0.08),
      child: ListTile(
        leading: Icon(active ? Icons.workspace_premium : Icons.warning_amber,
            color: active ? AqarakColors.gold : Colors.red),
        title: Text(trial
            ? tr('الشهر المجاني', 'Free month')
            : tr('اشتراك الأفراد', 'Individual plan')),
        subtitle: Text(!active
            ? tr('الاشتراك منتهي — جدد علشان تقدر تضيف إعلانات',
                'Subscription ended — renew to add listings')
            : now.isAfter(ends)
                ? tr('أنت في فترة السماح (يومين)', 'You are in the 2-day grace period')
                : tr('متبقي $daysLeft يوم • بعدها ${sub['monthly_price']} ريال شهريًا',
                    '$daysLeft days left • then ${sub['monthly_price']} SAR/month')),
      ),
    );
  }
}
