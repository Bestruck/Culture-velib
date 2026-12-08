import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'api.dart';
import 'config.dart';
import 'ecrans/fiche.dart';
import 'modeles.dart';
import 'panier.dart';
import 'theme.dart';

void annoncer(BuildContext context, Object message) {
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(content: Text('$message')));
}

/// Lance une opération sur le panier et affiche l'erreur éventuelle.
Future<bool> agir(
    BuildContext context, Future<ContenuPanier> Function(Api api) action) async {
  final panier = context.read<Panier>();
  try {
    await panier.faire(() => action(panier.api));
    return true;
  } catch (e) {
    if (context.mounted) annoncer(context, e);
    return false;
  }
}

/// Photo du produit, ou l'icône de son rayon s'il n'en a pas encore.
class PhotoProduit extends StatelessWidget {
  const PhotoProduit({super.key, this.url, this.categorie = ''});
  final String? url;
  final String categorie;

  @override
  Widget build(BuildContext context) {
    final icone = switch (categorie) {
      'accessoires' => 'boutique',
      'atelier-entretien' => 'atelier',
      _ => 'velo',
    };
    final secours = Padding(
      padding: const EdgeInsets.all(16),
      child: Image.asset('assets/images/icone-$icone.png', fit: BoxFit.contain),
    );
    return Container(
      color: Couleurs.fond,
      width: double.infinity,
      height: double.infinity,
      child: url == null
          ? secours
          : Image.network(Config.image(url!),
              fit: BoxFit.cover, errorBuilder: (_, __, ___) => secours),
    );
  }
}

class Prix extends StatelessWidget {
  const Prix(this.produit, {super.key, this.taille = 16});
  final Produit produit;
  final double taille;

  @override
  Widget build(BuildContext context) {
    return Wrap(
      spacing: 8,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        Text('${produit.variable ? 'Dès ' : ''}${euros(produit.prix)}',
            style: stylePrix.copyWith(fontSize: taille)),
        if (produit.enPromo && produit.prixNormal > produit.prix)
          Text(euros(produit.prixNormal),
              style: TextStyle(
                  fontSize: taille * .75, decoration: TextDecoration.lineThrough)),
      ],
    );
  }
}

class Etiquette extends StatelessWidget {
  const Etiquette(this.texte,
      {super.key, this.fond = Couleurs.velib, this.couleur = Couleurs.nuit});
  final String texte;
  final Color fond, couleur;

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
        decoration: BoxDecoration(color: fond, borderRadius: BorderRadius.circular(6)),
        child: Text(texte,
            style:
                TextStyle(color: couleur, fontSize: 11, fontWeight: FontWeight.w800)),
      );
}

class CarteProduit extends StatelessWidget {
  const CarteProduit(this.produit, {super.key});
  final Produit produit;

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: EdgeInsets.zero,
      color: Couleurs.gris,
      elevation: 0,
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: () => Navigator.of(context)
            .push(MaterialPageRoute<void>(builder: (_) => EcranFiche(produit))),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: Stack(children: [
                PhotoProduit(
                    url: produit.images.firstOrNull, categorie: produit.categorie),
                Positioned(
                  top: 8,
                  left: 8,
                  child: !produit.enStock
                      ? const Etiquette('Rupture',
                          fond: Couleurs.nuit, couleur: Colors.white)
                      : produit.enPromo
                          ? const Etiquette('Promo')
                          : const SizedBox.shrink(),
                ),
              ]),
            ),
            Padding(
              padding: const EdgeInsets.all(10),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  SizedBox(
                    height: 38,
                    child: Text(produit.nom,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                            fontWeight: FontWeight.w600, fontSize: 13, height: 1.3)),
                  ),
                  const SizedBox(height: 6),
                  Prix(produit, taille: 15),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class GrilleProduits extends StatelessWidget {
  const GrilleProduits(this.produits, {super.key});
  final List<Produit> produits;

  @override
  Widget build(BuildContext context) => SliverPadding(
        padding: const EdgeInsets.all(16),
        sliver: SliverGrid(
          // BlueStacks peut être en paysage : le nombre de colonnes suit la largeur.
          gridDelegate: const SliverGridDelegateWithMaxCrossAxisExtent(
            maxCrossAxisExtent: 240,
            mainAxisExtent: 255,
            mainAxisSpacing: 12,
            crossAxisSpacing: 12,
          ),
          delegate: SliverChildBuilderDelegate(
            (_, i) => CarteProduit(produits[i]),
            childCount: produits.length,
          ),
        ),
      );
}

/// Message d'erreur, « Réessayer », et changement d'adresse si la boutique est injoignable.
class BlocErreur extends StatelessWidget {
  const BlocErreur(this.erreur, {super.key, required this.reessayer});
  final Object erreur;
  final VoidCallback reessayer;

  Future<void> _changerAdresse(BuildContext context) async {
    var valeur = Config.adresse;
    final ok = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Adresse de la boutique'),
        content: TextFormField(
          initialValue: valeur,
          keyboardType: TextInputType.url,
          onChanged: (v) => valeur = v,
        ),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text('Annuler')),
          FilledButton(
              onPressed: () => Navigator.pop(context, true), child: const Text('OK')),
        ],
      ),
    );
    if (ok != true) return;
    await Config.enregistrer(valeur);
    reessayer();
  }

  @override
  Widget build(BuildContext context) {
    final e = erreur;
    return Padding(
      padding: const EdgeInsets.all(24),
      child: Column(children: [
        const Icon(Icons.cloud_off, size: 44, color: Couleurs.erreur),
        const SizedBox(height: 12),
        Text('$e', textAlign: TextAlign.center),
        const SizedBox(height: 16),
        FilledButton(onPressed: reessayer, child: const Text('Réessayer')),
        if (e is ErreurApi && e.injoignable)
          TextButton(
            onPressed: () => _changerAdresse(context),
            child: const Text("Changer l'adresse de la boutique"),
          ),
      ]),
    );
  }
}

class Attente extends StatelessWidget {
  const Attente({super.key});

  @override
  Widget build(BuildContext context) => const Padding(
        padding: EdgeInsets.all(48),
        child: Center(child: CircularProgressIndicator()),
      );
}
