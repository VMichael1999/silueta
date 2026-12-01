import 'package:flutter/material.dart';
import 'package:silueta/core/tema/colores.dart';

/// Una sola tipografía en toda la app: `Archivo` (pesos 300–700).
/// Títulos en versalita/mayúsculas con `letter-spacing: -0.035em`;
/// etiquetas (`ceja`) en mayúsculas con `letter-spacing: 0.30em`.
abstract final class SiluetaTipografia {
  static const String familia = 'Archivo';

  static TextStyle archivo({
    double size = 15,
    FontWeight weight = FontWeight.w400,
    Color color = SiluetaColores.ink,
    double? letterSpacing,
    double? height,
    TextDecoration? decoration,
  }) {
    return TextStyle(
      fontFamily: familia,
      fontSize: size,
      fontWeight: weight,
      color: color,
      letterSpacing: letterSpacing,
      height: height,
      decoration: decoration ?? TextDecoration.none,
    );
  }

  /// `.ceja` — 600 10px Archivo, letter-spacing .3em, uppercase.
  static TextStyle ceja({Color color = SiluetaColores.ink2}) => archivo(
        size: 10,
        weight: FontWeight.w600,
        color: color,
        letterSpacing: 10 * 0.30,
      );

  /// `.ttl` — 600 28px/1.08 Archivo, letter-spacing -.035em, uppercase.
  static TextStyle ttl({
    double size = 28,
    Color color = SiluetaColores.ink,
  }) =>
      archivo(
        size: size,
        weight: FontWeight.w600,
        color: color,
        height: 1.08,
        letterSpacing: -size * 0.035,
      );

  /// `.nav h2`, `.sec h3`, `.grp h4` — 600 10px Archivo, letter-spacing .3em.
  static TextStyle seccion({Color color = SiluetaColores.ink2}) => archivo(
        size: 10,
        weight: FontWeight.w600,
        color: color,
        letterSpacing: 10 * 0.30,
      );

  /// `.btn` — 600 12px Archivo, letter-spacing .14em, uppercase.
  static TextStyle boton({Color color = SiluetaColores.bg}) => archivo(
        size: 12,
        weight: FontWeight.w600,
        color: color,
        letterSpacing: 12 * 0.14,
      );

  /// `.lbl` — 11.5px color ink2.
  static TextStyle lbl({Color color = SiluetaColores.ink2, double? height}) =>
      archivo(
        size: 11.5,
        weight: FontWeight.w400,
        color: color,
        height: height,
      );

  /// `.desc` — 13.5px/1.68 color ink2.
  static TextStyle desc({Color color = SiluetaColores.ink2}) => archivo(
        size: 13.5,
        weight: FontWeight.w400,
        color: color,
        height: 1.68,
      );

  /// Cuerpo general de 14–15 px.
  static TextStyle cuerpo({
    double size = 14,
    FontWeight weight = FontWeight.w400,
    Color color = SiluetaColores.ink,
    double? height,
  }) =>
      archivo(
        size: size,
        weight: weight,
        color: color,
        height: height,
      );
}
