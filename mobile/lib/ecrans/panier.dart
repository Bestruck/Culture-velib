import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../composants.dart';
import '../modeles.dart';
import '../panier.dart';
import '../theme.dart';
import 'validation.dart';

class EcranPanier extends StatefulWidget {
  const EcranPanier({super.key, required this.ouvrirBoutique});
  final void Function([int? categorie]) ouvrirBoutique;

  @override
  State<EcranPanier> createState() => _EcranPanierState();
}

class _EcranPanierState extends State<EcranPanier> {
  final _code = TextEditingController();

  @override
  void dispose() {
    _code.dispose();
    super.dispose();
  }

  Future<void> _appliquer() async {
    final code = _code.text.trim();
    if (code.isEmpty) return;
    FocusScope.of(context).unfocus();
    if (await agir(context, (api) => api.ajouterCode(code))) _code.clear();
  }

  @override
  Widget build(BuildContext context) {
    final panier = context.watch<Panier>();
    final contenu = panier.contenu;

    if (contenu == null || contenu.lignes.isEmpty) {
      return Center(
        child: panier.occupe
            ? const CircularProgressIndicator()
            : Column(mainAxisSize: MainAxisSize.min, children: [
                const Icon(Icons.shopping_cart_outlined,
                    size: 56, color: Couleurs.lien),
                const SizedBox(height: 12),
                const Text('Ton panier est vide.'),
                const SizedBox(height: 16),
                FilledButton(
                  onPressed: () => widget.ouvrirBoutique(),
                  child: const Text('Voir la boutique'),
                ),
              ]),
      );
    }

    final libre = !panier.occupe;
    return Column(children: [
      SizedBox(height: 3, child: libre ? null : const LinearProgressIndicator()),
      Expanded(
        child: RefreshIndicator(
          onRefresh: () => agir(context, (api) => api.panier()),
          child: ListView(padding: const EdgeInsets.all(16), children: [
            for (final l in contenu.lignes) _LignePanier(l, libre: libre),
            const SizedBox(height: 8),
            Row(children: [
              Expanded(
                child: TextField(
                  controller: _code,
                  textCapitalization: TextCapitalization.characters,
                  decoration: const InputDecoration(labelText: 'Code promo'),
                  onSubmitted: (_) => _appliquer(),
                ),
              ),
              TextButton(
                  onPressed: libre ? _appliquer : null,
                  child: const Text('Appliquer')),
            ]),
            for (final c in contenu.codes)
              Align(
                alignment: Alignment.centerLeft,
                child: InputChip(
                  label: Text(c.toUpperCase()),
                  onDeleted:
                      libre ? () => agir(context, (api) => api.retirerCode(c)) : null,
                ),
              ),
            const SizedBox(height: 12),
            Totaux(contenu),
          ]),
        ),
      ),
      Padding(
        padding: const EdgeInsets.all(16),
        child: SizedBox(
          width: double.infinity,
          child: FilledButton(
            onPressed: libre
                ? () => Navigator.of(context).push(MaterialPageRoute<void>(
                    builder: (_) => const EcranValidation()))
                : null,
            child: Text('Commander · ${euros(contenu.total)}'),
          ),
        ),
      ),
    ]);
  }
}

class _LignePanier extends StatelessWidget {
  const _LignePanier(this.ligne, {required this.libre});
  final Ligne ligne;
  final bool libre;

  @override
  Widget build(BuildContext context) {
    final l = ligne;
    return Card(
      elevation: 0,
      color: Couleurs.fond,
      child: Padding(
        padding: const EdgeInsets.all(10),
        child: Row(children: [
          SizedBox(width: 72, height: 72, child: PhotoProduit(url: l.image)),
          const SizedBox(width: 12),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(l.nom, style: const TextStyle(fontWeight: FontWeight.w600)),
              if (l.details.isNotEmpty)
                Text(l.details, style: const TextStyle(fontSize: 12)),
              Text(euros(l.total), style: stylePrix),
              Row(children: [
                IconButton(
                  tooltip: 'Moins',
                  onPressed: libre && l.quantite > 1
                      ? () => agir(
                          context, (a) => a.changerQuantite(l.cle, l.quantite - 1))
                      : null,
                  icon: const Icon(Icons.remove, size: 18),
                ),
                Text('${l.quantite}'),
                IconButton(
                  tooltip: 'Plus',
                  onPressed: libre && l.quantite < l.maximum
                      ? () => agir(
                          context, (a) => a.changerQuantite(l.cle, l.quantite + 1))
                      : null,
                  icon: const Icon(Icons.add, size: 18),
                ),
                const Spacer(),
                IconButton(
                  tooltip: 'Retirer',
                  onPressed:
                      libre ? () => agir(context, (a) => a.retirer(l.cle)) : null,
                  icon: const Icon(Icons.delete_outline),
                ),
              ]),
            ]),
          ),
        ]),
      ),
    );
  }
}

class Totaux extends StatelessWidget {
  const Totaux(this.contenu, {super.key});
  final ContenuPanier contenu;

  @override
  Widget build(BuildContext context) {
    Widget rang(String nom, String valeur, [TextStyle? style]) => Padding(
          padding: const EdgeInsets.symmetric(vertical: 3),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [Text(nom, style: style), Text(valeur, style: style)],
          ),
        );
    return Column(children: [
      rang('Sous-total', euros(contenu.sousTotal)),
      if (contenu.remise > 0) rang('Remise', euros(-contenu.remise)),
      if (contenu.livraisons.isNotEmpty)
        rang('Livraison',
            contenu.livraison == 0 ? 'Offerte' : euros(contenu.livraison)),
      const Divider(),
      rang('Total TTC', euros(contenu.total), stylePrix.copyWith(fontSize: 18)),
      rang('dont TVA', euros(contenu.tva), const TextStyle(fontSize: 12)),
    ]);
  }
}
