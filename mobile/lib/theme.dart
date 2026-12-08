import 'package:flutter/material.dart';

/// Couleurs de la charte (charte/CHARTE.md), les mêmes que theme.json.
class Couleurs {
  static const nuit = Color(0xFF0D1B2A);
  static const velib = Color(0xFF0099FF);
  static const lien = Color(0xFF0077CC);
  static const gris = Color(0xFFE9EEF2);
  static const fond = Color(0xFFF5F8FA);
  static const erreur = Color(0xFFB3261E);
}

const stylePrix = TextStyle(
  color: Couleurs.lien,
  fontWeight: FontWeight.w800,
  fontStyle: FontStyle.italic,
);

final themeCultureVelib = ThemeData(
  fontFamily: 'Montserrat',
  scaffoldBackgroundColor: Colors.white,
  colorScheme: ColorScheme.fromSeed(
    seedColor: Couleurs.lien,
    primary: Couleurs.lien,
    onPrimary: Colors.white,
    surface: Colors.white,
    onSurface: Couleurs.nuit,
    error: Couleurs.erreur,
  ),
  appBarTheme: const AppBarTheme(
    backgroundColor: Couleurs.nuit,
    foregroundColor: Colors.white,
  ),
  filledButtonTheme: FilledButtonThemeData(
    style: FilledButton.styleFrom(
      minimumSize: const Size(64, 50),
      textStyle: const TextStyle(
        fontFamily: 'Montserrat',
        fontWeight: FontWeight.w600,
        fontSize: 15,
      ),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
    ),
  ),
  inputDecorationTheme: const InputDecorationTheme(
    border: OutlineInputBorder(),
    isDense: true,
  ),
  navigationBarTheme: const NavigationBarThemeData(
    backgroundColor: Colors.white,
    indicatorColor: Couleurs.gris,
  ),
);
