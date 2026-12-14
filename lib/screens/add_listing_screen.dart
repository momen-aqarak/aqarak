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
    if (publish &&
        !isWanted &&
        (adLicense.text.trim().isEmpty || adExpiry == null)) {
      _snack(tr(
          'للنشر لازم تكتب رقم ترخيص الإعلان وتاريخ انتهائه من منصة الهيئة العامة للعقار. تقدر تحفظه مسودة دلوقتي.',
          'To publish, enter the ad license number and its expiry date from the REGA platform. You can save it as a draft for now.'));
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
        'ad_license_no': isWanted || adLicense.text.trim().isEmpty
            ? null
            : adLicense.text.trim(),
        'ad_license_expiry':
            isWanted ? null : adExpiry?.toIso8601String().substring(0, 10),
        'status': publish ? 'published' : 'draft',
      });
      if (!mounted) return;
      _snack(publish
          ? tr('تم نشر إعلانك بنجاح 🎉', 'Your listing is published 🎉')
          : tr('تم حفظ الإعلان كمسودة', 'Saved as a draft'));
      Navigator.pop(context, true);
    } on PostgrestException catch (e) {
      if (e.message.contains('row-level security')) {
        _snack(tr('اشتراكك منتهي. جدد الاشتراك علشان تقدر تضيف إعلانات.',
            'Your subscription has ended. Renew it to add listings.'));
      } else {
        _snack('${tr('تعذر الحفظ', 'Could not save')}: ${e.message}');
      }
    } catch (e) {
      _snack(tr('حصلت مشكلة، حاول تاني', 'Something went wrong, try again'));
    } finally {
      if (mounted) setState(() => saving = false);
    }
  }

  bool get isWanted => listingType == 'wanted';

  void _snack(String m) =>
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(m)));

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        backgroundColor: AqarakColors.petrol,
        foregroundColor: Colors.white,
        title: Text(tr('أضف إعلان', 'Add listing')),
      ),
      body: Form(
        key: formKey,
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            _section(tr('نوع الإعلان', 'Listing type')),
            SegmentedButton<String>(
              segments: [
                for (final k in listingTypeKeys)
                  ButtonSegment(value: k, label: Text(listingTypeName(k))),
              ],
              selected: {listingType},
              onSelectionChanged: (s) => setState(() => listingType = s.first),
            ),
            if (listingType == 'rent') ...[
              const SizedBox(height: 10),
              SegmentedButton<String>(
                segments: [
                  for (final k in rentPeriodKeys)
                    ButtonSegment(value: k, label: Text(rentPeriodName(k))),
                ],
                selected: {rentPeriod},
                onSelectionChanged: (s) => setState(() => rentPeriod = s.first),
              ),
            ],
            if (isWanted) ...[
              const SizedBox(height: 10),
              Text(
                tr('اكتب العقار اللي بتدور عليه وميزانيتك، والملاك والمكاتب هيتواصلوا معاك.',
                    'Describe the property you are looking for and your budget. Owners and offices will contact you.'),
                style: const TextStyle(color: Colors.grey, height: 1.5),
              ),
            ],
            const SizedBox(height: 12),
            DropdownButtonFormField<String>(
              initialValue: propertyType,
              decoration:
                  InputDecoration(labelText: tr('نوع العقار', 'Property type')),
              items: [
                for (final k in propertyTypeKeys)
                  DropdownMenuItem(value: k, child: Text(propertyTypeName(k))),
              ],
              onChanged: (v) => setState(() => propertyType = v!),
            ),
            _section(isWanted
                ? tr('تفاصيل طلبك', 'Your request')
                : tr('بيانات العقار', 'Property details')),
            _field(title, tr('عنوان الإعلان', 'Title'),
                required: true,
                hint: isWanted
                    ? tr('مثال: مطلوب شقة 3 غرف في جدة', 'e.g. Looking for a 3-bedroom apartment in Jeddah')
                    : tr('مثال: شقة 4 غرف بحي الروضة', 'e.g. 4-bedroom apartment in Al Rawdah')),
            _field(description, tr('الوصف', 'Description'), lines: 4),
            Row(children: [
              Expanded(
                  child: _field(
                      price,
                      isWanted
                          ? tr('الميزانية (ريال)', 'Budget (SAR)')
                          : tr('السعر (ريال)', 'Price (SAR)'),
                      required: true,
                      number: true)),
              const SizedBox(width: 10),
              Expanded(child: _field(area, tr('المساحة (م²)', 'Area (m²)'), number: true)),
            ]),
            Row(children: [
              Expanded(child: _field(rooms, tr('عدد الغرف', 'Rooms'), number: true)),
              const SizedBox(width: 10),
              Expanded(child: _field(baths, tr('دورات المياه', 'Bathrooms'), number: true)),
            ]),
            _section(tr('الموقع', 'Location')),
            DropdownButtonFormField<String>(
              initialValue: city,
              decoration: InputDecoration(labelText: tr('المدينة', 'City')),
              items: [
                for (final c in saudiCities)
                  DropdownMenuItem(value: c, child: Text(cityName(c))),
              ],
              onChanged: (v) => setState(() => city = v!),
            ),
            const SizedBox(height: 12),
            _field(district, tr('الحي', 'District')),
            _section(tr('المميزات', 'Features')),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final f in propertyFeatures)
                  FilterChip(
                    label: Text(featureName(f)),
                    selected: features.contains(f),
                    selectedColor: AqarakColors.gold.withValues(alpha: 0.35),
                    onSelected: (v) => setState(
                        () => v ? features.add(f) : features.remove(f)),
                  ),
              ],
            ),
            _section(tr('التواصل', 'Contact')),
            _field(phone, tr('رقم الجوال للاتصال', 'Mobile number'),
                phoneField: true),
            _field(whatsapp,
                tr('رقم الواتساب (لو مختلف)', 'WhatsApp number (if different)'),
                phoneField: true),
            if (!isWanted) ...[
            _section(tr('ترخيص الإعلان (الهيئة العامة للعقار)',
                'Ad license (REGA)')),
            Container(
              padding: const EdgeInsets.all(12),
              margin: const EdgeInsets.only(bottom: 12),
              decoration: BoxDecoration(
                color: AqarakColors.gold.withValues(alpha: 0.12),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Text(
                tr(
                    'نظام الهيئة العامة للعقار بيلزم كل إعلان عقاري بترخيص إعلان ساري. '
                        'تقدر تطلع الترخيص من منصة الهيئة، وتكتب رقمه وتاريخ انتهائه هنا. '
                        'الإعلان هيختفي من التطبيق لوحده لما الترخيص ينتهي.',
                    'Saudi REGA rules require every property ad to have a valid ad license. '
                        'Get it from the REGA platform and enter its number and expiry date here. '
                        'The listing disappears automatically when the license expires.'),
                style: const TextStyle(height: 1.6, fontSize: 13),
              ),
            ),
            _field(adLicense, tr('رقم ترخيص الإعلان', 'Ad license number'),
                number: true),
            OutlinedButton.icon(
              icon: const Icon(Icons.event),
              label: Text(adExpiry == null
                  ? tr('تاريخ انتهاء ترخيص الإعلان', 'Ad license expiry date')
                  : '${tr('ينتهي في', 'Expires on')}: ${adExpiry!.toIso8601String().substring(0, 10)}'),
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
              _field(falLicense,
                  tr('رقم رخصة فال (للوسيط أو المكتب)', 'FAL license number (brokers/offices)'),
                  number: true),
            ],
            ],
            const SizedBox(height: 24),
            FilledButton.icon(
              style: FilledButton.styleFrom(
                  backgroundColor: AqarakColors.petrol,
                  padding: const EdgeInsets.symmetric(vertical: 14)),
              onPressed: saving ? null : () => _save(publish: true),
              icon: const Icon(Icons.publish),
              label: Text(tr('نشر الإعلان', 'Publish')),
            ),
            const SizedBox(height: 10),
            OutlinedButton(
              onPressed: saving ? null : () => _save(publish: false),
              child: Text(tr('حفظ كمسودة', 'Save as draft')),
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
          if (required && s.isEmpty) return tr('مطلوب', 'Required');
          if (number && s.isNotEmpty && num.tryParse(s) == null) {
            return tr('اكتب أرقام إنجليزي بس', 'Numbers only (0-9)');
          }
          if (phoneField && s.isNotEmpty &&
              !RegExp(r'^(05|9665|\+9665)[0-9]{8}$').hasMatch(s)) {
            return tr('اكتب رقم جوال سعودي صحيح مثل 05xxxxxxxx',
                'Enter a valid Saudi mobile like 05xxxxxxxx');
          }
          return null;
        },
      ),
    );
  }
}
