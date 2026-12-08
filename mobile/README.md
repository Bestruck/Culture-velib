# Application mobile Culture Vélib

Application Flutter branchée sur la boutique WooCommerce. Elle reprend l'application du projet
précédent : l'API de Strapi est remplacée par la **Store API** de WooCommerce, publique, donc
**aucune clé secrète** n'est embarquée.

## La lancer dans BlueStacks

1. Démarrer la boutique : `docker compose up -d` (elle doit répondre sur <http://localhost:8080>).
   La première fois : `docker compose run --rm cli wp plugin activate culture-velib-carte-test`.
2. Compiler l'application : `bash scripts/compiler-appli.sh`. Tout se passe dans Docker, rien à
   installer. Compter une dizaine de minutes la première fois.
3. Ouvrir BlueStacks et y glisser `mobile/culture-velib.apk`.

Si l'application dit « Boutique injoignable », toucher *Changer l'adresse de la boutique*. L'adresse
normale est `http://10.0.2.2:8080` : c'est ainsi qu'un émulateur Android voit le PC. À défaut, mettre
l'adresse IPv4 du PC (`ipconfig`), par exemple `http://192.168.1.20:8080`.

## Le paiement

| Carte de test | Résultat |
|---|---|
| `4242 4242 4242 4242` | acceptée, la commande passe « En cours » |
| `4000 0000 0000 0002` | refusée |

C'est une **simulation** : aucun argent ne circule. Le numéro ne quitte pas le téléphone, seul un jeton
(`test_accepte` ou `test_refuse`) part vers l'extension
[`culture-velib-carte-test`](../extension/culture-velib-carte-test/culture-velib-carte-test.php), qui
ne s'active que si WordPress est en environnement `local`. Le virement bancaire est proposé aussi.

Limite connue : après un paiement refusé, WooCommerce considère le code promo à usage unique comme
utilisé et le retire du panier.

## Le code

| Fichier | Rôle |
|---|---|
| `lib/config.dart` | adresse de la boutique |
| `lib/api.dart` | appels à la Store API, jeton de panier `Cart-Token` |
| `lib/modeles.dart` | produits, panier, commandes |
| `lib/panier.dart` | état partagé entre les écrans |
| `lib/ecrans/` | accueil, boutique, fiche, panier, validation, commandes |
| `test/` | tests automatiques |
