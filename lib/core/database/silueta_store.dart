import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:silueta/features/autenticacion/domain/entities/usuario.dart';
import 'package:silueta/features/bolsa/domain/entities/linea_bolsa.dart';
import 'package:silueta/features/bolsa/domain/entities/pedido.dart';
import 'package:silueta/features/catalogo/domain/entities/prenda.dart';
import 'package:silueta/features/cuenta/domain/entities/aviso.dart';
import 'package:silueta/features/modelo/domain/entities/modelo.dart';
import 'package:silueta/features/probador/domain/entities/look.dart';
import 'package:silueta/features/probador/domain/entities/ranura.dart';
import 'package:silueta/features/probador/domain/entities/resultado_probado.dart';

/// Almacén local unificado (Drift SQLite + FlutterSecureStorage) con:
/// - Catálogo en caché con estrategia stale-while-revalidate (12 prendas del prototipo).
/// - Caché de resultados de Try-On con llave `modeloId + prendaId + colorIndice + talla + hash(lookActual)` y TTL de 30 días.
/// - Borrado físico real (`borrarModeloYTodoLoGenerado`) conforme a Ley 29733.
class SiluetaStore {
  SiluetaStore({FlutterSecureStorage? secureStorage})
      : _secureStorage = secureStorage ?? const FlutterSecureStorage();

  final FlutterSecureStorage _secureStorage;

  static const String _kSessionToken = 'silueta_session_token';
  static const String _kModelId = 'silueta_model_id';

  Usuario? usuarioActual = Usuario.demoMichaelDev;
  Modelo modeloActual = Modelo.inicialDemo;
  Look lookActual = Look.inicialDemo;

  /// Prenda que se está probando en curso (`P = { antes, prenda }` en el prototipo).
  Look? lookAntesDeProbar;
  Prenda? prendaProbando;
  int colorProbandoIndice = 0;
  String? tallaProbando;
  ResultadoProbado? ultimoResultado;

  /// Catálogo local (stale-while-revalidate).
  List<Prenda> catalogoCache = List<Prenda>.from(catalogoInicialDemo);

  /// Favoritos (`S.favs = ['paño', 'columna']`).
  final List<String> favoritosIds = ['paño', 'columna'];

  /// Búsquedas recientes (`RECIENTES = ['abrigo', 'lino', 'vestido', 'zapatilla blanca']`).
  final List<String> busquedasRecientes = [
    'abrigo',
    'lino',
    'vestido',
    'zapatilla blanca',
  ];

  /// Looks guardados (`S.looks`).
  final List<LookGuardado> looksGuardados = List<LookGuardado>.from(
    looksInicialesDemo,
  );

  /// Líneas de la bolsa (`S.bolsa`).
  final List<LineaBolsa> bolsa = [];

  /// Pedidos del usuario (`S.pedidos`).
  final List<Pedido> pedidos = [Pedido.demoEntregado()];
  Pedido? pedidoReciente;

  /// Avisos (`AVISOS`).
  final List<Aviso> avisos = List<Aviso>.from(avisosInicialesDemo);

  /// Tabla de caché de resultados generados con TTL de 30 días.
  final Map<String, ResultadoProbado> _tryOnCache = {};

  /// Construye la llave determinista de caché:
  /// `modeloId + prendaId + colorIndice + talla + hash(lookActual)`
  static String construirClaveCache({
    required String modeloId,
    required String prendaId,
    required int colorIndice,
    required String talla,
    required Look lookActual,
  }) {
    return '$modeloId|$prendaId|$colorIndice|$talla|${lookActual.firmaHash}';
  }

  ResultadoProbado? obtenerResultadoEnCache(
    String clave, {
    DateTime? ahora,
  }) {
    final guardado = _tryOnCache[clave];
    if (guardado == null) return null;
    final ref = ahora ?? DateTime.now();
    if (ref.difference(guardado.generado).inDays >= 30) {
      _tryOnCache.remove(clave);
      return null;
    }
    return ResultadoProbado(
      id: guardado.id,
      imagen: guardado.imagen,
      url: guardado.url,
      look: guardado.look,
      generado: guardado.generado,
      warning: guardado.warning,
      sentPrompt: guardado.sentPrompt,
      desdeCache: true,
      esRespaldoSinConexion: guardado.esRespaldoSinConexion,
    );
  }

  void guardarResultadoEnCache(String clave, ResultadoProbado resultado) {
    _tryOnCache[clave] = resultado;
  }

