import 'package:html/dom.dart' as dom;
import 'package:html/parser.dart' as html;

typedef Json = Map<String, dynamic>;

/// « Kit d&rsquo;éclairage » -> « Kit d’éclairage »
String texteBrut(Object? source) =>
    (html.parse('${source ?? ''}').body?.text ?? '').trim();

/// Texte lisible à partir du HTML de WordPress (paragraphes, titres, listes).
String texteDepuisHtml(String source) {
  final sortie = StringBuffer();
  void parcourir(dom.Node noeud) {
    if (noeud is dom.Text) {
      sortie.write(noeud.text.replaceAll(RegExp(r'\s+'), ' '));
      return;
    }
    final balise = noeud is dom.Element ? noeud.localName : null;
    if (balise == 'li') sortie.write('\n• ');
    if (balise == 'br' || balise == 'tr') sortie.write('\n');
    if (const {'p', 'ul', 'ol', 'h1', 'h2', 'h3', 'h4'}.contains(balise)) {
      sortie.write('\n\n');
    }
    noeud.nodes.forEach(parcourir);
  }

  html.parse(source).body?.nodes.forEach(parcourir);
  return sortie
      .toString()
      .replaceAll(RegExp(r' *\n *'), '\n')
      .replaceAll(RegExp(r'\n{3,}'), '\n\n')
      .replaceAll(RegExp(r'\n+•'), '\n•')
      .trim();
}

/// L'API donne les prix en centimes, sous forme de texte : « 129000 » -> « 1 290,00 € ».
int centimes(Object? valeur) => int.tryParse('${valeur ?? ''}') ?? 0;

String euros(int centimes) {
  final entier = (centimes.abs() ~/ 100).toString().replaceAllMapped(
        RegExp(r'(\d)(?=(\d{3})+$)'),
        (m) => '${m[1]} ',
      );
  final reste = (centimes.abs() % 100).toString().padLeft(2, '0');
  return '${centimes < 0 ? '-' : ''}$entier,$reste €';
}

List<Json> _liste(Object? valeur) =>
    valeur is List ? valeur.whereType<Json>().toList() : const [];

class Categorie {
  Categorie.depuis(Json j)
      : id = j['id'] as int,
        nom = texteBrut(j['name']),
        slug = '${j['slug']}';

  final int id;
  final String nom;
  final String slug;
}

class Attribut {
  Attribut.depuis(Json j)
      : nom = texteBrut(j['name']),
        taxonomie = '${j['taxonomy'] ?? j['name']}',
        valeurs = {
          for (final t in _liste(j['terms'])) '${t['slug']}': texteBrut(t['name']),
        },
        defaut = _liste(j['terms'])
            .where((t) => t['default'] == true)
            .map((t) => '${t['slug']}')
            .firstOrNull;

  final String nom;
  final String taxonomie;
  final Map<String, String> valeurs;
  final String? defaut;
}

class Variation {
  Variation.depuis(Json j)
      : id = j['id'] as int,
        choix = {
          for (final a in _liste(j['attributes']))
            texteBrut(a['name']): '${a['value'] ?? ''}',
        };

  final int id;
  final Map<String, String> choix;

  /// Une valeur vide dans WooCommerce veut dire « n'importe laquelle ».
  bool correspond(Map<String, String> selection) =>
      choix.entries.every((e) => e.value.isEmpty || selection[e.key] == e.value);
}

class Produit {
  Produit.depuis(Json j)
      : id = j['id'] as int,
        nom = texteBrut(j['name']),
        resume = texteDepuisHtml('${j['short_description'] ?? ''}'),
        description = texteDepuisHtml('${j['description'] ?? ''}'),
        variable = j['type'] == 'variable',
        enStock = j['is_in_stock'] == true,
        achetable = j['is_purchasable'] == true,
        enPromo = j['on_sale'] == true,
        prix = centimes((j['prices'] as Json?)?['price']),
        prixNormal = centimes((j['prices'] as Json?)?['regular_price']),
        images = _liste(j['images']).map((i) => '${i['src']}').toList(),
        categories = _liste(j['categories']).map(Categorie.depuis).toList(),
        attributs = _liste(j['attributes'])
            .where((a) => a['has_variations'] == true)
            .map(Attribut.depuis)
            .toList(),
        variations = _liste(j['variations']).map(Variation.depuis).toList();

