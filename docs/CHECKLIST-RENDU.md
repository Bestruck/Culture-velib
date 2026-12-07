# Checklist avant rendu

À cocher avant de poster le lien du dépôt. Supprimer `A-FAIRE.md` une fois tout validé.

## Identité et contenus

- [ ] Noms du groupe renseignés dans `README.md` et `NOTE.md`
- [ ] Note reformulée avec vos mots
- [ ] Photos catalogue (carrées 1200×1200) + colonnes auteur/source dans `catalogue/images/sources.csv`
- [ ] Tableau des sources photos complété dans le README
- [ ] Pages légales présentes (`contenu/pages/`)

## Design et captures

- [ ] Au moins une retouche réelle dans Apparence > Éditeur, puis export Create Block Theme
- [ ] `captures/accueil.png`
- [ ] `captures/fiche-produit.png`
- [ ] `captures/panier.png`
- [ ] `captures/commande.png`
- [ ] `captures/telephone.png` (390 px)
- [ ] `captures/docker-restauree.png`

## Vente

- [ ] Stripe test configuré (clés hors Git)
- [ ] Case « J'accepte les conditions » activée au checkout
- [ ] Commande test avec `BIENVENUE10` + e-mail visible (Mailpit)
- [ ] Collection Postman : 0 échec

## Sauvegarde et Git

- [ ] Sauvegarde UpdraftPlus testée + paragraphe README complété
- [ ] `sauvegardes/demo/` avec `.sql` + `uploads` du jour
- [ ] Restauration rejouée par un autre membre (prénom + date dans le README)
- [ ] Commits de **chaque** membre
- [ ] `git grep -nE "ck_|cs_|password|DB_PASSWORD"` : aucune valeur secrète
- [ ] Fichier `A-FAIRE.md` supprimé
