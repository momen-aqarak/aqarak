import 'package:material_ui/material_ui.dart';

import '../config.dart';
import '../widgets/listing_card.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  String listingFilter = 'all'; // all / sale / rent
  String? propertyFilter;
  String? cityFilter;
  String query = '';
  final searchCtrl = TextEditingController();

  late Future<List<Map<String, dynamic>>> future;

  @override
  void initState() {
    super.initState();
    future = _load();
  }

  Future<List<Map<String, dynamic>>> _load() async {
    var q = supabase.from('active_listings').select();
    if (listingFilter != 'all') q = q.eq('listing_type', listingFilter);
    if (propertyFilter != null) q = q.eq('property_type', propertyFilter!);
    if (cityFilter != null) q = q.eq('city', cityFilter!);
    if (query.trim().isNotEmpty) {
      final t = query.trim().replaceAll(',', ' ');
      q = q.or('title.ilike.%$t%,district.ilike.%$t%,city.ilike.%$t%');
    }
    final rows = await q.order('created_at', ascending: false).limit(100);
    return List<Map<String, dynamic>>.from(rows);
  }

  void _reload() => setState(() => future = _load());

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: RefreshIndicator(
        onRefresh: () async {
          _reload();
          await future;
        },
        child: CustomScrollView(
          slivers: [
            SliverToBoxAdapter(child: _header()),
            SliverToBoxAdapter(child: _filters()),
            FutureBuilder<List<Map<String, dynamic>>>(
              future: future,
              builder: (context, snap) {
                if (snap.connectionState != ConnectionState.done) {
                  return const SliverFillRemaining(
                      child: Center(child: CircularProgressIndicator()));
                }
                if (snap.hasError) {
                  return SliverFillRemaining(
                    child: _message(Icons.wifi_off,
                        'تعذر تحميل الإعلانات، تأكد من الاتصال بالإنترنت',
                        action: TextButton(
                            onPressed: _reload,
                            child: const Text('إعادة المحاولة'))),
                  );
                }
                final items = snap.data!;
                if (items.isEmpty) {
                  return SliverFillRemaining(
                    child: _message(Icons.home_work_outlined,
                        'لا توجد إعلانات مطابقة حاليًا\nكن أول من يضيف عقاره على عقارك'),
                  );
                }
                return SliverPadding(
                  padding: const EdgeInsets.fromLTRB(16, 8, 16, 90),
                  sliver: SliverList.separated(
                    itemCount: items.length,
                    separatorBuilder: (_, __) => const SizedBox(height: 12),
                    itemBuilder: (_, i) => ListingCard(item: items[i]),
                  ),
                );
              },
            ),
          ],
        ),
      ),
    );
  }

  Widget _message(IconData icon, String text, {Widget? action}) => Center(
        child: Padding(
          padding: const EdgeInsets.all(32),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(icon, size: 56, color: AqarakColors.gold),
              const SizedBox(height: 12),
              Text(text,
                  textAlign: TextAlign.center,
                  style: const TextStyle(color: Colors.black54, height: 1.6)),
              if (action != null) action,
            ],
          ),
        ),
      );

  Widget _header() {
    return Container(
      padding: const EdgeInsets.fromLTRB(20, 20, 20, 24),
      decoration: const BoxDecoration(
        color: AqarakColors.petrol,
        borderRadius: BorderRadius.vertical(bottom: Radius.circular(28)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Row(
            children: [
              Icon(Icons.home_work_rounded, color: AqarakColors.gold, size: 34),
              SizedBox(width: 10),
              Text('عقارك',
                  style: TextStyle(
                      color: Colors.white,
                      fontSize: 28,
                      fontWeight: FontWeight.bold)),
            ],
          ),
          const SizedBox(height: 4),
          const Text('مساحتك تبدأ من هنا • بيع • شراء • إيجار',
              style: TextStyle(color: AqarakColors.gold, fontSize: 14)),
          const SizedBox(height: 18),
          TextField(
            controller: searchCtrl,
            textInputAction: TextInputAction.search,
            onSubmitted: (v) {
              query = v;
              _reload();
            },
            decoration: InputDecoration(
              hintText: 'ابحث بالحي أو المدينة أو عنوان الإعلان',
              prefixIcon: const Icon(Icons.search),
              suffixIcon: query.isEmpty
                  ? null
                  : IconButton(
                      icon: const Icon(Icons.close),
                      onPressed: () {
                        searchCtrl.clear();
                        query = '';
                        _reload();
                      }),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(14),
                borderSide: BorderSide.none,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _filters() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 4),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              for (final e in {'all': 'الكل', ...listingTypes}.entries)
                Padding(
                  padding: const EdgeInsetsDirectional.only(end: 8),
                  child: ChoiceChip(
                    label: Text(e.value),
                    selected: listingFilter == e.key,
                    selectedColor: AqarakColors.petrol,
                    labelStyle: TextStyle(
                        color: listingFilter == e.key
                            ? Colors.white
                            : AqarakColors.petrol),
                    onSelected: (_) {
                      listingFilter = e.key;
                      _reload();
                    },
                  ),
                ),
            ],
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              Expanded(
                child: _dropdown('المدينة', cityFilter,
                    {for (final c in saudiCities) c: c}, (v) {
                  cityFilter = v;
                  _reload();
                }),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: _dropdown('نوع العقار', propertyFilter, propertyTypes,
                    (v) {
                  propertyFilter = v;
                  _reload();
                }),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _dropdown(String hint, String? value, Map<String, String> options,
      ValueChanged<String?> onChanged) {
    return DropdownButtonFormField<String?>(
      initialValue: value,
      isExpanded: true,
      decoration: InputDecoration(
        labelText: hint,
        isDense: true,
        contentPadding:
            const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      ),
      items: [
        const DropdownMenuItem(value: null, child: Text('الكل')),
        for (final e in options.entries)
          DropdownMenuItem(value: e.key, child: Text(e.value)),
      ],
      onChanged: onChanged,
    );
  }
}
