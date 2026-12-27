import 'package:flutter/material.dart';

/// User preferences persisted locally on-device.
class AppSettings {
  const AppSettings({
    this.localeCode = 'fa',
    this.themeMode = ThemeMode.system,
  });

  final String localeCode;
  final ThemeMode themeMode;

  AppSettings copyWith({
    String? localeCode,
    ThemeMode? themeMode,
  }) {
    return AppSettings(
      localeCode: localeCode ?? this.localeCode,
      themeMode: themeMode ?? this.themeMode,
    );
  }

  Map<String, dynamic> toJson() => {
        'localeCode': localeCode,
        'themeMode': themeMode.name,
      };

  factory AppSettings.fromJson(Map<String, dynamic> json) {
    final modeName = json['themeMode'] as String?;
    final parsedMode = ThemeMode.values.firstWhere(
      (e) => e.name == modeName,
      orElse: () => ThemeMode.system,
    );
    return AppSettings(
      localeCode: json['localeCode'] as String? ?? 'fa',
      themeMode: parsedMode,
    );
  }
}
