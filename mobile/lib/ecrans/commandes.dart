import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../composants.dart';
import '../modeles.dart';
import '../panier.dart';
import '../theme.dart';

class EcranCommandes extends StatelessWidget {
  const EcranCommandes({super.key});

  static String _date(DateTime d) =>
      '${'${d.day}'.padLeft(2, '0')}/${'${d.month}'.padLeft(2, '0')}/${d.year}';

  @override
  Widget build(BuildContext context) {
    final panier = context.watch<Panier>();
    if (panier.commandes.isEmpty) {
      return const Center(child: Text('Tes commandes apparaîtront ici.'));
    }
    return RefreshIndicator(
      onRefresh: () async {
        try {
          await panier.actualiserCommandes();
        } catch (e) {
          if (context.mounted) annoncer(context, e);
        }
      },
      child: ListView(
        padding: const EdgeInsets.all(16),
        physics: const AlwaysScrollableScrollPhysics(),
        children: [
          const Text('Tire vers le bas pour actualiser le suivi.',
              style: TextStyle(fontSize: 12)),
          const SizedBox(height: 8),
          for (final c in panier.commandes)
            Card(
              elevation: 0,
              color: Couleurs.fond,
              child: ListTile(
                title: Text('Commande n° ${c.id}',
                    style: const TextStyle(fontWeight: FontWeight.w600)),
                subtitle: Text('${_date(c.date)}\n${c.statutLisible}'),
                trailing: Text(euros(c.total), style: stylePrix),
              ),
            ),
        ],
      ),
    );
  }
}