  final int id;
  final String nom, resume, description;
  final bool variable, enStock, achetable, enPromo;
  final int prix, prixNormal;
  final List<String> images;
  final List<Categorie> categories;
  final List<Attribut> attributs;
  final List<Variation> variations;

  String get categorie => categories.firstOrNull?.slug ?? '';
}

class Ligne {
  Ligne.depuis(Json j)
      : cle = '${j['key']}',
        nom = texteBrut(j['name']),
        quantite = (j['quantity'] as num?)?.toInt() ?? 1,
        maximum =
            ((j['quantity_limits'] as Json?)?['maximum'] as num?)?.toInt() ?? 99,
        details = _liste(j['variation'])
            .map((v) => '${texteBrut(v['attribute'])} : ${texteBrut(v['value'])}')
            .join(' · '),
        image = _liste(j['images']).map((i) => '${i['src']}').firstOrNull,
        total = centimes((j['totals'] as Json?)?['line_subtotal']) +
            centimes((j['totals'] as Json?)?['line_subtotal_tax']);

  final String cle, nom, details;
  final int quantite, maximum, total;
  final String? image;
}

class ModeLivraison {
  ModeLivraison.depuis(Json j)
      : id = '${j['rate_id']}',
        nom = texteBrut(j['name']),
        prix = centimes(j['price']) + centimes(j['taxes']),
        choisi = j['selected'] == true;

  final String id, nom;
  final int prix;
  final bool choisi;
}

class ContenuPanier {
  ContenuPanier.depuis(Json j)
      : lignes = _liste(j['items']).map(Ligne.depuis).toList(),
        codes = _liste(j['coupons']).map((c) => '${c['code']}').toList(),
        paiements =
            (j['payment_methods'] as List? ?? const []).map((p) => '$p').toList(),
        livraisonNecessaire = j['needs_shipping'] == true,
        livraisons = [
          for (final colis in _liste(j['shipping_rates']))
            ..._liste(colis['shipping_rates']).map(ModeLivraison.depuis),
        ]..sort((a, b) => a.prix.compareTo(b.prix)),
        sousTotal = _ttc(j, 'total_items'),
        remise = _ttc(j, 'total_discount'),
        livraison = _ttc(j, 'total_shipping'),
        tva = centimes((j['totals'] as Json?)?['total_tax']),
        total = centimes((j['totals'] as Json?)?['total_price']);

  static int _ttc(Json j, String cle) =>
      centimes((j['totals'] as Json?)?[cle]) +
      centimes((j['totals'] as Json?)?['${cle}_tax']);

  final List<Ligne> lignes;
  final List<String> codes, paiements;
  final bool livraisonNecessaire;
  final List<ModeLivraison> livraisons;
  final int sousTotal, remise, livraison, tva, total;

  int get nombre => lignes.fold(0, (n, l) => n + l.quantite);
}

/// Commande gardée sur le téléphone : la clé permet de relire son état sans compte client.
class Commande {
  Commande({
    required this.id,
    required this.cle,
    required this.email,
    required this.total,
    required this.paiement,
    required this.statut,
    required this.date,
  });

  Commande.depuis(Json j)
      : id = j['id'] as int,
        cle = '${j['cle']}',
        email = '${j['email']}',
        total = j['total'] as int,
        paiement = '${j['paiement']}',
        statut = '${j['statut']}',
        date = DateTime.parse('${j['date']}');

  final int id, total;
  final String cle, email, paiement;
  String statut;
  final DateTime date;

  Json versJson() => {
        'id': id,
        'cle': cle,
        'email': email,
        'total': total,
        'paiement': paiement,
        'statut': statut,
        'date': date.toIso8601String(),
      };

  String get statutLisible => switch (statut) {
        'pending' => 'En attente de paiement',
        'on-hold' => 'En attente du virement',
        'processing' => 'Payée, en préparation',
        'completed' => 'Terminée',
        'cancelled' => 'Annulée',
        'refunded' => 'Remboursée',
        'failed' => 'Paiement échoué',
        _ => statut,
      };
}
