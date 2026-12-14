import 'package:material_ui/material_ui.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../config.dart';

class AddListingScreen extends StatefulWidget {
  const AddListingScreen({super.key});

  @override
  State<AddListingScreen> createState() => _AddListingScreenState();
}

class _AddListingScreenState extends State<AddListingScreen> {
  final formKey = GlobalKey<FormState>();
  final title = TextEditingController();
  final description = TextEditingController();
  final price = TextEditingController();
  final area = TextEditingController();
  final rooms = TextEditingController();
  final baths = TextEditingController();
  final district = TextEditingController();
  final phone = TextEditingController();
  final whatsapp = TextEditingController();
  final adLicense = TextEditingController();
  final falLicense = TextEditingController();

  String listingType = 'sale';
  String propertyType = 'apartment';
  String rentPeriod = 'yearly';
  String city = 'جدة';
  DateTime? adExpiry;
  final Set<String> features = {};
  bool saving = false;
  bool needsFal = false;

  @override
  void initState() {
    super.initState();
    _loadProfile();
  }

  Future<void> _loadProfile() async {
    final user = supabase.auth.currentUser;
    if (user == null) return;
    final p = await supabase
        .from('profiles')
        .select('phone, fal_license_no')
        .eq('id', user.id)
        .maybeSingle();
    if (!mounted || p == null) return;
    setState(() {
      needsFal = p['fal_license_no'] == null;
      if (p['phone'] != null) phone.text = p['phone'];
    });
  }

  int? _int(TextEditingController c) =>
      c.text.trim().isEmpty ? null : int.tryParse(c.text.trim());

  Future<void> _save({required bool publish}) async {
    if (!formKey.currentState!.validate()) return;
    if (publish && (adLicense.text.trim().isEmpty || adExpiry == null)) {
      _snack('للنشر لازم تكتب رقم ترخيص الإعلان وتاريخ انتهائه من منصة الهيئة العامة للعقار. تقدر تحفظه مسودة دلوقتي.');
      return;
    }
    setState(() => saving = true);
    try {
      final user = supabase.auth.currentUser!;
      if (needsFal && falLicense.text.trim().isNotEmpty) {
        await supabase
            .from('profiles')
            .update({'fal_license_no': falLicense.text.trim()}).eq('id', user.id);
      }
      await supabase.from('properties').insert({
        'owner_id': user.id,
        'title': title.text.trim(),
        'description': description.text.trim(),
        'listing_type': listingType,
        'property_type': propertyType,
        'rent_period': listingType == 'rent' ? rentPeriod : null,
        'price': num.parse(price.text.trim()),
        'area': area.text.trim().isEmpty ? null : num.tryParse(area.text.trim()),
        'rooms': _int(rooms),
        'bathrooms': _int(baths),
        'city': city,
        'district': district.text.trim().isEmpty ? null : district.text.trim(),
        'contact_phone': phone.text.trim().isEmpty ? null : phone.text.trim(),
        'whatsapp': whatsapp.text.trim().isEmpty ? null : whatsapp.text.trim(),
        'features': features.toList(),
        'ad_license_no':
            adLicense.text.trim().isEmpty ? null : adLicense.text.trim(),
        'ad_license_expiry': adExpiry?.toIso8601String().substring(0, 10),
        'status': publish ? 'published' : 'draft',
      });
      if (!mounted) return;
      _snack(publish ? 'تم نشر إعلانك بنجاح 🎉' : 'تم حفظ الإعلان كمسودة');
      Navigator.pop(context, true);
    } on PostgrestException catch (e) {
      if (e.message.contains('row-level security')) {
        _snack('اشتراكك منتهي. جدد الاشتراك علشان تقدر تضيف إعلانات.');
      } else {
        _snack('تعذر الحفظ: ${e.message}');
      }
    } catch (e) {
      _snack('حصلت مشكلة، حاول تاني');
    } finally {
      if (mounted) setState(() => saving = false);
    }
  }

