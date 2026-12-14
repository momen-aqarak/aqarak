import 'package:material_ui/material_ui.dart';
import 'package:url_launcher/url_launcher.dart';

import '../config.dart';
import 'auth_screen.dart';

class ListingDetailScreen extends StatefulWidget {
  final Map<String, dynamic> item;
  const ListingDetailScreen({super.key, required this.item});

  @override
  State<ListingDetailScreen> createState() => _ListingDetailScreenState();
}

class _ListingDetailScreenState extends State<ListingDetailScreen> {
  bool favorite = false;
  List<String> images = [];

  Map<String, dynamic> get item => widget.item;

  @override
  void initState() {
    super.initState();
    _init();
  }

  Future<void> _init() async {
    try {
      await supabase.rpc('increment_views', params: {'p_id': item['id']});
      final imgs = await supabase
          .from('property_images')
          .select('image_url')
          .eq('property_id', item['id'])
          .order('sort_order');
      final user = supabase.auth.currentUser;
      bool fav = false;
      if (user != null) {
        final f = await supabase
            .from('favorites')
            .select('property_id')
            .eq('user_id', user.id)
            .eq('property_id', item['id']);
        fav = (f as List).isNotEmpty;
      }
      if (!mounted) return;
      setState(() {
        images = [for (final r in imgs) r['image_url'] as String];
        favorite = fav;
      });
    } catch (_) {}
  }

  Future<void> _toggleFavorite() async {
    var user = supabase.auth.currentUser;
    if (user == null) {
      final ok = await Navigator.push<bool>(
          context, MaterialPageRoute(builder: (_) => const AuthScreen()));
      if (ok != true) return;
      user = supabase.auth.currentUser;
      if (user == null) return;
    }
    if (favorite) {
      await supabase
          .from('favorites')
          .delete()
          .eq('user_id', user.id)
          .eq('property_id', item['id']);
    } else {
      await supabase
          .from('favorites')
          .insert({'user_id': user.id, 'property_id': item['id']});
    }
    if (mounted) setState(() => favorite = !favorite);
  }

  String _intlPhone(String phone) {
    var p = phone.replaceAll(RegExp(r'[^0-9]'), '');
    if (p.startsWith('05')) p = '966${p.substring(1)}';
    if (p.startsWith('5') && p.length == 9) p = '966$p';
    return p;
  }

  Future<void> _call() async {
    final phone = item['contact_phone'] as String?;
    if (phone == null) return;
    await launchUrl(Uri.parse('tel:$phone'));
  }

  Future<void> _whatsapp() async {
    final phone = (item['whatsapp'] ?? item['contact_phone']) as String?;
    if (phone == null) return;
    final text = Uri.encodeComponent(
        tr('السلام عليكم، بخصوص إعلانك على عقارك: ',
                'Hello, about your listing on Aqarak: ') +
            (item['title'] ?? '').toString());
    await launchUrl(Uri.parse('https://wa.me/${_intlPhone(phone)}?text=$text'),
        mode: LaunchMode.externalApplication);
  }

