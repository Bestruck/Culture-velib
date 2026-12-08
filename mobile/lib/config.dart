import 'package:shared_preferences/shared_preferences.dart';

/// Adresse de la boutique WooCommerce. C'est le seul réglage à changer.
/// Vu depuis un émulateur Android (BlueStacks, Android Studio), le PC s'appelle 10.0.2.2.
class Config {
  static const parDefaut = String.fromEnvironment(
    'BOUTIQUE_URL',
    defaultValue: 'http://10.0.2.2:8080',
  );
  static const _cle = 'adresse-boutique';

  static String adresse = parDefaut;

  static Future<void> charger() async {
    final prefs = await SharedPreferences.getInstance();
    adresse = prefs.getString(_cle) ?? parDefaut;
  }

  static Future<void> enregistrer(String valeur) async {
    adresse = valeur.trim().replaceAll(RegExp(r'/+$'), '');
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_cle, adresse);
  }

  /// WordPress écrit « localhost » dans l'adresse des photos : depuis l'émulateur,
  /// localhost serait le téléphone lui-même.
  static String image(String url) => url.replaceFirst(
        RegExp(r'^https?://(localhost|127\.0\.0\.1)(:\d+)?'),
        adresse,
      );
}
