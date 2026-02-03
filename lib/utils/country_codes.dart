/// Helper class to map ISO country codes to full country names.
class CountryCodes {
  static final Map<String, String> _codeToName = {
    'CM': 'Cameroon',
    'FR': 'France',
    'US': 'United States',
    'UK': 'United Kingdom',
    'GB': 'United Kingdom',
    'DE': 'Germany',
    'NG': 'Nigeria',
    'GH': 'Ghana',
    'CI': 'Ivory Coast',
    'ZA': 'South Africa',
    'KE': 'Kenya',
    'SN': 'Senegal',
    'MA': 'Morocco',
    'EG': 'Egypt',
    'CA': 'Canada',
    'AU': 'Australia',
    'IN': 'India',
    'CN': 'China',
    'JP': 'Japan',
    'BR': 'Brazil',
    'BE': 'Belgium',
    'CH': 'Switzerland',
    'IT': 'Italy',
    'ES': 'Spain',
    'NL': 'Netherlands',
    'SE': 'Sweden',
    'NO': 'Norway',
    'DK': 'Denmark',
    'FI': 'Finland',
    'RU': 'Russia',
    'AE': 'United Arab Emirates',
    'SA': 'Saudi Arabia',
    'TR': 'Turkey',
    // Add more as needed
  };

  /// Returns the full country name for a given [code].
  /// If the code is not found, it returns the [code] itself.
  static String getCountryName(String? code) {
    if (code == null || code.isEmpty) return 'Unknown';
    final upperCode = code.toUpperCase().trim();
    return _codeToName[upperCode] ?? code;
  }
}
