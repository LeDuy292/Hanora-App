/// Utility functions for safe null handling across the app.
/// These helpers ensure that UI widgets never receive null values.

/// Returns a non‑null [String] from a dynamic value.
/// If [value] is `null` or not a `String`, returns [defaultValue] (empty string by default).
String safeString(dynamic value, {String defaultValue = ''}) {
  if (value == null) return defaultValue;
  if (value is String) return value;
  // For numbers or other types, convert to string.
  return value.toString();
}

/// Returns a non‑null [int] from a dynamic value.
/// If conversion fails, returns [defaultValue] (0 by default).
int safeInt(dynamic value, {int defaultValue = 0}) {
  if (value == null) return defaultValue;
  if (value is int) return value;
  if (value is String) {
    final parsed = int.tryParse(value);
    return parsed ?? defaultValue;
  }
  if (value is double) return value.toInt();
  return defaultValue;
}

/// Returns a non‑null [double] from a dynamic value.
/// If conversion fails, returns [defaultValue] (0.0 by default).
double safeDouble(dynamic value, {double defaultValue = 0.0}) {
  if (value == null) return defaultValue;
  if (value is double) return value;
  if (value is int) return value.toDouble();
  if (value is String) {
    final parsed = double.tryParse(value);
    return parsed ?? defaultValue;
  }
  return defaultValue;
}