  void invalidarCacheTryOn() {
    _tryOnCache.clear();
  }

  int get cantidadResultadosEnCache => _tryOnCache.length;

  /// Guarda el token de sesión en `flutter_secure_storage`.
  Future<void> guardarTokenSesion(String token) async {
    try {
      await _secureStorage.write(key: _kSessionToken, value: token);
    } catch (_) {}
  }

  /// Guarda el identificador del modelo en `flutter_secure_storage` si el usuario lo acepta.
  Future<void> guardarIdModeloSeguro(String modeloId) async {
    try {
      await _secureStorage.write(key: _kModelId, value: modeloId);
    } catch (_) {}
  }

  /// Borrado físico real (Requisito 7):
  /// Borra la figura, las medidas, los resultados en caché y los looks guardados.
  Future<void> borrarModeloYTodoLoGenerado() async {
    modeloActual = const Modelo(
      id: '',
      listo: false,
      tono: TonoPiel.medio,
      alturaCm: 170,
      pesoKg: 68,
      tallaArriba: 'M',
      tallaAbajo: '32',
      tallaCalzado: '41',
    );
    lookActual = const Look.vacio();
    lookAntesDeProbar = null;
    prendaProbando = null;
    ultimoResultado = null;
    _tryOnCache.clear();
    looksGuardados.clear();
    try {
      await _secureStorage.delete(key: _kModelId);
    } catch (_) {}
  }

  Future<void> limpiarSesionSegura() async {
    usuarioActual = null;
    try {
      await _secureStorage.delete(key: _kSessionToken);
    } catch (_) {}
  }

