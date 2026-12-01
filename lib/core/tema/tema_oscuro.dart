import 'package:flutter/material.dart';
import 'package:silueta/core/tema/colores.dart';
import 'package:silueta/core/tema/dimensiones.dart';
import 'package:silueta/core/tema/tipografia.dart';

/// Tema oscuro único de Silueta v1: hueso (`#EDE7DF`) sobre negro (`#0B0B0C`),
/// sin sombras difusas y con bordes interiores de 1 px (`#26262A`).
abstract final class SiluetaTemaOscuro {
  static ThemeData get theme {
    return ThemeData(
      useMaterial3: true,
      brightness: Brightness.dark,
      fontFamily: SiluetaTipografia.familia,
      scaffoldBackgroundColor: SiluetaColores.bg,
      canvasColor: SiluetaColores.surf,
      cardColor: SiluetaColores.surf,
      dividerColor: SiluetaColores.line2,
      splashFactory: NoSplash.splashFactory,
      highlightColor: Colors.transparent,
      hoverColor: Colors.transparent,
      colorScheme: const ColorScheme.dark(
        primary: SiluetaColores.ink,
        onPrimary: SiluetaColores.bg,
        secondary: SiluetaColores.ac,
        onSecondary: Colors.white,
        surface: SiluetaColores.surf,
        onSurface: SiluetaColores.ink,
        error: SiluetaColores.mal,
        onError: Colors.white,
      ),
      textTheme: TextTheme(
        displayLarge: SiluetaTipografia.ttl(size: 30),
        headlineMedium: SiluetaTipografia.ttl(size: 24),
        titleLarge: SiluetaTipografia.ttl(size: 20),
        bodyLarge: SiluetaTipografia.cuerpo(size: 15),
        bodyMedium: SiluetaTipografia.cuerpo(size: 14),
        bodySmall: SiluetaTipografia.lbl(),
      ),
      cardTheme: const CardTheme(
        color: SiluetaColores.surf,
        elevation: 0,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(
          borderRadius: SiluetaDimensiones.br3,
          side: BorderSide(color: SiluetaColores.line, width: 1),
        ),
      ),
    );
  }
}