  void _snack(String m) =>
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(m)));

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        backgroundColor: AqarakColors.petrol,
        foregroundColor: Colors.white,
        title: const Text('أضف عقارك'),
      ),
      body: Form(
        key: formKey,
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            _section('نوع الإعلان'),
            SegmentedButton<String>(
              segments: [
                for (final e in listingTypes.entries)
                  ButtonSegment(value: e.key, label: Text(e.value)),
              ],
              selected: {listingType},
              onSelectionChanged: (s) => setState(() => listingType = s.first),
            ),
            if (listingType == 'rent') ...[
              const SizedBox(height: 10),
              SegmentedButton<String>(
                segments: [
                  for (final e in rentPeriods.entries)
                    ButtonSegment(value: e.key, label: Text(e.value)),
                ],
                selected: {rentPeriod},
                onSelectionChanged: (s) => setState(() => rentPeriod = s.first),
              ),
            ],
            const SizedBox(height: 12),
            DropdownButtonFormField<String>(
              initialValue: propertyType,
              decoration: const InputDecoration(labelText: 'نوع العقار'),
              items: [
                for (final e in propertyTypes.entries)
                  DropdownMenuItem(value: e.key, child: Text(e.value)),
              ],
              onChanged: (v) => setState(() => propertyType = v!),
            ),
            _section('بيانات العقار'),
            _field(title, 'عنوان الإعلان', required: true,
                hint: 'مثال: شقة 4 غرف بحي الروضة'),
            _field(description, 'الوصف', lines: 4),
            Row(children: [
              Expanded(
                  child: _field(price, 'السعر (ريال)',
                      required: true, number: true)),
              const SizedBox(width: 10),
              Expanded(child: _field(area, 'المساحة (م²)', number: true)),
            ]),
            Row(children: [
              Expanded(child: _field(rooms, 'عدد الغرف', number: true)),
              const SizedBox(width: 10),
              Expanded(child: _field(baths, 'دورات المياه', number: true)),
            ]),
            _section('الموقع'),
            DropdownButtonFormField<String>(
              initialValue: city,
              decoration: const InputDecoration(labelText: 'المدينة'),
              items: [
                for (final c in saudiCities)
                  DropdownMenuItem(value: c, child: Text(c)),
              ],
              onChanged: (v) => setState(() => city = v!),
            ),
            const SizedBox(height: 12),
            _field(district, 'الحي'),
            _section('المميزات'),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final f in propertyFeatures)
                  FilterChip(
                    label: Text(f),
                    selected: features.contains(f),
                    selectedColor: AqarakColors.gold.withValues(alpha: 0.35),
                    onSelected: (v) => setState(
                        () => v ? features.add(f) : features.remove(f)),
                  ),
              ],
            ),
            _section('التواصل'),
            _field(phone, 'رقم الجوال للاتصال', phoneField: true),
            _field(whatsapp, 'رقم الواتساب (لو مختلف)', phoneField: true),
            _section('ترخيص الإعلان (الهيئة العامة للعقار)'),
            Container(
              padding: const EdgeInsets.all(12),
              margin: const EdgeInsets.only(bottom: 12),
              decoration: BoxDecoration(
                color: AqarakColors.gold.withValues(alpha: 0.12),
                borderRadius: BorderRadius.circular(10),
              ),
              child: const Text(
                'نظام الهيئة العامة للعقار بيلزم كل إعلان عقاري بترخيص إعلان ساري. '
                'تقدر تطلع الترخيص من منصة الهيئة، وتكتب رقمه وتاريخ انتهائه هنا. '
                'الإعلان هيختفي من التطبيق لوحده لما الترخيص ينتهي.',
                style: TextStyle(height: 1.6, fontSize: 13),
              ),
            ),
            _field(adLicense, 'رقم ترخيص الإعلان', number: true),
            OutlinedButton.icon(
              icon: const Icon(Icons.event),
              label: Text(adExpiry == null
                  ? 'تاريخ انتهاء ترخيص الإعلان'
                  : 'ينتهي في: ${adExpiry!.toIso8601String().substring(0, 10)}'),
              onPressed: () async {
                final now = DateTime.now();
                final d = await showDatePicker(
                  context: context,
                  firstDate: now,
                  lastDate: DateTime(now.year + 3),
                  initialDate: now.add(const Duration(days: 90)),
                );
                if (d != null) setState(() => adExpiry = d);
              },
            ),
            if (needsFal) ...[
              const SizedBox(height: 12),
              _field(falLicense, 'رقم رخصة فال (للوسيط أو المكتب)',
                  number: true),
            ],
            const SizedBox(height: 24),
            FilledButton.icon(
              style: FilledButton.styleFrom(
                  backgroundColor: AqarakColors.petrol,
                  padding: const EdgeInsets.symmetric(vertical: 14)),
              onPressed: saving ? null : () => _save(publish: true),
              icon: const Icon(Icons.publish),
              label: const Text('نشر الإعلان'),
            ),
            const SizedBox(height: 10),
            OutlinedButton(
              onPressed: saving ? null : () => _save(publish: false),
              child: const Text('حفظ كمسودة'),
            ),
            const SizedBox(height: 30),
          ],
        ),
      ),
    );
  }

  Widget _section(String t) => Padding(
        padding: const EdgeInsets.only(top: 18, bottom: 10),
        child: Text(t,
            style: const TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.bold,
                color: AqarakColors.petrol)),
      );

  Widget _field(TextEditingController c, String label,
      {bool required = false,
      bool number = false,
      bool phoneField = false,
      int lines = 1,
      String? hint}) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: TextFormField(
        controller: c,
        maxLines: lines,
        keyboardType: phoneField
            ? TextInputType.phone
            : number
                ? TextInputType.number
                : TextInputType.text,
        decoration: InputDecoration(labelText: label, hintText: hint),
        validator: (v) {
          final s = (v ?? '').trim();
          if (required && s.isEmpty) return 'مطلوب';
          if (number && s.isNotEmpty && num.tryParse(s) == null) {
            return 'اكتب أرقام إنجليزي بس';
          }
          if (phoneField && s.isNotEmpty &&
              !RegExp(r'^(05|9665|\+9665)[0-9]{8}$').hasMatch(s)) {
            return 'اكتب رقم جوال سعودي صحيح مثل 05xxxxxxxx';
          }
          return null;
        },
      ),
    );
  }
}
