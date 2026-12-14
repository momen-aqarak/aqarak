import 'package:material_ui/material_ui.dart';

import '../config.dart';
import '../widgets/listing_card.dart';
import 'auth_screen.dart';

class FavoritesScreen extends StatefulWidget {
  const FavoritesScreen({super.key});

  @override
  State<FavoritesScreen> createState() => _FavoritesScreenState();
}

class _FavoritesScreenState extends State<FavoritesScreen> {
  Future<List<Map<String, dynamic>>>? future;

  @override
  void initState() {
    super.initState();
    _reload();
  }

  void _reload() {
    final user = supabase.auth.currentUser;
    if (user == null) {
      setState(() => future = null);
      return;
    }
    setState(() {
      future = () async {
        final favs = await supabase
            .from('favorites')
            .select('property_id')
            .eq('user_id', user.id);
        final ids = [for (final f in favs) f['property_id']];
        if (ids.isEmpty) return <Map<String, dynamic>>[];
        final rows =
            await supabase.from('active_listings').select().inFilter('id', ids);
        return List<Map<String, dynamic>>.from(rows);
      }();
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        backgroundColor: AqarakColors.petrol,
        foregroundColor: Colors.white,
        title: Text(tr('المفضلة', 'Favorites')),
        actions: const [LangButton()],
      ),
      body: future == null
          ? Center(
              child: Column(mainAxisSize: MainAxisSize.min, children: [
                const Icon(Icons.favorite_border,
                    size: 56, color: AqarakColors.gold),
                const SizedBox(height: 12),
                Text(tr('سجّل دخول علشان تحفظ العقارات اللي عجبتك',
                    'Sign in to save the properties you like')),
                const SizedBox(height: 12),
                FilledButton(
                  style: FilledButton.styleFrom(
                      backgroundColor: AqarakColors.petrol),
                  onPressed: () async {
                    final ok = await Navigator.push<bool>(context,
                        MaterialPageRoute(builder: (_) => const AuthScreen()));
                    if (ok == true) _reload();
                  },
                  child: Text(tr('تسجيل الدخول', 'Sign in')),
                ),
              ]),
            )
          : FutureBuilder<List<Map<String, dynamic>>>(
              future: future,
              builder: (context, snap) {
                if (snap.connectionState != ConnectionState.done) {
                  return const Center(child: CircularProgressIndicator());
                }
                final items = snap.data ?? [];
                if (items.isEmpty) {
                  return Center(
                      child: Text(tr('لسه مضفتش عقارات للمفضلة',
                          'No favorites yet')));
                }
                return RefreshIndicator(
                  onRefresh: () async => _reload(),
                  child: ListView.separated(
                    padding: const EdgeInsets.all(16),
                    itemCount: items.length,
                    separatorBuilder: (_, __) => const SizedBox(height: 12),
                    itemBuilder: (_, i) => ListingCard(item: items[i]),
                  ),
                );
              },
            ),
    );
  }
}
