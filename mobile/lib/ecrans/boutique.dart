import 'dart:async';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../composants.dart';
import '../modeles.dart';
import '../panier.dart';

class EcranBoutique extends StatefulWidget {
  const EcranBoutique({super.key, this.categorie});
  final int? categorie;

  @override
  State<EcranBoutique> createState() => _EcranBoutiqueState();
}

class _EcranBoutiqueState extends State<EcranBoutique> {
  late int? _categorie = widget.categorie;
  String _recherche = '';
  Timer? _pause;
  late Future<List<Categorie>> _categories;
  late Future<List<Produit>> _produits;

  @override
  void initState() {
    super.initState();
    _demander();
  }

  @override
  void dispose() {
    _pause?.cancel();
    super.dispose();
  }

  void _demander() {
    final api = context.read<Panier>().api;
    _categories = api.categories()..ignore();
    _produits = api.produits(categorie: _categorie, recherche: _recherche)..ignore();
  }

  Future<void> _recharger() async {
    setState(_demander);
    try {
      await _produits;
    } catch (_) {} // affichée par le FutureBuilder
  }

  // On attend que la frappe s'arrête avant d'interroger la boutique.
  void _chercher(String texte) {
    _pause?.cancel();
    _pause = Timer(const Duration(milliseconds: 400), () {
      _recherche = texte.trim();
      setState(_demander);
    });
  }

  @override
  Widget build(BuildContext context) {
    return RefreshIndicator(
      onRefresh: _recharger,
      child: CustomScrollView(
        physics: const AlwaysScrollableScrollPhysics(),
        slivers: [
          SliverPadding(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 4),
            sliver: SliverToBoxAdapter(
              child: TextField(
                onChanged: _chercher,
                textInputAction: TextInputAction.search,
                decoration: const InputDecoration(
                  hintText: 'Rechercher un vélo, un casque…',
                  prefixIcon: Icon(Icons.search),
                ),
              ),
            ),
          ),
          SliverToBoxAdapter(
            child: FutureBuilder(
              future: _categories,
              builder: (context, etat) => SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: Row(children: [
                  for (final (id, nom) in <(int?, String)>[
                    (null, 'Tout'),
                    for (final c in etat.data ?? <Categorie>[]) (c.id, c.nom),
                  ])
                    Padding(
                      padding: const EdgeInsets.only(right: 8),
                      child: ChoiceChip(
                        label: Text(nom),
                        selected: _categorie == id,
                        onSelected: (_) {
                          _categorie = id;
                          setState(_demander);
                        },
                      ),
                    ),
                ]),
              ),
            ),
          ),
          FutureBuilder(
            future: _produits,
            builder: (context, etat) {
              if (etat.connectionState != ConnectionState.done) {
                return const SliverToBoxAdapter(child: Attente());
              }
              if (etat.hasError) {
                return SliverToBoxAdapter(
                    child: BlocErreur(etat.error!, reessayer: _recharger));
              }
              if (etat.data!.isEmpty) {
                return const SliverToBoxAdapter(
                  child: Padding(
                    padding: EdgeInsets.all(32),
                    child: Text('Aucun article trouvé.', textAlign: TextAlign.center),
                  ),
                );
              }
              return GrilleProduits(etat.data!);
            },
          ),
        ],
      ),
    );
  }
}
