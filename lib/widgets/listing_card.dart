import 'package:material_ui/material_ui.dart';

import '../config.dart';
import '../screens/listing_detail_screen.dart';

class ListingCard extends StatelessWidget {
  final Map<String, dynamic> item;
  final String? imageUrl;
  const ListingCard({super.key, required this.item, this.imageUrl});

  @override
  Widget build(BuildContext context) {
    final rooms = item['rooms'] as int?;
    final area = item['area'];
    return Card(
      color: Colors.white,
      elevation: 0,
      clipBehavior: Clip.antiAlias,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(color: AqarakColors.petrol.withValues(alpha: 0.12)),
      ),
      child: InkWell(
        onTap: () => Navigator.push(
          context,
          MaterialPageRoute(builder: (_) => ListingDetailScreen(item: item)),
        ),
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Row(
            children: [
              ClipRRect(
                borderRadius: BorderRadius.circular(12),
                child: Container(
                  width: 90,
                  height: 90,
                  color: AqarakColors.petrol.withValues(alpha: 0.08),
                  child: imageUrl != null
                      ? Image.network(imageUrl!, fit: BoxFit.cover)
                      : Icon(propertyIcon(item['property_type']),
                          size: 40, color: AqarakColors.petrol),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Wrap(
                      spacing: 6,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        _badge(listingTypeName(item['listing_type'])),
                        if (item['is_verified'] == true)
                          const Icon(Icons.verified,
                              size: 16, color: AqarakColors.petrol),
                        Text(
                          '${cityName(item['city'])}${item['district'] != null ? ' - ${item['district']}' : ''}',
                          style:
                              const TextStyle(fontSize: 12, color: Colors.grey),
                        ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    Text(item['title'] ?? '',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                            fontWeight: FontWeight.bold, fontSize: 15)),
                    const SizedBox(height: 4),
                    Text(
                      formatPrice(item['price'],
                          listingType: item['listing_type'],
                          rentPeriod: item['rent_period']),
                      style: const TextStyle(
                          color: AqarakColors.petrol,
                          fontWeight: FontWeight.bold),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      [
                        propertyTypeName(item['property_type']),
                        if (rooms != null && rooms > 0)
                          tr('$rooms غرف', '$rooms rooms'),
                        if (area != null)
                          '${(area as num).round()} ${tr('م²', 'm²')}',
                      ].join(' • '),
                      style: const TextStyle(fontSize: 12, color: Colors.grey),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _badge(String text) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
        decoration: BoxDecoration(
          color: AqarakColors.gold.withValues(alpha: 0.2),
          borderRadius: BorderRadius.circular(8),
        ),
        child: Text(text,
            style:
                const TextStyle(fontSize: 12, color: AqarakColors.goldDark)),
      );
}
