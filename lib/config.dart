import 'package:material_ui/material_ui.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

SupabaseClient get supabase => Supabase.instance.client;

// إعدادات الربط مع Supabase
// المفتاح ده "Publishable" ومسموح يكون جوه التطبيق، والحماية بتتم من صلاحيات RLS.
// ممنوع تحط هنا أي مفتاح "Secret".
const supabaseUrl = 'https://cbuirizjopbmsbbxjroe.supabase.co';
const supabasePublishableKey = 'sb_publishable_uk3aQyCPNSAj7PxlaSnpcA_nFtMBZjG';

// ألوان هوية عقارك المعتمدة
class AqarakColors {
  static const petrol = Color(0xFF105B50); // أخضر بترولي
  static const ivory = Color(0xFFF7F5EF); // أبيض عاجي
  static const gold = Color(0xFFC6A46A); // ذهبي هادئ
  static const goldDark = Color(0xFF7A5F2E);
}

// القوائم الثابتة (القيمة في قاعدة البيانات : الاسم بالعربي)
const listingTypes = {'sale': 'بيع', 'rent': 'إيجار'};

const propertyTypes = {
  'apartment': 'شقة',
  'villa': 'فيلا',
  'land': 'أرض',
  'building': 'عمارة',
  'shop': 'محل',
  'office': 'مكتب',
  'warehouse': 'مستودع',
  'farm': 'مزرعة',
  'rest_house': 'استراحة',
  'other': 'أخرى',
};

const rentPeriods = {'yearly': 'سنوي', 'monthly': 'شهري', 'daily': 'يومي'};

const propertyFeatures = [
  'مكيفات',
  'مطبخ راكب',
  'مصعد',
  'موقف سيارة',
  'مسبح',
  'حديقة',
  'غرفة خادمة',
  'مؤثثة',
  'قريب من مسجد',
  'قريب من مدارس',
];

const saudiCities = [
  'الرياض',
  'جدة',
  'مكة المكرمة',
  'المدينة المنورة',
  'الدمام',
  'الخبر',
  'الطائف',
  'تبوك',
  'أبها',
  'بريدة',
  'حائل',
  'جازان',
  'نجران',
  'الأحساء',
  'ينبع',
];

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
  if (listingType == 'rent') {
    final p = rentPeriods[rentPeriod] ?? 'سنوي';
    return '$s ريال / $p';
  }
  return '$s ريال';
}
