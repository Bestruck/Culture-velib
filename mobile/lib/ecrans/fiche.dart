import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../composants.dart';
import '../modeles.dart';
import '../panier.dart';

class EcranFiche extends StatefulWidget {
  const EcranFiche(this.produit, {super.key});
  final Produit produit;

  @override
  State<EcranFiche> createState() => _EcranFicheState();
}

class _EcranFicheState extends State<EcranFiche> {
  late final Map<String, String> _choix = {
    for (final a in widget.produit.attributs)
      if (a.defaut != null) a.nom: a.defaut!,
  };
  int _quantite = 1;
  Produit? _declinaison; // prix et stock de la taille/couleur choisie

  Produit get _p => widget.produit;

  Variation? get _variation => _choix.length < _p.attributs.length
      ? null
      : _p.variations.where((v) => v.correspond(_choix)).firstOrNull;

  @override
  void initState() {
    super.initState();
    if (_p.variable) _chargerDeclinaison();
  }

  Future<void> _chargerDeclinaison() async {
    _declinaison = null;
    final id = _variation?.id;
    if (id == null) return;
    try {
      final resultat = await context.read<Panier>().api.produit(id);
      // Entre-temps, une autre taille a pu être choisie.
      if (mounted && id == _variation?.id) setState(() => _declinaison = resultat);
    } catch (e) {
      if (mounted) annoncer(context, e);
    }
  }

  Future<void> _ajouter() async {
    final ok = await agir(
      context,
      (api) => api.ajouter(_variation?.id ?? _p.id, _quantite, {
        if (_p.variable)
          for (final a in _p.attributs) a.taxonomie: _choix[a.nom]!,
      }),
    );
    if (ok && mounted) annoncer(context, 'Ajouté au panier');
  }

  @override
  Widget build(BuildContext context) {
    final occupe = context.watch<Panier>().occupe;
    final affiche = _declinaison ?? _p;
    final pret =
        affiche.enStock && affiche.achetable && (!_p.variable || _declinaison != null);
    final photos = {...?_declinaison?.images, ..._p.images}.toList();

    return Scaffold(
      appBar: AppBar(title: Text(_p.nom)),
      body: ListView(children: [
        SizedBox(
          height: 300,
          child: photos.length < 2
              ? PhotoProduit(url: photos.firstOrNull, categorie: _p.categorie)
              : PageView(children: [for (final url in photos) PhotoProduit(url: url)]),
        ),
        Padding(
          padding: const EdgeInsets.all(20),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            if (_p.enPromo) const Etiquette('Promo'),
            Text(_p.nom,
                style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w800)),
            const SizedBox(height: 6),
            Prix(affiche, taille: 22),
            const Text('TVA comprise', style: TextStyle(fontSize: 12)),
            const SizedBox(height: 14),
            Text(_p.resume),
            for (final a in _p.attributs) ...[
              const SizedBox(height: 16),
              Text(a.nom, style: const TextStyle(fontWeight: FontWeight.w600)),
              Wrap(spacing: 8, children: [
                for (final v in a.valeurs.entries)
                  ChoiceChip(
                    label: Text(v.value),
                    selected: _choix[a.nom] == v.key,
                    onSelected: (_) => setState(() {
                      _choix[a.nom] = v.key;
                      _chargerDeclinaison();
                    }),
                  ),
              ]),
            ],
            const SizedBox(height: 20),
            Text(_p.description, style: const TextStyle(height: 1.5)),
          ]),
        ),
      ]),
      bottomNavigationBar: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Row(children: [
            IconButton(
              tooltip: 'Moins',
              onPressed: _quantite > 1 ? () => setState(() => _quantite--) : null,
              icon: const Icon(Icons.remove),
            ),
            Text('$_quantite', style: const TextStyle(fontWeight: FontWeight.w600)),
            IconButton(
              tooltip: 'Plus',
              onPressed: () => setState(() => _quantite++),
              icon: const Icon(Icons.add),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: FilledButton(
                onPressed: pret && !occupe ? _ajouter : null,
                child: Text(affiche.enStock ? 'Ajouter au panier' : 'Rupture de stock'),
              ),
            ),
          ]),
        ),
      ),
    );
  }
}
