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
                        tr('تعذر تحميل الإعلانات، تأكد من الاتصال بالإنترنت',
                            'Could not load listings. Check your internet connection.'),
                        action: TextButton(
                            onPressed: _reload,
                            child: Text(tr('إعادة المحاولة', 'Try again')))),
                  );
                }
                final items = snap.data!;
                if (items.isEmpty) {
                  return SliverFillRemaining(
                    child: _message(Icons.home_work_outlined,
                        tr('لا توجد إعلانات مطابقة حاليًا\nكن أول من يضيف عقاره على عقارك',
                            'No matching listings yet\nBe the first to add your property on Aqarak')),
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
          Row(
            children: [
              const Icon(Icons.home_work_rounded,
                  color: AqarakColors.gold, size: 34),
              const SizedBox(width: 10),
              Text(tr('عقارك', 'Aqarak'),
                  style: const TextStyle(
                      color: Colors.white,
                      fontSize: 28,
                      fontWeight: FontWeight.bold)),
              const Spacer(),
              const LangButton(),
            ],
          ),
          const SizedBox(height: 4),
          Text(
              tr('مساحتك تبدأ من هنا • بيع • شراء • إيجار',
                  'Your space starts here • Buy • Sell • Rent'),
              style: const TextStyle(color: AqarakColors.gold, fontSize: 14)),
          const SizedBox(height: 18),
          TextField(
            controller: searchCtrl,
            textInputAction: TextInputAction.search,
            onSubmitted: (v) {
              query = v;
              _reload();
            },
            decoration: InputDecoration(
              hintText: tr('ابحث بالحي أو المدينة أو عنوان الإعلان',
                  'Search by district, city or title'),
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
          Wrap(
            runSpacing: 6,
            children: [
              for (final e in {
                'all': tr('الكل', 'All'),
                for (final k in listingTypeKeys) k: listingTypeName(k),
              }.entries)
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
                child: _dropdown(tr('المدينة', 'City'), cityFilter,
                    {for (final c in saudiCities) c: cityName(c)}, (v) {
                  cityFilter = v;
                  _reload();
                }),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: _dropdown(
                    tr('نوع العقار', 'Property type'),
                    propertyFilter,
                    {for (final k in propertyTypeKeys) k: propertyTypeName(k)},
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
        DropdownMenuItem(value: null, child: Text(tr('الكل', 'All'))),
        for (final e in options.entries)
          DropdownMenuItem(value: e.key, child: Text(e.value)),
      ],
      onChanged: onChanged,
    );
  }
}
