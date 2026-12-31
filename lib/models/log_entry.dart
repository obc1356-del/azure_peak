/// Structured combat and event log entry model.
library;

enum LogCategory {
  cultivation('Cultivation'),
  breakthrough('Breakthrough'),
  meridian('Meridian'),
  alchemy('Alchemy'),
  combat('Combat'),
  world('World'),
  loot('Loot'),
  system('System');

  const LogCategory(this.label);
  final String label;

  static LogCategory fromName(String? value) {
    return LogCategory.values.firstWhere(
      (c) => c.name == value,
      orElse: () => LogCategory.system,
    );
  }
}

enum LogSeverity {
  info,
  positive,
  warning,
  danger,
  triumph;

  static LogSeverity fromName(String? value) {
    return LogSeverity.values.firstWhere(
      (s) => s.name == value,
      orElse: () => LogSeverity.info,
    );
  }
}

class LogEntry {
  const LogEntry({
    required this.id,
    required this.day,
    required this.category,
    required this.severity,
    required this.title,
    required this.message,
  });

  final int id;
  final int day;
  final LogCategory category;
  final LogSeverity severity;
  final String title;
  final String message;

  String get formattedDate {
    final year = (day ~/ 360) + 1;
    final rem = day % 360;
    final month = (rem ~/ 30) + 1;
    final dom = (rem % 30) + 1;
    return 'Y$year · M${month.toString().padLeft(2, '0')} · D${dom.toString().padLeft(2, '0')}';
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'day': day,
        'category': category.name,
        'severity': severity.name,
        'title': title,
        'message': message,
      };

  factory LogEntry.fromJson(Map<String, dynamic> json) => LogEntry(
        id: (json['id'] as num?)?.toInt() ?? 0,
        day: (json['day'] as num?)?.toInt() ?? 0,
        category: LogCategory.fromName(json['category'] as String?),
        severity: LogSeverity.fromName(json['severity'] as String?),
        title: json['title'] as String? ?? '',
        message: json['message'] as String? ?? '',
      );
}
