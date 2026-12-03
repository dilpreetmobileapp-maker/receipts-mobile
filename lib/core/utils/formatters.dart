/// Display formatting for money and dates (en-GB conventions).
abstract final class AppFormatters {
  static const Map<String, String> _currencySymbols = {
    'GBP': '£',
    'USD': r'$',
    'EUR': '€',
    'AUD': r'A$',
    'INR': '₹',
  };

  static const List<String> _months = [
    'Jan',
    'Feb',
    'Mar',
    'Apr',
    'May',
    'Jun',
    'Jul',
    'Aug',
    'Sep',
    'Oct',
    'Nov',
    'Dec',
  ];

  /// `1234.5, 'GBP'` → `£1,234.50`.
  static String money(num value, [String currency = 'GBP']) {
    final code = currency.toUpperCase();
    final symbol = _currencySymbols[code] ?? '$code ';
    final fixed = value.abs().toStringAsFixed(2);
    final parts = fixed.split('.');
    final whole = parts.first.replaceAllMapped(
      RegExp(r'\B(?=(\d{3})+(?!\d))'),
      (_) => ',',
    );
    return '${value < 0 ? '-' : ''}$symbol$whole.${parts.last}';
  }

  /// `2026-03-04` → `04 Mar 2026`.
  static String date(DateTime value) {
    final day = value.day.toString().padLeft(2, '0');
    return '$day ${_months[value.month - 1]} ${value.year}';
  }

  /// Date plus 24h time, in local time.
  static String dateTime(DateTime value) {
    final local = value.toLocal();
    final hour = local.hour.toString().padLeft(2, '0');
    final minute = local.minute.toString().padLeft(2, '0');
    return '${date(local)}, $hour:$minute';
  }
}
