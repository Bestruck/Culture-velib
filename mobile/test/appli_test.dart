import 'dart:convert';

import 'package:culture_velib/api.dart';
import 'package:culture_velib/carte_test.dart';
import 'package:culture_velib/config.dart';
import 'package:culture_velib/modeles.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences/shared_preferences.dart';

http.Response reponse(Object corps, {int statut = 200, String? jeton}) =>
    http.Response.bytes(utf8.encode(jsonEncode(corps)), statut,
        headers: {if (jeton != null) 'cart-token': jeton});

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));

  test('prix en centimes', () {
    expect(euros(129000), '1 290,00 €');
    expect(euros(790), '7,90 €');
    expect(euros(-5), '-0,05 €');
  });

  test('entités HTML et listes de WordPress', () {
    expect(texteBrut('Kit d&rsquo;éclairage 700&#215;40'), 'Kit d’éclairage 700×40');
    expect(texteDepuisHtml('<p>A</p>\n<ul>\n<li>b</li>\n<li>c</li>\n</ul>'),
        'A\n• b\n• c');
  });

  test('les photos pointent vers le PC, pas vers le téléphone', () {
    expect(Config.image('http://localhost:8080/a.jpg'), 'http://10.0.2.2:8080/a.jpg');
    expect(Config.image('https://exemple.fr/a.jpg'), 'https://exemple.fr/a.jpg');
  });

  test('seules les cartes de test donnent un jeton', () {
    expect(jetonPour(carteAcceptee), 'test_accepte');
    expect(jetonPour(carteRefusee), 'test_refuse');
    expect(jetonPour('4111 1111 1111 1111'), isNull);
  });

  test("date d'expiration", () {
    final jour = DateTime(2026, 12, 8);
    expect(expirationValide('12/26', jour), isTrue);
    expect(expirationValide('11/26', jour), isFalse);
    expect(expirationValide('13/30', jour), isFalse);
  });

  test('la bonne variation est trouvée', () {
    final v = Variation.depuis({
      'id': 1,
      'attributes': [
        {'name': 'Taille', 'value': 's'},
        {'name': 'Couleur', 'value': ''},
      ],
    });
    expect(v.correspond({'Taille': 's', 'Couleur': 'bleu'}), isTrue);
    expect(v.correspond({'Taille': 'm', 'Couleur': 'bleu'}), isFalse);
  });

  test('un ajout demande d’abord le jeton du panier, puis l’envoie', () async {
    final appels = <String>[];
    final api = Api(client: MockClient((r) async {
      appels.add(
          '${r.method} ${r.url.path.split('/v1/').last} ${r.headers['Cart-Token']}');
      return reponse({'items': <Object>[], 'totals': <String, Object>{}}, jeton: 'abc');
    }));
    await api.ajouter(7, 1, {});
    expect(appels, ['GET cart null', 'POST cart/add-item abc']);
  });

  test('un refus de paiement affiche le message, sans nouvel essai', () async {
    var paiements = 0;
    final api = Api(client: MockClient((r) async {
      if (!r.url.path.endsWith('/checkout')) {
        return reponse(<String, Object>{}, jeton: 'abc');
      }
      paiements++;
      return reponse({'message': 'Carte refus&eacute;e'}, statut: 400);
    }));
    await expectLater(
      api.commander(adresse: {}, email: 'a@example.com', paiement: 'cv_carte_test'),
      throwsA(isA<ErreurApi>().having((e) => e.message, 'message', 'Carte refusée')),
    );
    expect(paiements, 1);
  });
}
