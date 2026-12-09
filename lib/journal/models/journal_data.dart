class JournalChoice {
  const JournalChoice(this.value, this.label);

  factory JournalChoice.fromJson(Map<String, dynamic> json) =>
      JournalChoice(json['value'] as String, json['label'] as String);

  final String value;
  final String label;
}

class JournalChoices {
  const JournalChoices({
    this.activities = const [],
    this.healthStatuses = const [],
  });

  factory JournalChoices.fromJson(Map<String, dynamic> json) => JournalChoices(
    activities: _parse(json['activities'] as List<dynamic>? ?? const []),
    healthStatuses: _parse(
      json['health_statuses'] as List<dynamic>? ?? const [],
    ),
  );

  static List<JournalChoice> _parse(List<dynamic> items) => List.unmodifiable(
    items.map((item) => JournalChoice.fromJson(item as Map<String, dynamic>)),
  );

  final List<JournalChoice> activities;
  final List<JournalChoice> healthStatuses;
}

class JournalEntry {
  JournalEntry.fromJson(Map<String, dynamic> json)
    : id = json['id'] as String,
      plantId = json['plant'] as int?,
      occurredAt = DateTime.parse(json['occurred_at'] as String).toLocal(),
      plantName = json['plant_name'] as String,
      plantSpecies = json['plant_species'] as String? ?? '',
      plantType = json['plant_type'] as String? ?? '',
      activity = json['activity'] as String,
      activityLabel = json['activity_display'] as String,
      health = json['health_status'] as String,
      healthLabel = json['health_status_display'] as String,
      healthTags = json['health_tags'] as String? ?? '',
      notes = json['notes'] as String? ?? '',
      waterVolume = json['water_volume_ml']?.toString() ?? '',
      fertilizer = json['fertilizer_type'] as String? ?? '',
      temperature = json['weather_temperature_c']?.toString(),
      humidity = json['weather_humidity_percent']?.toString(),
      rainfall = json['weather_rainfall_mm']?.toString(),
      photo = json['photo'] as String?;

  final String id;
  final int? plantId;
  final DateTime occurredAt;
  final String plantName;
  final String plantSpecies;
  final String plantType;
  final String activity;
  final String activityLabel;
  final String health;
  final String healthLabel;
  final String healthTags;
  final String notes;
  final String waterVolume;
  final String fertilizer;
  final String? temperature;
  final String? humidity;
  final String? rainfall;
  final String? photo;
}
