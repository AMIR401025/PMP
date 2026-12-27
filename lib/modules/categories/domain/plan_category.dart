/// Customizable subject category (e.g., University, Project, Event, Personal).
class PlanCategory {
  const PlanCategory({
    required this.id,
    required this.nameFa,
    required this.nameEn,
    required this.colorHex,
    required this.iconKey,
    this.isDefault = false,
    this.sortOrder = 0,
  });

  final String id;
  final String nameFa;
  final String nameEn;
  final int colorHex;
  final String iconKey;
  final bool isDefault;
  final int sortOrder;

  String localizedName(String lang) {
    if (lang == 'fa') {
      return nameFa.trim().isNotEmpty ? nameFa : nameEn;
    }
    return nameEn.trim().isNotEmpty ? nameEn : nameFa;
  }

  PlanCategory copyWith({
    String? id,
    String? nameFa,
    String? nameEn,
    int? colorHex,
    String? iconKey,
    bool? isDefault,
    int? sortOrder,
  }) {
    return PlanCategory(
      id: id ?? this.id,
      nameFa: nameFa ?? this.nameFa,
      nameEn: nameEn ?? this.nameEn,
      colorHex: colorHex ?? this.colorHex,
      iconKey: iconKey ?? this.iconKey,
      isDefault: isDefault ?? this.isDefault,
      sortOrder: sortOrder ?? this.sortOrder,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'nameFa': nameFa,
        'nameEn': nameEn,
        'colorHex': colorHex,
        'iconKey': iconKey,
        'isDefault': isDefault,
        'sortOrder': sortOrder,
      };

  factory PlanCategory.fromJson(Map<String, dynamic> json) {
    return PlanCategory(
      id: json['id'] as String? ?? '',
      nameFa: json['nameFa'] as String? ?? '',
      nameEn: json['nameEn'] as String? ?? '',
      colorHex: (json['colorHex'] as num?)?.toInt() ?? 0xFF007AFF,
      iconKey: json['iconKey'] as String? ?? 'folder',
      isDefault: json['isDefault'] as bool? ?? false,
      sortOrder: (json['sortOrder'] as num?)?.toInt() ?? 0,
    );
  }

  /// Seeded default categories matching real-world personal & academic needs.
  static const List<PlanCategory> defaults = [
    PlanCategory(
      id: 'cat_study',
      nameFa: 'دانشگاه و درس',
      nameEn: 'Study & Uni',
      colorHex: 0xFF5856D6,
      iconKey: 'book',
      isDefault: true,
      sortOrder: 0,
    ),
    PlanCategory(
      id: 'cat_project',
      nameFa: 'پروژه و کار',
      nameEn: 'Project & Work',
      colorHex: 0xFF007AFF,
      iconKey: 'hammer',
      isDefault: true,
      sortOrder: 1,
    ),
    PlanCategory(
      id: 'cat_event',
      nameFa: 'رویداد و هماهنگی',
      nameEn: 'Events & Ops',
      colorHex: 0xFFFF9F0A,
      iconKey: 'calendar',
      isDefault: true,
      sortOrder: 2,
    ),
    PlanCategory(
      id: 'cat_personal',
      nameFa: 'شخصی و روزمره',
      nameEn: 'Personal',
      colorHex: 0xFF34C759,
      iconKey: 'person',
      isDefault: true,
      sortOrder: 3,
    ),
  ];
}
