import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../carte_test.dart';
import '../composants.dart';
import '../modeles.dart';
import '../panier.dart';
import '../theme.dart';
import 'page.dart';
import 'panier.dart';

/// Les trois étapes : coordonnées, livraison, paiement.
class EcranValidation extends StatefulWidget {
  const EcranValidation({super.key});

  @override
  State<EcranValidation> createState() => _EcranValidationState();
}

class _EcranValidationState extends State<EcranValidation> {
  final _formAdresse = GlobalKey<FormState>();
  final _formCarte = GlobalKey<FormState>();
  final _champs = {
    for (final c in ['prenom', 'nom', 'email', 'telephone', 'rue', 'cp', 'ville'])
      c: TextEditingController(),
  };
  final _numero = TextEditingController();
  final _expiration = TextEditingController();
  final _cvc = TextEditingController();

  int _etape = 0;
  String? _paiement;
  bool _accepte = false;
  bool _envoi = false;
  String? _erreur;

  @override
  void dispose() {
    for (final c in [..._champs.values, _numero, _expiration, _cvc]) {
      c.dispose();
    }
    super.dispose();
  }

  String _v(String champ) => _champs[champ]!.text.trim();

  Json get _adresse => {
        'first_name': _v('prenom'),
        'last_name': _v('nom'),
        'address_1': _v('rue'),
        'city': _v('ville'),
        'postcode': _v('cp'),
        'country': 'FR',
        'phone': _v('telephone'),
      };

  Future<void> _continuer() async {
    FocusScope.of(context).unfocus();
    switch (_etape) {
      case 0:
        if (!_formAdresse.currentState!.validate()) return;
        if (await agir(context, (api) => api.adresse(_adresse, _v('email'))) &&
            mounted) {
          // WooCommerce coche le premier mode : on préfère la livraison offerte si on y a droit.
          final offerte = context.read<Panier>().contenu?.livraisons
              .where((m) => m.id.startsWith('free_shipping') && !m.choisi)
              .firstOrNull;
          if (offerte != null) {
            await agir(context, (api) => api.choisirLivraison(offerte.id));
          }
          if (mounted) setState(() => _etape = 1);
        }
      case 1:
        setState(() => _etape = 2);
      default:
        await _payer();
    }
  }

