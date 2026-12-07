# Installation — Culture Vélib

Guide pour relancer la boutique à partir du dépôt.

## Prérequis

- Git
- Docker Desktop **ou** [Local](https://localwp.com) (WordPress local)
- Bash (Git Bash sous Windows)

## Option A — Docker (vérifier une sauvegarde)

```bash
git clone https://github.com/Bestruck/Culture-velib.git
cd Culture-velib
cp .env.example .env   # remplir les 4 mots de passe (restent en local)
bash scripts/restauration.sh
```

Boutique : <http://localhost:8080>

Le script démarre les conteneurs, importe la base et les médias, corrige les URL avec
`wp search-replace`, puis réinstalle WooCommerce.

## Option B — Site Local depuis zéro

1. Créer le site `boutique` (URL `http://boutique.local`).
2. Compte admin : **`gerance-cv`** (jamais `admin`).
3. Ouvrir *Open site shell*, se placer à la racine du dépôt, puis :

```bash
bash scripts/configuration-boutique.sh
bash scripts/images-catalogue.sh
```

Les scripts sont rejouables : mise à jour sans doublons.

Avec Docker vide, préfixer par :

```bash
WP="docker compose run --rm -T cli wp" PROJET=/projet
```

## Stripe (mode test)

1. Installer *WooCommerce Stripe Gateway*.
2. Compte Stripe → mode test → coller `pk_test_…` / `sk_test_…` dans WooCommerce > Paiements.
3. **Ne jamais committer les clés.**
4. Carte de test : `4242 4242 4242 4242`, date future, CVC quelconque.

## Collection Postman

```bash
npx newman run api/boutique.postman_collection.json
```

Variable `baseUrl` : `http://localhost:8080` (Docker) ou `http://boutique.local` (Local).

## Sauvegarde / restauration

```bash
bash scripts/sauvegarde.sh
# déplacer les fichiers du jour dans sauvegardes/demo/ avant commit

bash scripts/restauration.sh
```

Détail : [README — Partie 7](../README.md#partie-7--déployer-et-sauvegarder).
