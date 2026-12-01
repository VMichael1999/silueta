/// Las 23 rutas oficiales de Silueta (Sección 5 de `silueta-prompt-flutter.md`).
abstract final class NombresRuta {
  static const String splash = '/';
  static const String bienvenida = '/bienvenida';
  static const String ingresar = '/ingresar';
  static const String crearCuenta = '/crear';

  // Pestañas del ShellRoute
  static const String probador = '/probador';
  static const String tienda = '/tienda';
  static const String looks = '/looks';
  static const String bolsa = '/bolsa';

  // Modelo y privacidad
  static const String modelo = '/modelo';
  static const String modeloCamara = '/modelo/camara';
  static const String modeloMedidas = '/modelo/medidas';
  static const String modeloPrivacidad = '/modelo/privacidad';

  // Catálogo
  static const String buscar = '/buscar';
  static String producto(String id) => '/producto/$id';

  // Probador y generación
  static const String probando = '/probando';
  static const String resultado = '/resultado';
  static const String comparar = '/comparar';

  // Pago y pedidos
  static const String pago = '/pago';
  static const String confirmado = '/confirmado';
  static String seguimientoPedido(String id) => '/pedido/$id';
  static const String pedidos = '/pedidos';

  // Cuenta
  static const String perfil = '/perfil';
  static const String avisos = '/avisos';
}