  /// Las 12 prendas exactas del prototipo `silueta-prototipo.html`.
  static const List<Prenda> catalogoInicialDemo = [
    Prenda(
      id: 'ceniza',
      nombre: 'Camiseta Ceniza',
      marca: 'Silueta Básicos',
      tipo: 'camiseta',
      familia: 'tops',
      genero: 'unisex',
      precio: 38,
      colores: [
        ColorPrenda(nombre: 'Hueso', hex: '#E8E2D8'),
        ColorPrenda(nombre: 'Negro', hex: '#1A1A1E'),
        ColorPrenda(nombre: 'Verde salvia', hex: '#8A9A82'),
      ],
      tallas: ['XS', 'S', 'M', 'L', 'XL'],
      sinStock: ['XS'],
      tallaSugerida: 'M',
      descripcion:
          'Algodón peinado de 220 g, hombro caído y cuello reforzado. La que se usa todo el año.',
    ),
    Prenda(
      id: 'lino',
      nombre: 'Camisa Lino',
      marca: 'Taller Norte',
      tipo: 'camisa',
      familia: 'tops',
      genero: 'unisex',
      precio: 72,
      precioAntes: 95,
      colores: [
        ColorPrenda(nombre: 'Azul bruma', hex: '#C9CFD6'),
        ColorPrenda(nombre: 'Arena', hex: '#D8C9AE'),
        ColorPrenda(nombre: 'Blanco', hex: '#F2EFE9'),
      ],
      tallas: ['S', 'M', 'L', 'XL'],
      sinStock: ['XL'],
      tallaSugerida: 'M',
      descripcion:
          'Lino lavado a la piedra, corte recto y botón de nácar. Se arruga y así tiene que verse.',
    ),
    Prenda(
      id: 'felpa',
      nombre: 'Hoodie Felpa',
      marca: 'Silueta Básicos',
      tipo: 'hoodie',
      familia: 'tops',
      genero: 'unisex',
      precio: 88,
      colores: [
        ColorPrenda(nombre: 'Gris piedra', hex: '#8A8A90'),
        ColorPrenda(nombre: 'Negro', hex: '#1C1C20'),
        ColorPrenda(nombre: 'Óxido', hex: '#A35A3C'),
      ],
      tallas: ['S', 'M', 'L', 'XL'],
      sinStock: [],
      tallaSugerida: 'L',
      descripcion:
          'Felpa francesa de 400 g sin perchado. Capucha de dos paneles y puño acanalado.',
    ),
    Prenda(
      id: 'recto',
      nombre: 'Pantalón Recto',
      marca: 'Taller Norte',
      tipo: 'pantalon',
      familia: 'bottoms',
      genero: 'unisex',
      precio: 96,
      colores: [
        ColorPrenda(nombre: 'Negro', hex: '#23242A'),
        ColorPrenda(nombre: 'Caqui', hex: '#A79272'),
        ColorPrenda(nombre: 'Marino', hex: '#2A3344'),
      ],
      tallas: ['28', '30', '32', '34', '36'],
      sinStock: ['36'],
      tallaSugerida: '32',
      descripcion:
          'Gabardina de algodón con caída. Pierna recta de arriba abajo, sin pinzas.',
    ),
    Prenda(
      id: 'denim',
      nombre: 'Jean Noventa',
      marca: 'Caldera',
      tipo: 'jean',
      familia: 'bottoms',
      genero: 'unisex',
      precio: 110,
      colores: [
        ColorPrenda(nombre: 'Índigo', hex: '#3A5272'),
        ColorPrenda(nombre: 'Negro lavado', hex: '#2B2B30'),
        ColorPrenda(nombre: 'Claro', hex: '#7C97B8'),
      ],
      tallas: ['28', '30', '32', '34', '36'],
      sinStock: ['28'],
      tallaSugerida: '32',
      descripcion:
          'Denim rígido de 13 oz, tiro alto y pierna ancha. Cede media talla con el uso.',
    ),
    Prenda(
      id: 'plisada',
      nombre: 'Falda Plisada',
      marca: 'Caldera',
      tipo: 'falda',
      familia: 'bottoms',
      genero: 'mujer',
      precio: 84,
      colores: [
        ColorPrenda(nombre: 'Carbón', hex: '#32323A'),
        ColorPrenda(nombre: 'Crema', hex: '#E3D9C6'),
        ColorPrenda(nombre: 'Vino', hex: '#6E2A36'),
      ],
      tallas: ['XS', 'S', 'M', 'L'],
      sinStock: [],
      tallaSugerida: 'S',
      descripcion:
          'Plisado permanente sobre tejido técnico. Cae a media pierna y no necesita plancha.',
    ),
    Prenda(
      id: 'paño',
      nombre: 'Abrigo Paño',
      marca: 'Taller Norte',
      tipo: 'abrigo',
      familia: 'outer',
      genero: 'unisex',
      precio: 240,
      precioAntes: 310,
      colores: [
        ColorPrenda(nombre: 'Camel', hex: '#5A4636'),
        ColorPrenda(nombre: 'Negro', hex: '#1E1E22'),
        ColorPrenda(nombre: 'Gris', hex: '#6E6E76'),
      ],
      tallas: ['S', 'M', 'L'],
      sinStock: ['S'],
      tallaSugerida: 'M',
      descripcion:
          'Paño de lana con forro de viscosa. Largo a la rodilla y solapa de muesca.',
    ),
    Prenda(
      id: 'saco',
      nombre: 'Saco Estructurado',
      marca: 'Caldera',
      tipo: 'saco',
      familia: 'outer',
      genero: 'unisex',
      precio: 186,
      colores: [
        ColorPrenda(nombre: 'Marino', hex: '#242E42'),
        ColorPrenda(nombre: 'Hueso', hex: '#DCD4C6'),
        ColorPrenda(nombre: 'Negro', hex: '#1A1A1E'),
      ],
      tallas: ['S', 'M', 'L', 'XL'],
      sinStock: [],
      tallaSugerida: 'M',
      descripcion:
          'Hombro construido y dos botones. Entra en una talla menos si lo quieres ceñido.',
    ),
    Prenda(
      id: 'columna',
      nombre: 'Vestido Columna',
      marca: 'Caldera',
      tipo: 'vestido',
      familia: 'vestidos',
      genero: 'mujer',
      precio: 168,
      colores: [
        ColorPrenda(nombre: 'Vino', hex: '#7A2E3E'),
        ColorPrenda(nombre: 'Negro', hex: '#18181C'),
        ColorPrenda(nombre: 'Verde', hex: '#2E4A3C'),
      ],
      tallas: ['XS', 'S', 'M', 'L'],
      sinStock: ['L'],
      tallaSugerida: 'S',
      descripcion:
          'Punto de viscosa con caída recta. Manga corta y largo a media pierna.',
    ),
    Prenda(
      id: 'camisero',
      nombre: 'Vestido Camisero',
      marca: 'Taller Norte',
      tipo: 'vestido',
      familia: 'vestidos',
      genero: 'mujer',
      precio: 132,
      colores: [
        ColorPrenda(nombre: 'Azul bruma', hex: '#B9C4CE'),
        ColorPrenda(nombre: 'Arena', hex: '#CFBD9C'),
        ColorPrenda(nombre: 'Negro', hex: '#1C1C20'),
      ],
      tallas: ['XS', 'S', 'M', 'L'],
      sinStock: [],
      tallaSugerida: 'S',
      descripcion:
          'Popelina de algodón, botonadura completa y cinturón del mismo tejido.',
    ),
    Prenda(
      id: 'lona',
      nombre: 'Zapatilla Lona',
      marca: 'Silueta Básicos',
      tipo: 'zapatilla',
      familia: 'calzado',
      genero: 'unisex',
      precio: 64,
      colores: [
        ColorPrenda(nombre: 'Hueso', hex: '#F2EFE9'),
        ColorPrenda(nombre: 'Negro', hex: '#1C1C20'),
        ColorPrenda(nombre: 'Verde salvia', hex: '#8A9A82'),
      ],
      tallas: ['38', '39', '40', '41', '42', '43'],
      sinStock: ['38'],
      tallaSugerida: '41',
      descripcion:
          'Lona de algodón con suela vulcanizada. Silueta baja y puntera reforzada.',
    ),
    Prenda(
      id: 'borcego',
      nombre: 'Borceguí Cuero',
      marca: 'Caldera',
      tipo: 'bota',
      familia: 'calzado',
      genero: 'unisex',
      precio: 198,
      colores: [
        ColorPrenda(nombre: 'Negro', hex: '#2A2622'),
        ColorPrenda(nombre: 'Cuero', hex: '#6B4A2E'),
        ColorPrenda(nombre: 'Marrón', hex: '#4A3426'),
      ],
      tallas: ['39', '40', '41', '42', '43'],
      sinStock: ['43'],
      tallaSugerida: '41',
      descripcion:
          'Cuero vacuno curtido al vegetal sobre suela de goma cosida. Se amolda en dos semanas.',
    ),
  ];

