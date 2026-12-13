String doctorText(
  Map<String, dynamic> data,
  String field, [
  String fallback = 'Not provided',
]) {
  final value = data[field];

  return value is String && value.trim().isNotEmpty ? value.trim() : fallback;
}

num? doctorNumber(Map<String, dynamic> data, String field) {
  final value = data[field];
  return value is num ? value : null;
}

String doctorFee(Map<String, dynamic> data) {
  final amount = doctorNumber(data, 'consultationFee');

  if (amount == null) return 'Fee not provided';

  return '${doctorText(data, 'currency', 'PKR')} '
      '${amount.toStringAsFixed(0)}';
}
