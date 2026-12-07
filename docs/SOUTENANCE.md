# Plan de soutenance (5 minutes)

Objectif : montrer que vous maîtrisez le parcours boutique, pas lire le README.

## Déroulé suggéré (~1 min par personne)

| Minute | Qui | Contenu |
|---|---|---|
| 0–1 | Membre 1 | Contexte client (Culture Vélib, Orléans) + pourquoi WooCommerce plutôt qu’un CMS maison |
| 1–2 | Membre 2 | Charte / thème en blocs : palette, Montserrat, accueil, fiche produit |
| 2–3 | Membre 3 | Catalogue (variable Martroi, promo, rupture) + parcours d’achat `BIENVENUE10` |
| 3–4 | Membre 1 ou 2 | Store API (Postman) : panier `Cart-Token`, checkout, API admin protégée (401) |
| 4–5 | Membre 3 | Sauvegarde / restauration Docker + 2–3 mesures de sécurité |

## Démo à préparer

1. Accueil → rayon → fiche produit (Martroi) → panier.
2. Code promo `BIENVENUE10` → validation → e-mail (Mailpit ou capture).
3. Une requête Postman (liste produits ou checkout) avec assertion verte.
4. Si possible : `bash scripts/restauration.sh` déjà lancée, montrer la boutique sur `:8080`.

## Pièges à éviter

- Ne pas coller de clés Stripe / mots de passe à l’écran.
- Ne pas improviser sur HPOS ou les tables MySQL sans le schéma de la note.
- Finir par une phrase claire : ce qui est prêt, ce qui reste (ex. mise en ligne coupée après soutenance).
