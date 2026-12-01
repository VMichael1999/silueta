import 'package:flutter/material.dart';

/// Escala estricta de 4 pasos de esquinas redondeadas + píldora (`StadiumBorder`).
/// Ningún componente de la app usa esquina viva ni otro valor de radio.
abstract final class SiluetaDimensiones {
  /// 12 px — miniaturas, etiquetas chicas.
  static const double r1 = 12.0;

  /// 16 px — campos de texto, tallas, avisos, toast.
  static const double r2 = 16.0;

  /// 22 px — tarjetas de producto, cajas de filas, ranuras, opciones.
  static const double r3 = 22.0;

  /// 30 px — escena del probador, foto de la ficha, hojas inferiores.
  static const double r4 = 30.0;

  /// Píldora — botones, chips, contadores, etiquetas de estado.
  static const double rp = 999.0;

  static const BorderRadius br1 = BorderRadius.all(Radius.circular(r1));
  static const BorderRadius br2 = BorderRadius.all(Radius.circular(r2));
  static const BorderRadius br3 = BorderRadius.all(Radius.circular(r3));
  static const BorderRadius br4 = BorderRadius.all(Radius.circular(r4));
  static const BorderRadius brPildora = BorderRadius.all(Radius.circular(rp));

  static const ShapeBorder pildoraShape = StadiumBorder();

  /// Objetivo táctil mínimo de accesibilidad (44 px).
  static const double minTouchTarget = 44.0;

  /// Formato de moneda en dólares estadounidenses (`$240.00`).
  static String usd(num valor) => '\$${valor.toDouble().toStringAsFixed(2)}';

  /// Formato entero de moneda para tarjetas del catálogo (`$240`).
  static String usd0(num valor) => '\$${valor.round()}';
}