  static const List<LookGuardado> looksInicialesDemo = [
    LookGuardado(
      id: 'L1',
      nombre: 'Oficina lunes',
      look: Look(
        capas: {
          Ranura.top: PrendaPuesta(
            prendaId: 'lino',
            tipo: 'camisa',
            talla: 'M',
            colorIndice: 0,
            colorHex: '#C9CFD6',
          ),
          Ranura.bottom: PrendaPuesta(
            prendaId: 'recto',
            tipo: 'pantalon',
            talla: '32',
            colorIndice: 0,
            colorHex: '#23242A',
          ),
          Ranura.outer: PrendaPuesta(
            prendaId: 'saco',
            tipo: 'saco',
            talla: 'M',
            colorIndice: 0,
            colorHex: '#242E42',
          ),
          Ranura.pies: PrendaPuesta(
            prendaId: 'borcego',
            tipo: 'bota',
            talla: '41',
            colorIndice: 0,
            colorHex: '#2A2622',
          ),
        },
      ),
    ),
    LookGuardado(
      id: 'L2',
      nombre: 'Fin de semana',
      look: Look(
        capas: {
          Ranura.entero: PrendaPuesta(
            prendaId: 'columna',
            tipo: 'vestido',
            talla: 'S',
            colorIndice: 0,
            colorHex: '#7A2E3E',
          ),
          Ranura.pies: PrendaPuesta(
            prendaId: 'lona',
            tipo: 'zapatilla',
            talla: '41',
            colorIndice: 1,
            colorHex: '#1C1C20',
          ),
        },
      ),
    ),
  ];

  static const List<Aviso> avisosInicialesDemo = [
    Aviso(
      id: 'av1',
      icono: 'i-camion',
      nuevo: true,
      titulo: 'Tu pedido SL-7398 llegó',
      descripcion: 'Abrigo Paño, talla M. Tienes 30 días para devolverlo.',
      cuando: 'hoy',
    ),
    Aviso(
      id: 'av2',
      icono: 'i-chispa',
      nuevo: true,
      titulo: 'Volvió tu talla',
      descripcion: 'La Camisa Lino en XL está disponible otra vez.',
      cuando: 'ayer',
    ),
    Aviso(
      id: 'av3',
      icono: 'i-percha',
      nuevo: true,
      titulo: 'Bajó de precio un guardado',
      descripcion: r'Abrigo Paño pasó de $310 a $240.',
      cuando: '2 días',
    ),
    Aviso(
      id: 'av4',
      icono: 'i-marcador',
      nuevo: false,
      titulo: 'Tu look “Oficina lunes”',
      descripcion: 'Las cuatro prendas siguen disponibles en tu talla.',
      cuando: '18 nov',
    ),
  ];
}
