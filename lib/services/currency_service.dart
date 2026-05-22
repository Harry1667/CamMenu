import 'dart:convert';
import 'package:http/http.dart' as http;

class CurrencyService {
  // Using fawazahmed0/currency-api
  // Documentation: https://github.com/fawazahmed0/exchange-api
  // Base URL for fetching rates (via CDN for reliability)
  static const String _baseUrl = 'https://cdn.jsdelivr.net/npm/@fawazahmed0/currency-api@latest/v1/currencies';

  /// Fetches latest exchange rates for a given base currency.
  /// Returns a Map<String, double> where key is currency code (e.g. 'TWD') and value is rate.
  /// Example: base='USD', returns {'TWD': 31.5, 'JPY': 145.0, ...}
  Future<Map<String, double>> fetchRates(String baseCurrency) async {
    final base = baseCurrency.toLowerCase();
    final url = Uri.parse('$_baseUrl/$base.json'); 
    
    print('[CurrencyService] Fetching rates from $url...');
    
    try {
      final response = await http.get(url).timeout(const Duration(seconds: 10));

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        
        // Structure: { "date": "...", "usd": { "aave": ..., "twd": ... } }
        if (data[base] == null) {
           throw Exception('Invalid response structure: missing key $base');
        }

        final rawRates = data[base] as Map<String, dynamic>;
        
        // Convert keys to UPPERCASE (api returns lowercase) and values to double
        final rates = <String, double>{};
        rawRates.forEach((key, value) {
          if (value is num) {
            rates[key.toUpperCase()] = value.toDouble();
          }
        });
        
        // Ensure base itself is in the map (should be 1.0)
        rates[base.toUpperCase()] = 1.0;
        
        print('[CurrencyService] Success. Fetched ${rates.length} rates.');
        return rates;
      } else {
        print('[CurrencyService] Failed to load rates: ${response.statusCode}');
        throw Exception('Failed to load exchange rates');
      }
    } catch (e) {
      print('[CurrencyService] Error: $e');
      throw Exception('Error connecting to currency service');
    }
  }
}