  @override
  Widget build(BuildContext context) {
    final features = List<String>.from(item['features'] ?? const []);
    final hasPhone = item['contact_phone'] != null || item['whatsapp'] != null;
    return Scaffold(
      appBar: AppBar(
        backgroundColor: AqarakColors.petrol,
        foregroundColor: Colors.white,
        title: Text(propertyTypeName(item['property_type'])),
        actions: [
          IconButton(
            onPressed: _toggleFavorite,
            icon: Icon(favorite ? Icons.favorite : Icons.favorite_border,
                color: favorite ? AqarakColors.gold : Colors.white),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.only(bottom: 100),
        children: [
          _gallery(),
          Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Chip(
                      label: Text(listingTypeName(item['listing_type'])),
                      backgroundColor: AqarakColors.gold.withValues(alpha: 0.2),
                    ),
                    const SizedBox(width: 8),
                    if (item['is_verified'] == true)
                      Chip(
                        avatar: const Icon(Icons.verified,
                            size: 18, color: AqarakColors.petrol),
                        label: Text(tr('موثّق', 'Verified')),
                      ),
                  ],
                ),
                const SizedBox(height: 8),
                Text(item['title'] ?? '',
                    style: const TextStyle(
                        fontSize: 20, fontWeight: FontWeight.bold)),
                const SizedBox(height: 6),
                Text(
                  formatPrice(item['price'],
                      listingType: item['listing_type'],
                      rentPeriod: item['rent_period']),
                  style: const TextStyle(
                      fontSize: 20,
                      color: AqarakColors.petrol,
                      fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 6),
                Row(children: [
                  const Icon(Icons.location_on, size: 18, color: Colors.grey),
                  Text(
                      '${cityName(item['city'])}${item['district'] != null ? ' - ${item['district']}' : ''}'),
                ]),
                const Divider(height: 28),
                Wrap(
                  spacing: 10,
                  runSpacing: 10,
                  children: [
                    if (item['area'] != null)
                      _spec(Icons.square_foot,
                          '${(item['area'] as num).round()} ${tr('م²', 'm²')}'),
                    if ((item['rooms'] ?? 0) > 0)
                      _spec(Icons.bed_outlined, tr('${item['rooms']} غرف', '${item['rooms']} rooms')),
                    if ((item['bathrooms'] ?? 0) > 0)
                      _spec(Icons.bathtub_outlined,
                          tr('${item['bathrooms']} دورات مياه', '${item['bathrooms']} baths')),
                    _spec(Icons.visibility_outlined,
                        tr('${item['views_count'] ?? 0} مشاهدة', '${item['views_count'] ?? 0} views')),
                  ],
                ),
                if ((item['description'] ?? '').toString().isNotEmpty) ...[
                  const SizedBox(height: 20),
                  Text(tr('الوصف', 'Description'),
                      style: const TextStyle(
                          fontSize: 16, fontWeight: FontWeight.bold)),
                  const SizedBox(height: 6),
                  Text(item['description'],
                      style: const TextStyle(height: 1.7)),
                ],
                if (features.isNotEmpty) ...[
                  const SizedBox(height: 20),
                  Text(tr('المميزات', 'Features'),
                      style: const TextStyle(
                          fontSize: 16, fontWeight: FontWeight.bold)),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      for (final f in features)
                        Chip(
                          avatar: const Icon(Icons.check,
                              size: 16, color: AqarakColors.petrol),
                          label: Text(featureName(f)),
                          backgroundColor: Colors.white,
                        ),
                    ],
                  ),
                ],
                const SizedBox(height: 20),
                if (item['listing_type'] != 'wanted') _regaBox(),
              ],
            ),
          ),
        ],
      ),
      bottomSheet: hasPhone
          ? SafeArea(
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: Row(
                  children: [
                    if (item['contact_phone'] != null)
                      Expanded(
                        child: FilledButton.icon(
                          style: FilledButton.styleFrom(
                              backgroundColor: AqarakColors.petrol,
                              padding:
                                  const EdgeInsets.symmetric(vertical: 14)),
                          onPressed: _call,
                          icon: const Icon(Icons.call),
                          label: Text(tr('اتصال', 'Call')),
                        ),
                      ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: FilledButton.icon(
                        style: FilledButton.styleFrom(
                            backgroundColor: const Color(0xFF25D366),
                            padding: const EdgeInsets.symmetric(vertical: 14)),
                        onPressed: _whatsapp,
                        icon: const Icon(Icons.chat),
                        label: Text(tr('واتساب', 'WhatsApp')),
                      ),
                    ),
                  ],
                ),
              ),
            )
          : null,
    );
  }

  Widget _gallery() {
    if (images.isEmpty) {
      return Container(
        height: 200,
        color: AqarakColors.petrol.withValues(alpha: 0.08),
        child: Icon(propertyIcon(item['property_type']),
            size: 90, color: AqarakColors.petrol),
      );
    }
    return SizedBox(
      height: 240,
      child: PageView(
        children: [
          for (final url in images) Image.network(url, fit: BoxFit.cover),
        ],
      ),
    );
  }

  Widget _spec(IconData icon, String text) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(10),
          border:
              Border.all(color: AqarakColors.petrol.withValues(alpha: 0.15)),
        ),
        child: Row(mainAxisSize: MainAxisSize.min, children: [
          Icon(icon, size: 18, color: AqarakColors.petrol),
          const SizedBox(width: 6),
          Text(text),
        ]),
      );

  // بيانات الإعلان المطلوبة من الهيئة العامة للعقار
  Widget _regaBox() {
    String expiry = item['ad_license_expiry']?.toString() ?? '-';
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AqarakColors.gold.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AqarakColors.gold.withValues(alpha: 0.5)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(children: [
            const Icon(Icons.policy_outlined, color: AqarakColors.goldDark),
            const SizedBox(width: 6),
            Text(tr('بيانات ترخيص الإعلان', 'Ad license details'),
                style: const TextStyle(
                    fontWeight: FontWeight.bold, color: AqarakColors.goldDark)),
          ]),
          const SizedBox(height: 10),
          _row(tr('المعلن', 'Advertiser'), item['advertiser_name'] ?? '-'),
          _row(tr('رقم ترخيص الإعلان', 'Ad license no.'), item['ad_license_no'] ?? '-'),
          _row(tr('تاريخ انتهاء الترخيص', 'License expiry'), expiry),
          _row(tr('رقم رخصة فال', 'FAL license no.'), item['advertiser_fal_no'] ?? '-'),
        ],
      ),
    );
  }

  Widget _row(String k, String v) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 3),
        child: Row(children: [
          SizedBox(
              width: 150,
              child: Text(k, style: const TextStyle(color: Colors.black54))),
          Expanded(
              child: Text(v,
                  style: const TextStyle(fontWeight: FontWeight.w600))),
        ]),
      );
}
