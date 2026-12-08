import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'api.dart';
import 'config.dart';
import 'ecrans/accueil.dart';
import 'ecrans/boutique.dart';
import 'ecrans/commandes.dart';
import 'ecrans/panier.dart';
import 'panier.dart';
import 'theme.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Config.charger();
  final api = Api();
  await api.charger();
  final panier = Panier(api);
  await panier.charger();
  panier.actualiser().ignore(); // boutique éteinte : l'accueil affichera l'erreur
  runApp(AppliCultureVelib(panier));
}

class AppliCultureVelib extends StatelessWidget {
  const AppliCultureVelib(this.panier, {super.key});
  final Panier panier;

  @override
  Widget build(BuildContext context) => ChangeNotifierProvider.value(
        value: panier,
        child: MaterialApp(
          title: 'Culture Vélib',
          debugShowCheckedModeBanner: false,
          theme: themeCultureVelib,
          home: const Coquille(),
        ),
      );
}

/// Barre du bas et ses quatre onglets.
class Coquille extends StatefulWidget {
  const Coquille({super.key});

  @override
  State<Coquille> createState() => _CoquilleState();
}

class _CoquilleState extends State<Coquille> {
  int _onglet = 0;
  int? _categorie;
  int _visite = 0; // change la clé de l'écran Boutique pour appliquer le rayon demandé

  void _ouvrirBoutique([int? categorie]) => setState(() {
        _categorie = categorie;
        _visite++;
        _onglet = 1;
      });

  @override
  Widget build(BuildContext context) {
    final nombre = context.watch<Panier>().nombre;
    return Scaffold(
      appBar: AppBar(
        title: Text(
          const ['Culture Vélib', 'Boutique', 'Panier', 'Mes commandes'][_onglet],
          style: const TextStyle(
              fontWeight: FontWeight.w800, fontStyle: FontStyle.italic),
        ),
      ),
      body: IndexedStack(
        index: _onglet,
        children: [
          EcranAccueil(ouvrirBoutique: _ouvrirBoutique),
          EcranBoutique(key: ValueKey(_visite), categorie: _categorie),
          EcranPanier(ouvrirBoutique: _ouvrirBoutique),
          const EcranCommandes(),
        ],
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _onglet,
        onDestinationSelected: (i) => setState(() => _onglet = i),
        destinations: [
          const NavigationDestination(icon: Icon(Icons.home_outlined), label: 'Accueil'),
          const NavigationDestination(icon: Icon(Icons.pedal_bike), label: 'Boutique'),
          NavigationDestination(
            icon: Badge(
              isLabelVisible: nombre > 0,
              label: Text('$nombre'),
              child: const Icon(Icons.shopping_cart_outlined),
            ),
            label: 'Panier',
          ),
          const NavigationDestination(
              icon: Icon(Icons.receipt_long_outlined), label: 'Commandes'),
        ],
      ),
    );
  }
}
