import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../composants.dart';
import '../modeles.dart';
import '../panier.dart';
import '../theme.dart';

class EcranAccueil extends StatefulWidget {
  const EcranAccueil({super.key, required this.ouvrirBoutique});
  final void Function([int? categorie]) ouvrirBoutique;

  @override
  State<EcranAccueil> createState() => _EcranAccueilState();
}

class _EcranAccueilState extends State<EcranAccueil> {
  late Future<(List<Categorie>, List<Produit>)> _donnees = _charger();

  Future<(List<Categorie>, List<Produit>)> _charger() async {
    final api = context.read<Panier>().api;
    final produits = api.produits()..ignore(); // les deux requêtes partent ensemble
    return (await api.categories(), await produits);
  }

  Future<void> _recharger() async {
    context.read<Panier>().actualiser().ignore();
    final suite = _charger();
    setState(() => _donnees = suite);
    try {
      await suite;
    } catch (_) {} // affichée par le FutureBuilder
  }

  // Promotions, puis vélos, puis le reste.
  int _rang(Produit p) => p.enPromo ? 0 : (p.categorie == 'velos' ? 1 : 2);

  @override
  Widget build(BuildContext context) {
    return RefreshIndicator(
      onRefresh: _recharger,
      child: FutureBuilder(
        future: _donnees,
        builder: (context, etat) => CustomScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          slivers: [
            SliverToBoxAdapter(child: _Banniere(() => widget.ouvrirBoutique())),
            if (etat.connectionState != ConnectionState.done)
              const SliverToBoxAdapter(child: Attente())
            else if (etat.hasError)
              SliverToBoxAdapter(
                  child: BlocErreur(etat.error!, reessayer: _recharger))
            else ...[
              const _Titre('Nos rayons'),
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  child: Wrap(spacing: 8, runSpacing: 4, children: [
                    for (final c in etat.data!.$1)
                      ActionChip(
                        label: Text(c.nom),
                        onPressed: () => widget.ouvrirBoutique(c.id),
                      ),
                  ]),
                ),
              ),
              const _Titre('La sélection'),
              GrilleProduits((etat.data!.$2.where((p) => p.enStock).toList()
                    ..sort((a, b) => _rang(a).compareTo(_rang(b))))
                  .take(6)
                  .toList()),
            ],
          ],
        ),
      ),
    );
  }
}

class _Titre extends StatelessWidget {
  const _Titre(this.texte);
  final String texte;

  @override
  Widget build(BuildContext context) => SliverPadding(
        padding: const EdgeInsets.fromLTRB(16, 22, 16, 8),
        sliver: SliverToBoxAdapter(
          child: Text(texte,
              style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w800)),
        ),
      );
}

class _Banniere extends StatelessWidget {
  const _Banniere(this.auClic);
  final VoidCallback auClic;

  @override
  Widget build(BuildContext context) => Container(
        color: Couleurs.gris,
        padding: const EdgeInsets.all(24),
        child: Column(children: [
          Image.asset('assets/images/logo-principal-transparent.png', height: 130),
          const SizedBox(height: 14),
          const Text('Ton expert vélo à Orléans',
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 20, fontWeight: FontWeight.w800)),
          const SizedBox(height: 4),
          const Text('Livraison offerte dès 80 € · Retrait gratuit à l’atelier',
              textAlign: TextAlign.center),
          const SizedBox(height: 16),
          FilledButton(
              onPressed: auClic, child: const Text('Voir toute la boutique')),
        ]),
      );
}
