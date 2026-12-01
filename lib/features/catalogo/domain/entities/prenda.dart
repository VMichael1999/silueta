import 'package:equatable/equatable.dart';

/// Variante de color de una prenda del catálogo (`[nombre, hex]`).
class ColorPrenda extends Equatable {
  const ColorPrenda({
    required this.nombre,
    required this.hex,
  });

  final String nombre;
  final String hex;

  @override
  List<Object?> get props => [nombre, hex];
}

/// Producto del catálogo de Silueta (`CAT` en el prototipo).
class Prenda extends Equatable {
  const Prenda({
    required this.id,
    required this.nombre,
    required this.marca,
    required this.tipo,
    required this.familia,
    required this.genero,
    required this.descripcion,
    required this.precio,
    this.precioAntes,
    required this.colores,
    required this.tallas,
    required this.sinStock,
    required this.tallaSugerida,
  });

  final String id;
  final String nombre;
  final String marca;
  final String tipo;
  final String familia;
  final String genero;
  final String descripcion;
  final double precio;
  final double? precioAntes;
  final List<ColorPrenda> colores;
  final List<String> tallas;
  final List<String> sinStock;
  final String tallaSugerida;

  String colorHexEn(int indice) {
    if (colores.isEmpty) return '#EDE7DF';
    final idx = indice.clamp(0, colores.length - 1);
    return colores[idx].hex;
  }

  String colorNombreEn(int indice) {
    if (colores.isEmpty) return '';
    final idx = indice.clamp(0, colores.length - 1);
    return colores[idx].nombre;
  }

  String get consejoCalce {
    if (id == 'lino' || id == 'camisero') return 'amplio';
    if (id == 'saco' || id == 'columna') return 'ceñido';
    return 'fiel a la talla';
  }

  @override
  List<Object?> get props => [
        id,
        nombre,
        marca,
        tipo,
        familia,
        genero,
        descripcion,
        precio,
        precioAntes,
        colores,
        tallas,
        sinStock,
        tallaSugerida,
      ];
}
