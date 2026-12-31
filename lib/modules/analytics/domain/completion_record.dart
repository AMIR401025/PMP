/// Persistent historical log entry recorded whenever a plan is completed,
/// ensuring monthly and yearly performance analytics survive task deletion/recurrence.
class CompletionRecord {
  const CompletionRecord({
    required this.id,
    required this.planId,
    required this.title,
    this.categoryId,
    required this.horizonName,
    required this.completedAt,
  });

  final String id;
  final String planId;
  final String title;
  final String? categoryId;
  final String horizonName;
  final DateTime completedAt;

  Map<String, dynamic> toJson() => {
        'id': id,
        'planId': planId,
        'title': title,
        'categoryId': categoryId,
        'horizonName': horizonName,
        'completedAt': completedAt.toIso8601String(),
      };

  factory CompletionRecord.fromJson(Map<String, dynamic> json) {
    return CompletionRecord(
      id: json['id'] as String? ?? '',
      planId: json['planId'] as String? ?? '',
      title: json['title'] as String? ?? '',
      categoryId: json['categoryId'] as String?,
      horizonName: json['horizonName'] as String? ?? 'daily',
      completedAt:
          DateTime.tryParse(json['completedAt'] as String? ?? '') ??
              DateTime.now(),
    );
  }
}
