/// Le numéro reste sur le téléphone : seul un jeton part vers la boutique, comme le fait Stripe.
/// On n'accepte que les numéros de test publiés par Stripe, jamais une vraie carte.
const carteAcceptee = '4242 4242 4242 4242';
const carteRefusee = '4000 0000 0000 0002';

String? jetonPour(String numero) => switch (numero.replaceAll(RegExp(r'\D'), '')) {
      '4242424242424242' => 'test_accepte',
      '4000000000000002' => 'test_refuse',
      _ => null,
    };

bool expirationValide(String valeur, DateTime maintenant) {
  final m = RegExp(r'^(\d{2})\s*/\s*(\d{2})$').firstMatch(valeur.trim());
  if (m == null) return false;
  final mois = int.parse(m[1]!);
  if (mois < 1 || mois > 12) return false;
  return DateTime(2000 + int.parse(m[2]!), mois + 1).isAfter(maintenant);
}
