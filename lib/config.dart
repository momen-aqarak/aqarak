import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

SupabaseClient get supabase => Supabase.instance.client;

// إعدادات الربط مع Supabase
// المفتاح ده "Publishable" ومسموح يكون جوه التطبيق، والحماية بتتم من صلاحيات RLS.
// ممنوع تحط هنا أي مفتاح "Secret".
const supabaseUrl = 'https://cbuirizjopbmsbbxjroe.supabase.co';
const supabasePublishableKey = 'sb_publishable_uk3aQyCPNSAj7PxlaSnpcA_nFtMBZjG';

// ===================== اللغة (عربي / English) =====================
final appLang = ValueNotifier<String>('ar');
bool get isEn => appLang.value == 'en';

/// النص بالعربي والإنجليزي، والتطبيق بيعرض حسب اللغة المختارة
String tr(String ar, String en) => isEn ? en : ar;

Future<void> loadLang() async {
  final prefs = await SharedPreferences.getInstance();
  appLang.value = prefs.getString('lang') ?? 'ar';
}

Future<void> setLang(String lang) async {
  appLang.value = lang;
  final prefs = await SharedPreferences.getInstance();
  await prefs.setString('lang', lang);
}

/// زرار تبديل اللغة
class LangButton extends StatelessWidget {
  final Color color;
  const LangButton({super.key, this.color = Colors.white});

  @override
  Widget build(BuildContext context) {
    return TextButton(
      onPressed: () => setLang(isEn ? 'ar' : 'en'),
      child: Text(isEn ? 'عربي' : 'English',
          style: TextStyle(color: color, fontWeight: FontWeight.bold)),
    );
  }
}

// ألوان هوية عقارك المعتمدة
class AqarakColors {
  static const petrol = Color(0xFF105B50); // أخضر بترولي
  static const ivory = Color(0xFFF7F5EF); // أبيض عاجي
  static const gold = Color(0xFFC6A46A); // ذهبي هادئ
  static const goldDark = Color(0xFF7A5F2E);
}

// ===================== القوائم الثابتة =====================
// المفتاح = القيمة في قاعدة البيانات، والقيمة = [عربي، إنجليزي]
const _listingTypes = {
  'sale': ['للبيع', 'For sale'],
  'rent': ['للإيجار', 'For rent'],
  'wanted': ['طلبات شراء', 'Buy requests'],
};

const _propertyTypes = {
  'apartment': ['شقة', 'Apartment'],
  'villa': ['فيلا', 'Villa'],
  'land': ['أرض', 'Land'],
  'building': ['عمارة', 'Building'],
  'shop': ['محل', 'Shop'],
  'office': ['مكتب', 'Office'],
  'warehouse': ['مستودع', 'Warehouse'],
  'farm': ['مزرعة', 'Farm'],
  'rest_house': ['استراحة', 'Rest house'],
  'other': ['أخرى', 'Other'],
};

const _rentPeriods = {
  'yearly': ['سنوي', 'Yearly'],
  'monthly': ['شهري', 'Monthly'],
  'daily': ['يومي', 'Daily'],
};

// المميزات والمدن بتتحفظ في قاعدة البيانات بالعربي
const _features = {
  'مكيفات': 'Air conditioning',
  'مطبخ راكب': 'Fitted kitchen',
  'مصعد': 'Elevator',
  'موقف سيارة': 'Parking',
  'مسبح': 'Pool',
  'حديقة': 'Garden',
  'غرفة خادمة': 'Maid room',
  'مؤثثة': 'Furnished',
  'قريب من مسجد': 'Near a mosque',
  'قريب من مدارس': 'Near schools',
};

const _cities = {
  'الرياض': 'Riyadh',
  'جدة': 'Jeddah',
  'مكة المكرمة': 'Makkah',
  'المدينة المنورة': 'Madinah',
  'الدمام': 'Dammam',
  'الخبر': 'Khobar',
  'الطائف': 'Taif',
  'تبوك': 'Tabuk',
  'أبها': 'Abha',
  'بريدة': 'Buraydah',
  'حائل': 'Hail',
  'جازان': 'Jazan',
  'نجران': 'Najran',
  'الأحساء': 'Al Ahsa',
  'ينبع': 'Yanbu',
};

List<String> get listingTypeKeys => _listingTypes.keys.toList();
List<String> get propertyTypeKeys => _propertyTypes.keys.toList();
List<String> get rentPeriodKeys => _rentPeriods.keys.toList();
List<String> get propertyFeatures => _features.keys.toList();
List<String> get saudiCities => _cities.keys.toList();

String _pick(List<String>? v) => v == null ? '' : (isEn ? v[1] : v[0]);
String listingTypeName(String? k) => _pick(_listingTypes[k]);
String propertyTypeName(String? k) => _pick(_propertyTypes[k]);
String rentPeriodName(String? k) => _pick(_rentPeriods[k]);
String featureName(String f) => isEn ? (_features[f] ?? f) : f;
String cityName(String? c) => c == null ? '' : (isEn ? (_cities[c] ?? c) : c);

IconData propertyIcon(String? type) {
  switch (type) {
    case 'villa':
      return Icons.villa;
    case 'land':
      return Icons.landscape;
    case 'building':
      return Icons.business;
    case 'shop':
      return Icons.storefront;
    case 'office':
      return Icons.work_outline;
    case 'warehouse':
      return Icons.warehouse;
    case 'farm':
      return Icons.agriculture;
    case 'rest_house':
      return Icons.cabin;
    default:
      return Icons.apartment;
  }
}

String formatPrice(num? price, {String? listingType, String? rentPeriod}) {
  if (price == null) return '';
  final s = price.round().toString().replaceAllMapped(
      RegExp(r'(\d)(?=(\d{3})+$)'), (m) => '${m[1]},');
  final cur = tr('ريال', 'SAR');
  if (listingType == 'rent') {
    final p = rentPeriodName(rentPeriod ?? 'yearly');
    return '$s $cur / $p';
  }
  if (listingType == 'wanted') return '${tr('الميزانية', 'Budget')}: $s $cur';
  return '$s $cur';
}
