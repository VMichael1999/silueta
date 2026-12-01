/// Ranura de prenda en el probador y orden fijo de pintado.
enum Ranura {
  top('top', 'Arriba'),
  bottom('bottom', 'Abajo'),
  outer('outer', 'Abrigo'),
  entero('entero', 'Vestido'),
  pies('pies', 'Calzado');

  const Ranura(this.clave, this.etiqueta);

  final String clave;
  final String etiqueta;

  static Ranura desdeClave(String clave) {
    return Ranura.values.firstWhere(
      (r) => r.clave == clave,
      orElse: () => Ranura.top,
    );
  }
}

/// Mapeo oficial de cada tipo de prenda a su ranura (`RANURA` en el prototipo).
const Map<String, Ranura> ranuraDe = {
  'camiseta': Ranura.top,
  'camisa': Ranura.top,
  'hoodie': Ranura.top,
  'pantalon': Ranura.bottom,
  'jean': Ranura.bottom,
  'falda': Ranura.bottom,
  'abrigo': Ranura.outer,
  'saco': Ranura.outer,
  'vestido': Ranura.entero,
  'zapatilla': Ranura.pies,
  'bota': Ranura.pies,
};

/// Orden fijo de pintado de las capas de atrás hacia adelante (`CAPAS` en el prototipo):
/// `bottom → entero → top → outer → pies`.
const List<Ranura> ordenCapasPintado = [
  Ranura.bottom,
  Ranura.entero,
  Ranura.top,
  Ranura.outer,
  Ranura.pies,
];
