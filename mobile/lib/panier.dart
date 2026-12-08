import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'api.dart';
import 'modeles.dart';

/// État partagé : le panier (copie de celui du serveur) et les commandes passées.
class Panier extends ChangeNotifier {
  Panier(this.api);

  static const _cleCommandes = 'commandes';

  final Api api;
  ContenuPanier? contenu;
  List<Commande> commandes = [];
  bool occupe = false;

  int get nombre => contenu?.nombre ?? 0;

  Future<void> charger() async {
    final prefs = await SharedPreferences.getInstance();
    try {
      commandes = (jsonDecode(prefs.getString(_cleCommandes) ?? '[]') as List)
          .whereType<Json>()
          .map(Commande.depuis)
          .toList();
    } catch (_) {
      commandes = [];
    }
    notifyListeners();
  }

  /// Une seule opération à la fois : deux réponses croisées donneraient un panier faux.
  Future<void> faire(Future<ContenuPanier> Function() action) async {
    if (occupe) throw ErreurApi('Panier en cours de mise à jour, réessaie.');
    occupe = true;
    notifyListeners();
    try {
      contenu = await action();
    } finally {
      occupe = false;
      notifyListeners();
    }
  }

  Future<void> actualiser() => faire(api.panier);

  Future<Commande> commander({
    required Json adresse,
    required String email,
    required String paiement,
    String? jetonCarte,
  }) async {
    final total = contenu?.total ?? 0;
    final j = await api.commander(
      adresse: adresse,
      email: email,
      paiement: paiement,
      jetonCarte: jetonCarte,
      note: "Commande passée depuis l'application mobile",
    );
    final commande = Commande(
      id: j['order_id'] as int,
      cle: '${j['order_key']}',
      email: email,
      total: total,
      paiement: paiement,
      statut: '${j['status']}',
      date: DateTime.now(),
    );
    commandes.insert(0, commande);
    contenu = null;
    await _enregistrer();
    await api.oublierPanier();
    notifyListeners();
    return commande;
  }

  Future<void> actualiserCommandes() async {
    for (final c in commandes) {
      c.statut = await api.statut(c);
    }
    await _enregistrer();
    notifyListeners();
  }

  Future<void> _enregistrer() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(
        _cleCommandes, jsonEncode(commandes.map((c) => c.versJson()).toList()));
  }
}
