import 'package:equatable/equatable.dart';
import 'package:flutter/material.dart';
import 'package:silueta/core/tema/colores.dart';

/// Cuatro variantes de tono de piel del maniquí con los mismos nombres y hex del prototipo.
enum TonoPiel {
  claro('claro', '#E8C9A8', SiluetaColores.pielClaro),
  medio('medio', '#C89A6E', SiluetaColores.pielMedio),
  oliva('oliva', '#A87A4E', SiluetaColores.pielOliva),
  oscuro('oscuro', '#6E4A2E', SiluetaColores.pielOscuro);

  const TonoPiel(this.clave, this.hex, this.color);

  final String clave;
  final String hex;
  final Color color;

  static TonoPiel desdeClave(String clave) {
    return TonoPiel.values.firstWhere(
      (t) => t.clave == clave,
      orElse: () => TonoPiel.medio,
    );
  }
}

/// Cuatro variantes de complexión derivadas de las medidas (altura y peso) del usuario.
enum Complexion {
  delgada('delgada', 0.92),
  media('media', 1.00),
  atletica('atletica', 1.05),
  amplia('amplia', 1.12);

  const Complexion(this.clave, this.factorAncho);
  final String clave;
  final double factorAncho;
}

/// La figura derivada del usuario (`S.modelo` en el prototipo).
class Modelo extends Equatable {
  const Modelo({
    this.id = 'mod_michael_dev',
    required this.listo,
    required this.tono,
    required this.alturaCm,
    required this.pesoKg,
    required this.tallaArriba,
    required this.tallaAbajo,
    required this.tallaCalzado,
  });

  static const Modelo inicialDemo = Modelo(
    id: 'mod_michael_dev',
    listo: true,
    tono: TonoPiel.medio,
    alturaCm: 176,
    pesoKg: 72,
    tallaArriba: 'M',
    tallaAbajo: '32',
    tallaCalzado: '41',
  );

  final String id;
  final bool listo;
  final TonoPiel tono;
  final int alturaCm;
  final int pesoKg;
  final String tallaArriba;
  final String tallaAbajo;
  final String tallaCalzado;

  Complexion get complexion {
    final alturaM = alturaCm / 100.0;
    final imc = pesoKg / (alturaM * alturaM);
    if (imc < 20.5) return Complexion.delgada;
    if (imc < 24.2) return Complexion.media;
    if (imc < 26.8) return Complexion.atletica;
    return Complexion.amplia;
  }

  Modelo copyWith({
    String? id,
    bool? listo,
    TonoPiel? tono,
    int? alturaCm,
    int? pesoKg,
    String? tallaArriba,
    String? tallaAbajo,
    String? tallaCalzado,
  }) {
    return Modelo(
      id: id ?? this.id,
      listo: listo ?? this.listo,
      tono: tono ?? this.tono,
      alturaCm: alturaCm ?? this.alturaCm,
      pesoKg: pesoKg ?? this.pesoKg,
      tallaArriba: tallaArriba ?? this.tallaArriba,
      tallaAbajo: tallaAbajo ?? this.tallaAbajo,
      tallaCalzado: tallaCalzado ?? this.tallaCalzado,
    );
  }

  @override
  List<Object?> get props => [
        id,
        listo,
        tono,
        alturaCm,
        pesoKg,
        tallaArriba,
        tallaAbajo,
        tallaCalzado,
      ];
}
