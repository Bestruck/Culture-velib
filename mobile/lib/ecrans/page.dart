import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../composants.dart';
import '../panier.dart';

/// Affiche une page WordPress (ici, les CGV).
class EcranPage extends StatefulWidget {
  const EcranPage(this.titre, this.slug, {super.key});
  final String titre, slug;

  @override
  State<EcranPage> createState() => _EcranPageState();
}

class _EcranPageState extends State<EcranPage> {
  late Future<String> _texte = _charger();

  Future<String> _charger() => context.read<Panier>().api.page(widget.slug);

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: Text(widget.titre)),
        body: FutureBuilder(
          future: _texte,
          builder: (context, etat) => SingleChildScrollView(
            padding: const EdgeInsets.all(20),
            child: etat.connectionState != ConnectionState.done
                ? const Attente()
                : etat.hasError
                    ? BlocErreur(etat.error!, reessayer: () {
                        final suite = _charger();
                        setState(() => _texte = suite);
                      })
                    : Text(etat.data!, style: const TextStyle(height: 1.5)),
          ),
        ),
      );
}
