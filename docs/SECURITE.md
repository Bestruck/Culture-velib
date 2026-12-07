# Sécurité — Culture Vélib

Synthèse des mesures prévues pour le projet (détail aussi dans le README, partie 6).

## Ce qui ne doit jamais être dans Git

| Élément | Où ça vit |
|---|---|
| `.env` (mots de passe Docker / MySQL) | Machine locale uniquement (voir `.env.example`) |
| Clés Stripe `pk_test_` / `sk_test_` | Base WooCommerce |
| Clés REST `ck_` / `cs_` | Compte WP + Postman local si besoin |
| Mot de passe admin en clair | Nulle part (hash dans la base seulement) |

Vérification avant rendu :

```bash
git grep -nE "ck_|cs_|password|DB_PASSWORD"
```

## Mesures côté boutique

1. Administrateur `gerance-cv` (pas `admin`) ; utilisateurs masqués de `/wp/v2/users`.
2. Double authentification (*Two-Factor*) pour admin / gestionnaire.
3. Limitation des tentatives de connexion (*Limit Login Attempts Reloaded*).
4. Mises à jour auto du cœur et des extensions de sécurité ; extensions inutiles retirées.
5. HTTPS en production ; cookies sécurisés.
6. Rôles au plus juste (*Gestionnaire de boutique* pour le vendeur).

## Store API vs REST admin

- **Store API** (`/wc/store/v1/…`) : publique, limitée au catalogue et au panier courant (`Cart-Token`).
- **REST v3** (`/wc/v3/orders`…) : données clients → exige authentification ; un `401` sans clé est le comportement attendu.

## Webhook (dev uniquement)

Le mu-plugin `webhook/autoriser-hote-docker.php` autorise seulement `host.docker.internal:4000`.
Ne pas le déployer tel quel en production.