  Future<void> _payer() async {
    final panier = context.read<Panier>();
    if (_envoi || panier.occupe) return;
    final String? probleme;
    if (_paiement == null) {
      probleme = 'Choisis un moyen de paiement.';
    } else if (!_accepte) {
      probleme = 'Accepte les conditions générales de vente pour continuer.';
    } else {
      probleme = null;
    }
    if (probleme != null) {
      setState(() => _erreur = probleme);
      return;
    }
    String? jeton;
    if (_paiement == 'cv_carte_test') {
      if (!_formCarte.currentState!.validate()) return;
      jeton = jetonPour(_numero.text);
    }

    setState(() {
      _envoi = true;
      _erreur = null;
    });
    try {
      final commande = await panier.commander(
        adresse: _adresse,
        email: _v('email'),
        paiement: _paiement!,
        jetonCarte: jeton,
      );
      if (!mounted) return;
      await Navigator.of(context).pushReplacement(
          MaterialPageRoute<void>(builder: (_) => EcranMerci(commande)));
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _envoi = false;
        _erreur = '$e';
      });
      // Le total a pu changer (code promo retiré, stock) : on le relit.
      await agir(context, (api) => api.panier());
    }
  }

  @override
  Widget build(BuildContext context) {
    final panier = context.watch<Panier>();
    final contenu = panier.contenu;
    final occupe = _envoi || panier.occupe;

    return PopScope(
      canPop: !_envoi, // pas de retour pendant le paiement
      child: Scaffold(
        appBar: AppBar(title: const Text('Commander')),
        body: contenu == null
            ? const Attente()
            : Stepper(
                currentStep: _etape,
                onStepTapped: (i) {
                  if (!occupe && i < _etape) setState(() => _etape = i);
                },
                onStepContinue: occupe ? null : _continuer,
                onStepCancel:
                    occupe || _etape == 0 ? null : () => setState(() => _etape--),
                controlsBuilder: (context, d) => Padding(
                  padding: const EdgeInsets.only(top: 16),
                  child: Row(children: [
                    Expanded(
                      child: FilledButton(
                        onPressed: d.onStepContinue,
                        child: occupe
                            ? const SizedBox.square(
                                dimension: 20,
                                child: CircularProgressIndicator(strokeWidth: 2))
                            : Text(
                                _etape < 2 ? 'Continuer' : _libellePaiement(contenu)),
                      ),
                    ),
                    if (_etape > 0)
                      TextButton(
                          onPressed: d.onStepCancel, child: const Text('Retour')),
                  ]),
                ),
                steps: [
                  Step(
                    title: const Text('Coordonnées'),
                    isActive: _etape >= 0,
                    state: _etape > 0 ? StepState.complete : StepState.indexed,
                    content: _coordonnees(),
                  ),
                  Step(
                    title: const Text('Livraison'),
                    isActive: _etape >= 1,
                    state: _etape > 1 ? StepState.complete : StepState.indexed,
                    content: _livraison(contenu, occupe),
                  ),
                  Step(
                    title: const Text('Paiement'),
                    isActive: _etape >= 2,
                    content: _paiements(contenu, occupe),
                  ),
                ],
              ),
      ),
    );
  }

  String _libellePaiement(ContenuPanier c) =>
      '${_paiement == 'bacs' ? 'Commander' : 'Payer'} · ${euros(c.total)}';

  Widget _coordonnees() {
    Widget champ(String cle, String nom,
            {TextInputType? type,
            RegExp? format,
            String? aide,
            bool requis = true}) =>
        Padding(
          padding: const EdgeInsets.only(top: 10),
          child: TextFormField(
            controller: _champs[cle],
            keyboardType: type,
            textInputAction: TextInputAction.next,
            decoration: InputDecoration(labelText: nom),
            validator: (v) {
              final t = (v ?? '').trim();
              if (t.isEmpty) return requis ? 'À remplir' : null;
              return format != null && !format.hasMatch(t) ? aide : null;
            },
          ),
        );
    return Form(
      key: _formAdresse,
      child: Column(children: [
        champ('prenom', 'Prénom'),
        champ('nom', 'Nom'),
        champ('email', 'E-mail',
            type: TextInputType.emailAddress,
            format: RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$'),
            aide: 'E-mail invalide'),
        champ('telephone', 'Téléphone (facultatif)',
            type: TextInputType.phone, requis: false),
        champ('rue', 'Adresse'),
        champ('cp', 'Code postal',
            type: TextInputType.number, format: RegExp(r'^\d{5}$'), aide: '5 chiffres'),
        champ('ville', 'Ville'),
      ]),
    );
  }

  Widget _option({
    required bool choisi,
    required String titre,
    String? detail,
    String? droite,
    VoidCallback? auClic,
  }) =>
      ListTile(
        contentPadding: EdgeInsets.zero,
        selected: choisi,
        leading: Icon(choisi ? Icons.radio_button_checked : Icons.radio_button_off),
        title: Text(titre),
        subtitle: detail == null ? null : Text(detail),
        trailing: droite == null ? null : Text(droite, style: stylePrix),
        onTap: auClic,
      );

  Widget _livraison(ContenuPanier c, bool occupe) => Column(children: [
        if (!c.livraisonNecessaire) const Text('Rien à expédier pour cette commande.'),
        for (final m in c.livraisons)
          _option(
            choisi: m.choisi,
            titre: m.nom,
            droite: m.prix == 0 ? 'Gratuit' : euros(m.prix),
            auClic: occupe
                ? null
                : () => agir(context, (api) => api.choisirLivraison(m.id)),
          ),
        const SizedBox(height: 8),
        Totaux(c),
      ]);

  Widget _paiements(ContenuPanier c, bool occupe) => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (c.paiements.contains('cv_carte_test'))
            _option(
              choisi: _paiement == 'cv_carte_test',
              titre: 'Carte bancaire (test)',
              detail: 'Simulation : aucun argent débité',
              auClic: occupe ? null : () => setState(() => _paiement = 'cv_carte_test'),
            ),
          if (_paiement == 'cv_carte_test') _carte(),
          if (c.paiements.contains('bacs'))
            _option(
              choisi: _paiement == 'bacs',
              titre: 'Virement bancaire',
              detail: 'Commande préparée à réception du virement',
              auClic: occupe ? null : () => setState(() => _paiement = 'bacs'),
            ),
          const Divider(),
          Totaux(c),
          CheckboxListTile(
            contentPadding: EdgeInsets.zero,
            controlAffinity: ListTileControlAffinity.leading,
            value: _accepte,
            onChanged: occupe ? null : (v) => setState(() => _accepte = v ?? false),
            title: const Text("J'ai lu et j'accepte les conditions générales de vente"),
          ),
          TextButton(
            onPressed: () => Navigator.of(context).push(MaterialPageRoute<void>(
              builder: (_) => const EcranPage(
                  'Conditions générales', 'conditions-generales-de-vente'),
            )),
            child: const Text('Lire les conditions'),
          ),
          if (_erreur != null)
            Text(_erreur!,
                style: const TextStyle(
                    color: Couleurs.erreur, fontWeight: FontWeight.w600)),
        ],
      );

  Widget _carte() => Container(
        padding: const EdgeInsets.all(12),
        color: Couleurs.gris,
        child: Form(
          key: _formCarte,
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            const Text("N'entre jamais ta vraie carte ici.",
                style: TextStyle(fontWeight: FontWeight.w600)),
            TextButton(
              onPressed: () => setState(() {
                _numero.text = carteAcceptee;
                _expiration.text = '12/30';
                _cvc.text = '123';
              }),
              child: const Text('Remplir avec la carte de test'),
            ),
            TextFormField(
              controller: _numero,
              keyboardType: TextInputType.number,
              decoration: const InputDecoration(labelText: 'Numéro de carte de test'),
              validator: (v) => jetonPour(v ?? '') == null
                  ? 'Cartes de test seulement : $carteAcceptee'
                  : null,
            ),
            const SizedBox(height: 10),
            Row(children: [
              Expanded(
                child: TextFormField(
                  controller: _expiration,
                  keyboardType: TextInputType.datetime,
                  decoration: const InputDecoration(labelText: 'MM/AA'),
                  validator: (v) => expirationValide(v ?? '', DateTime.now())
                      ? null
                      : 'Date invalide',
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: TextFormField(
                  controller: _cvc,
                  keyboardType: TextInputType.number,
                  inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                  decoration: const InputDecoration(labelText: 'CVC'),
                  validator: (v) => (v ?? '').length == 3 ? null : '3 chiffres',
                ),
              ),
            ]),
          ]),
        ),
      );
}

class EcranMerci extends StatelessWidget {
  const EcranMerci(this.commande, {super.key});
  final Commande commande;

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: const Text('Merci !'), automaticallyImplyLeading: false),
        body: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: Column(children: [
              const Icon(Icons.check_circle, size: 72, color: Couleurs.lien),
              const SizedBox(height: 16),
              Text('Commande n° ${commande.id}',
                  style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w800)),
              const SizedBox(height: 6),
              Text(euros(commande.total), style: stylePrix.copyWith(fontSize: 20)),
              const SizedBox(height: 6),
              Text(commande.statutLisible),
              const SizedBox(height: 12),
              Text(
                commande.paiement == 'bacs'
                    ? 'Les coordonnées bancaires sont dans ton e-mail. '
                        'Indique le n° ${commande.id} en référence du virement.'
                    : 'Paiement de test accepté. On prépare ta commande.',
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 24),
              FilledButton(
                onPressed: () => Navigator.of(context).popUntil((r) => r.isFirst),
                child: const Text('Retour à la boutique'),
              ),
            ]),
          ),
        ),
      );
}
