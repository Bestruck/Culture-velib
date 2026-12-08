import 'dart:async';
import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

import 'config.dart';
import 'modeles.dart';

class ErreurApi implements Exception {
  ErreurApi(this.message, {this.injoignable = false});
  final String message;
  final bool injoignable;

  @override
  String toString() => message;
}

/// Client de la Store API de WooCommerce : publique, donc aucune clé secrète dans l'appli.
/// Le panier vit sur le serveur ; le jeton « Cart-Token » dit lequel est le nôtre.
class Api {
  Api({http.Client? client}) : _client = client ?? http.Client();

  static const _cleJeton = 'jeton-panier';
  static const _delai = Duration(seconds: 30);

  final http.Client _client;
  String? _jeton;

  Future<void> charger() async {
    _jeton = (await SharedPreferences.getInstance()).getString(_cleJeton);
  }

  Future<void> oublierPanier() async {
    _jeton = null;
    await (await SharedPreferences.getInstance()).remove(_cleJeton);
  }

  // ---------- Catalogue ----------

  Future<List<Categorie>> categories() async {
    final liste = await _appel('GET', 'wc/store/v1/products/categories') as List;
    return liste.whereType<Json>().map(Categorie.depuis).toList();
  }

  Future<List<Produit>> produits({int? categorie, String recherche = ''}) async {
    final liste = await _appel('GET', 'wc/store/v1/products', parametres: {
      'per_page': '100',
      if (categorie != null) 'category': '$categorie',
      if (recherche.isNotEmpty) 'search': recherche,
    }) as List;
    return liste.whereType<Json>().map(Produit.depuis).toList();
  }

  Future<Produit> produit(int id) async =>
      Produit.depuis(await _appel('GET', 'wc/store/v1/products/$id') as Json);

  Future<String> page(String slug) async {
    final liste = await _appel('GET', 'wp/v2/pages',
        parametres: {'slug': slug, '_fields': 'content'}) as List;
    if (liste.isEmpty) throw ErreurApi('Page introuvable.');
    return texteDepuisHtml(
        '${((liste.first as Json)['content'] as Json)['rendered']}');
  }

  // ---------- Panier ----------

  Future<ContenuPanier> panier() => _panier('GET', 'cart');

  Future<ContenuPanier> ajouter(
          int id, int quantite, Map<String, String> variation) =>
      _panier('POST', 'cart/add-item', {
        'id': id,
        'quantity': quantite,
        'variation': [
          for (final v in variation.entries) {'attribute': v.key, 'value': v.value},
        ],
      });

  Future<ContenuPanier> changerQuantite(String cle, int quantite) =>
      _panier('POST', 'cart/update-item', {'key': cle, 'quantity': quantite});

  Future<ContenuPanier> retirer(String cle) =>
      _panier('POST', 'cart/remove-item', {'key': cle});

  Future<ContenuPanier> ajouterCode(String code) =>
      _panier('POST', 'cart/apply-coupon', {'code': code});

  Future<ContenuPanier> retirerCode(String code) =>
      _panier('POST', 'cart/remove-coupon', {'code': code});

  Future<ContenuPanier> choisirLivraison(String id) =>
      _panier('POST', 'cart/select-shipping-rate', {'package_id': 0, 'rate_id': id});

  Future<ContenuPanier> adresse(Json adresse, String email) =>
      _panier('POST', 'cart/update-customer', {
        'billing_address': {...adresse, 'email': email},
        'shipping_address': adresse,
      });

  // ---------- Commande ----------

  Future<Json> commander({
    required Json adresse,
    required String email,
    required String paiement,
    String? jetonCarte,
    String note = '',
  }) async {
    return await _appel('POST', 'wc/store/v1/checkout', corps: {
      'billing_address': {...adresse, 'email': email},
      'shipping_address': adresse,
      'payment_method': paiement,
      'payment_data': [
        if (jetonCarte != null) {'key': 'cv_jeton', 'value': jetonCarte},
      ],
      'customer_note': note,
    }) as Json;
  }

  Future<String> statut(Commande c) async {
    final j = await _appel('GET', 'wc/store/v1/order/${c.id}',
        parametres: {'key': c.cle, 'billing_email': c.email}) as Json;
    return '${j['status']}';
  }

  // ---------- Plomberie ----------

  Future<ContenuPanier> _panier(String methode, String chemin, [Json? corps]) async =>
      ContenuPanier.depuis(
          await _appel(methode, 'wc/store/v1/$chemin', corps: corps) as Json);

  Future<Object?> _appel(
    String methode,
    String chemin, {
    Map<String, String>? parametres,
    Json? corps,
    bool dernierEssai = false,
  }) async {
    // Toute écriture demande un jeton : le premier GET sur le panier nous le donne.
    if (methode == 'POST' && _jeton == null && !dernierEssai) {
      await _appel('GET', 'wc/store/v1/cart');
    }
    final http.Response reponse;
    try {
      final uri = Uri.parse('${Config.adresse}/wp-json/$chemin')
          .replace(queryParameters: parametres);
      final requete = http.Request(methode, uri)
        ..headers.addAll({
          'Accept': 'application/json',
          if (_jeton != null && chemin.startsWith('wc/')) 'Cart-Token': _jeton!,
        });
      if (corps != null) {
        requete.headers['Content-Type'] = 'application/json; charset=utf-8';
        requete.bodyBytes = utf8.encode(jsonEncode(corps));
      }
      reponse = await _client
          .send(requete)
          .then(http.Response.fromStream)
          .timeout(_delai);
    } catch (_) {
      throw ErreurApi(
        chemin.endsWith('/checkout')
            ? 'La boutique n’a pas répondu. La commande est peut-être passée : '
                'vérifie tes e-mails avant de recommencer.'
            : 'Boutique injoignable sur ${Config.adresse}. '
                'Vérifie que Docker est démarré.',
        injoignable: true,
      );
    }

    // Jeton expiré (48 h) : on repart sur un panier neuf, une seule fois.
    if ((reponse.statusCode == 401 || reponse.statusCode == 403) &&
        _jeton != null &&
        !dernierEssai &&
        chemin.startsWith('wc/store/v1/cart')) {
      await oublierPanier();
      await _appel('GET', 'wc/store/v1/cart', dernierEssai: true);
      return _appel(methode, chemin,
          parametres: parametres, corps: corps, dernierEssai: true);
    }

    final nouveau = reponse.headers['cart-token'];
    if (nouveau != null && nouveau.isNotEmpty && nouveau != _jeton) {
      _jeton = nouveau;
      await (await SharedPreferences.getInstance()).setString(_cleJeton, nouveau);
    }

    Object? json;
    try {
      json = jsonDecode(utf8.decode(reponse.bodyBytes));
    } catch (_) {
      throw ErreurApi('Réponse inattendue de la boutique (${reponse.statusCode}).');
    }
    if (reponse.statusCode < 200 || reponse.statusCode >= 300) {
      final message = json is Json ? texteBrut(json['message']) : '';
      throw ErreurApi(message.isEmpty ? 'Erreur ${reponse.statusCode}.' : message);
    }
    return json;
  }
}
