import 'package:equatable/equatable.dart';

/// Línea de producto dentro de la bolsa o de un pedido (`LineaBolsa` en sección 6).
class LineaBolsa extends Equatable {
  const LineaBolsa({
    required this.prendaId,
    required this.talla,
    required this.colorIndice,
    required this.cantidad,
  });

  final String prendaId;
  final String talla;
  final int colorIndice;
  final int cantidad;

  LineaBolsa copyWith({
    String? prendaId,
    String? talla,
    int? colorIndice,
    int? cantidad,
  }) {
    return LineaBolsa(
      prendaId: prendaId ?? this.prendaId,
      talla: talla ?? this.talla,
      colorIndice: colorIndice ?? this.colorIndice,
      cantidad: cantidad ?? this.cantidad,
    );
  }

  @override
  List<Object?> get props => [prendaId, talla, colorIndice, cantidad];
}

/// Resumen de importes calculados para la bolsa y el pago (`CalcularTotales`).
class TotalesBolsa extends Equatable {
  const TotalesBolsa({
    required this.cantidadItems,
    required this.subtotal,
    required this.costoEnvio,
    required this.total,
    required this.envioGratis,
  });

  final int cantidadItems;
  final double subtotal;
  final double costoEnvio;
  final double total;
  final bool envioGratis;

  @override
  List<Object?> get props => [
        cantidadItems,
        subtotal,
        costoEnvio,
        total,
        envioGratis,
      ];
}
