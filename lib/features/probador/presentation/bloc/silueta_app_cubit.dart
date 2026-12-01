import 'dart:io';
import 'dart:typed_data';

import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:silueta/core/database/silueta_store.dart';
import 'package:silueta/core/privacy/privacidad_guard.dart';
import 'package:silueta/core/usecase/usecase.dart';
import 'package:silueta/features/autenticacion/domain/entities/usuario.dart';
import 'package:silueta/features/autenticacion/domain/usecases/cerrar_sesion.dart';
import 'package:silueta/features/autenticacion/domain/usecases/crear_cuenta.dart';
import 'package:silueta/features/autenticacion/domain/usecases/iniciar_sesion.dart';
import 'package:silueta/features/bolsa/domain/entities/linea_bolsa.dart';
import 'package:silueta/features/bolsa/domain/entities/pedido.dart';
import 'package:silueta/features/bolsa/domain/usecases/agregar_a_la_bolsa.dart';
import 'package:silueta/features/bolsa/domain/usecases/calcular_totales.dart';
import 'package:silueta/features/bolsa/domain/usecases/cambiar_cantidad.dart';
import 'package:silueta/features/bolsa/domain/usecases/crear_pedido.dart';
import 'package:silueta/features/bolsa/domain/usecases/obtener_pedidos.dart';
import 'package:silueta/features/bolsa/domain/usecases/seguir_pedido.dart';
import 'package:silueta/features/bolsa/domain/usecases/solicitar_devolucion.dart';
import 'package:silueta/features/bolsa/domain/usecases/vaciar_bolsa.dart';
import 'package:silueta/features/catalogo/domain/entities/prenda.dart';
import 'package:silueta/features/catalogo/domain/repositories/catalogo_repository.dart';
import 'package:silueta/features/catalogo/domain/usecases/buscar_prendas.dart';
import 'package:silueta/features/catalogo/domain/usecases/obtener_catalogo.dart';
import 'package:silueta/features/catalogo/domain/usecases/obtener_prenda.dart';
import 'package:silueta/features/catalogo/domain/usecases/sugerir_talla.dart';
import 'package:silueta/features/cuenta/domain/entities/aviso.dart';
import 'package:silueta/features/modelo/domain/entities/modelo.dart';
import 'package:silueta/features/modelo/domain/usecases/actualizar_medidas.dart';
import 'package:silueta/features/modelo/domain/usecases/borrar_modelo.dart';
import 'package:silueta/features/modelo/domain/usecases/crear_modelo_desde_foto.dart';
import 'package:silueta/features/probador/domain/entities/look.dart';
import 'package:silueta/features/probador/domain/entities/ranura.dart';
import 'package:silueta/features/probador/domain/entities/resultado_probado.dart';
import 'package:silueta/features/probador/domain/usecases/borrar_look.dart';
import 'package:silueta/features/probador/domain/usecases/guardar_look.dart';
import 'package:silueta/features/probador/domain/usecases/poner_look.dart';
import 'package:silueta/features/probador/domain/usecases/quitar_prenda.dart';

class SiluetaAppState extends Equatable {
  const SiluetaAppState({
    required this.usuario,
    required this.modelo,
    required this.look,
    required this.catalogo,
    required this.familiaActiva,
    required this.consultaBusqueda,
    required this.favoritosIds,
    required this.looksGuardados,
    required this.bolsa,
    required this.totalesBolsa,
    required this.direccionId,
    required this.envioId,
    required this.metodoPagoId,
    required this.pedidos,
    required this.pedidoActivo,
    required this.avisos,
    this.lookAntesDeProbar,
    this.prendaEnPrueba,
    this.colorEnPruebaIndice = 0,
    this.tallaEnPrueba,
    this.ultimoResultado,
    this.revision = 0,
  });

  final Usuario usuario;
  final Modelo modelo;
  final Look look;
  final List<Prenda> catalogo;
  final String familiaActiva;
  final String consultaBusqueda;
  final List<String> favoritosIds;
  final List<LookGuardado> looksGuardados;
  final List<LineaBolsa> bolsa;
  final TotalesBolsa totalesBolsa;
  final String direccionId;
  final String envioId;
  final String metodoPagoId;
  final List<Pedido> pedidos;
  final Pedido? pedidoActivo;
  final List<Aviso> avisos;
  final Look? lookAntesDeProbar;
  final Prenda? prendaEnPrueba;
  final int colorEnPruebaIndice;
  final String? tallaEnPrueba;
  final ResultadoProbado? ultimoResultado;
  final int revision;

  Prenda? prendaPorId(String id) {
    for (final p in catalogo) {
      if (p.id == id || (id == 'pano' && p.id == 'paño')) return p;
    }
    return null;
  }

  double precioTotalLook(Look l) {
    var suma = 0.0;
    for (final capa in l.capas.values) {
      final p = prendaPorId(capa.prendaId);
      if (p != null) suma += p.precio;
    }
    return suma;
  }

  List<Prenda> get prendasFiltradasTienda {
    if (familiaActiva == 'todo' || familiaActiva.isEmpty) return catalogo;
    return catalogo.where((p) => p.familia == familiaActiva).toList();
  }

  List<Prenda> get resultadosBusqueda {
    final q = consultaBusqueda.trim().toLowerCase();
    if (q.isEmpty) return const [];
    return catalogo.where((p) {
      final texto = '${p.nombre} ${p.marca} ${p.descripcion}'.toLowerCase();
      return texto.contains(q);
    }).toList();
  }

  List<Prenda> get sugerenciasProbador {
    final idsPuestos = look.capas.values.map((e) => e.prendaId).toSet();
    return catalogo.where((p) => !idsPuestos.contains(p.id)).take(6).toList();
  }

  List<Prenda> get prendasFavoritas =>
      catalogo.where((p) => favoritosIds.contains(p.id)).toList();

  SiluetaAppState copyWith({
    Usuario? usuario,
    Modelo? modelo,
    Look? look,
    List<Prenda>? catalogo,
    String? familiaActiva,
    String? consultaBusqueda,
    List<String>? favoritosIds,
    List<LookGuardado>? looksGuardados,
    List<LineaBolsa>? bolsa,
    TotalesBolsa? totalesBolsa,
    String? direccionId,
    String? envioId,
    String? metodoPagoId,
    List<Pedido>? pedidos,
    Pedido? pedidoActivo,
    List<Aviso>? avisos,
    Look? lookAntesDeProbar,
    Prenda? prendaEnPrueba,
    int? colorEnPruebaIndice,
    String? tallaEnPrueba,
    ResultadoProbado? ultimoResultado,
    int? revision,
  }) {
    return SiluetaAppState(
      usuario: usuario ?? this.usuario,
      modelo: modelo ?? this.modelo,
      look: look ?? this.look,
      catalogo: catalogo ?? this.catalogo,
      familiaActiva: familiaActiva ?? this.familiaActiva,
      consultaBusqueda: consultaBusqueda ?? this.consultaBusqueda,
      favoritosIds: favoritosIds ?? this.favoritosIds,
      looksGuardados: looksGuardados ?? this.looksGuardados,
      bolsa: bolsa ?? this.bolsa,
      totalesBolsa: totalesBolsa ?? this.totalesBolsa,
      direccionId: direccionId ?? this.direccionId,
      envioId: envioId ?? this.envioId,
      metodoPagoId: metodoPagoId ?? this.metodoPagoId,
      pedidos: pedidos ?? this.pedidos,
      pedidoActivo: pedidoActivo ?? this.pedidoActivo,
      avisos: avisos ?? this.avisos,
      lookAntesDeProbar: lookAntesDeProbar ?? this.lookAntesDeProbar,
      prendaEnPrueba: prendaEnPrueba ?? this.prendaEnPrueba,
      colorEnPruebaIndice: colorEnPruebaIndice ?? this.colorEnPruebaIndice,
      tallaEnPrueba: tallaEnPrueba ?? this.tallaEnPrueba,
      ultimoResultado: ultimoResultado ?? this.ultimoResultado,
      revision: revision ?? (this.revision + 1),
    );
  }

  @override
  List<Object?> get props => [
        usuario,
        modelo,
        look,
        catalogo,
        familiaActiva,
        consultaBusqueda,
        favoritosIds,
        looksGuardados,
        bolsa,
        totalesBolsa,
        direccionId,
        envioId,
        metodoPagoId,
        pedidos,
        pedidoActivo,
        avisos,
        lookAntesDeProbar,
        prendaEnPrueba,
        colorEnPruebaIndice,
        tallaEnPrueba,
        ultimoResultado,
        revision,
      ];
}

/// Cubit coordinador del estado reactivo de las 23 pantallas que invoca los 23 casos de uso.
class SiluetaAppCubit extends Cubit<SiluetaAppState> {
  SiluetaAppCubit({
    required this.store,
    required this.privacidadGuard,
    required this.catalogoRepository,
    required this.obtenerCatalogo,
    required this.buscarPrendas,
    required this.obtenerPrenda,
    required this.sugerirTalla,
    required this.crearModeloDesdeFoto,
    required this.actualizarMedidas,
    required this.borrarModelo,
    required this.ponerLook,
    required this.quitarPrenda,
    required this.guardarLook,
    required this.borrarLook,
    required this.agregarALaBolsa,
    required this.cambiarCantidad,
    required this.vaciarBolsa,
    required this.calcularTotales,
    required this.crearPedido,
    required this.obtenerPedidos,
    required this.seguirPedido,
    required this.solicitarDevolucion,
    required this.iniciarSesion,
    required this.crearCuenta,
    required this.cerrarSesion,
  }) : super(
          SiluetaAppState(
            usuario: store.usuarioActual ?? Usuario.demoMichaelDev,
            modelo: store.modeloActual,
            look: store.lookActual,
            catalogo: List<Prenda>.unmodifiable(store.catalogoCache),
            familiaActiva: 'todo',
            consultaBusqueda: '',
            favoritosIds: List<String>.unmodifiable(store.favoritosIds),
            looksGuardados: List<LookGuardado>.unmodifiable(store.looksGuardados),
            bolsa: List<LineaBolsa>.unmodifiable(store.bolsa),
            totalesBolsa: const TotalesBolsa(
              cantidadItems: 0,
              subtotal: 0,
              costoEnvio: 0,
              total: 0,
              envioGratis: false,
            ),
            direccionId: 'casa',
            envioId: 'std',
            metodoPagoId: 'visa',
            pedidos: List<Pedido>.unmodifiable(store.pedidos),
            pedidoActivo: store.pedidos.first,
            avisos: List<Aviso>.unmodifiable(store.avisos),
            prendaEnPrueba: store.catalogoCache.firstWhere((p) => p.id == 'paño'),
            lookAntesDeProbar: store.lookActual,
          ),
        );

  final SiluetaStore store;
  final PrivacidadGuard privacidadGuard;
  final CatalogoRepository catalogoRepository;

  final ObtenerCatalogo obtenerCatalogo;
  final BuscarPrendas buscarPrendas;
  final ObtenerPrenda obtenerPrenda;
  final SugerirTalla sugerirTalla;
  final CrearModeloDesdeFoto crearModeloDesdeFoto;
  final ActualizarMedidas actualizarMedidas;
  final BorrarModelo borrarModelo;
  final PonerLook ponerLook;
  final QuitarPrenda quitarPrenda;
  final GuardarLook guardarLook;
  final BorrarLook borrarLook;
  final AgregarALaBolsa agregarALaBolsa;
  final CambiarCantidad cambiarCantidad;
  final VaciarBolsa vaciarBolsa;
  final CalcularTotales calcularTotales;
  final CrearPedido crearPedido;
  final ObtenerPedidos obtenerPedidos;
  final SeguirPedido seguirPedido;
  final SolicitarDevolucion solicitarDevolucion;
  final IniciarSesion iniciarSesion;
  final CrearCuenta crearCuenta;
  final CerrarSesion cerrarSesion;

  // --- Autenticación ---
  Future<bool> login({
    required String correo,
    required String contrasena,
  }) async {
    final res = await iniciarSesion(
      IniciarSesionParams(correo: correo, contrasena: contrasena),
    );
    return res.fold(
      (_) => false,
      (u) {
        emit(state.copyWith(usuario: u));
        return true;
      },
    );
  }

  Future<bool> registrar({
    required String nombre,
    required String correo,
    required String contrasena,
  }) async {
    final res = await crearCuenta(
      CrearCuentaParams(
        nombre: nombre,
        correo: correo,
        contrasena: contrasena,
      ),
    );
    return res.fold(
      (_) => false,
      (u) {
        emit(state.copyWith(usuario: u));
        return true;
      },
    );
  }

  Future<void> salir() async {
    await cerrarSesion(const NoParams());
    emit(state.copyWith(usuario: Usuario.demoMichaelDev));
  }

  // --- Modelo y Privacidad ---
  Future<void> cambiarTonoPiel(TonoPiel nuevoTono) async {
    final res = await actualizarMedidas(
      ActualizarMedidasParams(tono: nuevoTono),
    );
    res.fold((_) {}, (m) => emit(state.copyWith(modelo: m)));
  }

  Future<void> cambiarAltura(int alturaCm) async {
    final res = await actualizarMedidas(
      ActualizarMedidasParams(alturaCm: alturaCm),
    );
    res.fold((_) {}, (m) => emit(state.copyWith(modelo: m)));
  }

  Future<void> cambiarPeso(int pesoKg) async {
    final res = await actualizarMedidas(
      ActualizarMedidasParams(pesoKg: pesoKg),
    );
    res.fold((_) {}, (m) => emit(state.copyWith(modelo: m)));
  }

  Future<bool> capturarNuevoModelo({
    required bool consentimientoExplicito,
    required bool mayorDe18,
    Uint8List? bytesTemporal,
    File? archivoTemporal,
  }) async {
    final res = await crearModeloDesdeFoto(
      CrearModeloDesdeFotoParams(
        consentimientoExplicito: consentimientoExplicito,
        mayorDe18: mayorDe18,
        fotoBytesTemporal: bytesTemporal,
        archivoTemporal: archivoTemporal,
      ),
    );
    return res.fold(
      (_) => false,
      (m) {
        emit(state.copyWith(modelo: m));
        return true;
      },
    );
  }

  Future<void> ejecutarBorradoTotalModelo() async {
    await borrarModelo(const NoParams());
    emit(
      state.copyWith(
        modelo: store.modeloActual,
        look: store.lookActual,
        looksGuardados: List<LookGuardado>.unmodifiable(store.looksGuardados),
      ),
    );
  }

  // --- Probador y Looks ---
  Future<Prenda?> quitarDeRanura(Ranura ranura) async {
    final puesta = state.look.capas[ranura];
    final prendaQuitada =
        puesta != null ? state.prendaPorId(puesta.prendaId) : null;
    final res = await quitarPrenda(ranura);
    res.fold((_) {}, (nuevoLook) => emit(state.copyWith(look: nuevoLook)));
    return prendaQuitada;
  }

  void prepararPrueba({
    required Prenda prenda,
    required int colorIndice,
    required String talla,
  }) {
    store.lookAntesDeProbar = state.look;
    store.prendaProbando = prenda;
    store.colorProbandoIndice = colorIndice;
    store.tallaProbando = talla;
    emit(
      state.copyWith(
        lookAntesDeProbar: state.look,
        prendaEnPrueba: prenda,
        colorEnPruebaIndice: colorIndice,
        tallaEnPrueba: talla,
      ),
    );
  }

  Future<void> aplicarResultadoProbado(ResultadoProbado resultado) async {
    await ponerLook(resultado.look);
    emit(
      state.copyWith(
        look: resultado.look,
        ultimoResultado: resultado,
      ),
    );
  }

  Future<void> deshacerPruebaComparar() async {
    final anterior = state.lookAntesDeProbar ?? Look.inicialDemo;
    await ponerLook(anterior);
    emit(state.copyWith(look: anterior));
  }

  Future<void> aplicarLookGuardado(LookGuardado guardado) async {
    final res = await ponerLook(guardado.look);
    res.fold((_) {}, (l) => emit(state.copyWith(look: l)));
  }

  Future<LookGuardado?> guardarLookActual(String nombre) async {
    final res = await guardarLook(
      GuardarLookParams(nombre: nombre, look: state.look),
    );
    return res.fold(
      (_) => null,
      (nuevo) {
        emit(
          state.copyWith(
            looksGuardados: List<LookGuardado>.unmodifiable(store.looksGuardados),
          ),
        );
        return nuevo;
      },
    );
  }

  Future<void> eliminarLookGuardado(String lookId) async {
    final res = await borrarLook(lookId);
    res.fold(
      (_) {},
      (lista) => emit(state.copyWith(looksGuardados: lista)),
    );
  }

  // --- Catálogo y Búsqueda ---
  void seleccionarFamilia(String familia) {
    emit(state.copyWith(familiaActiva: familia));
  }

  void seleccionarFamiliaDesdeRanura(Ranura ranura) {
    final fam = switch (ranura) {
      Ranura.top => 'tops',
      Ranura.bottom => 'bottoms',
      Ranura.outer => 'outer',
      Ranura.pies => 'calzado',
      Ranura.entero => 'vestidos',
    };
    emit(state.copyWith(familiaActiva: fam));
  }

  void actualizarBusqueda(String q) {
    emit(state.copyWith(consultaBusqueda: q));
  }

  bool alternarFavorito(String prendaId) {
    final ahoraEsFav = catalogoRepository.alternarFavorito(prendaId);
    emit(
      state.copyWith(
        favoritosIds: catalogoRepository.obtenerFavoritos(),
      ),
    );
    return ahoraEsFav;
  }

  // --- Bolsa, Pago y Pedidos ---
  Future<void> _refrescarBolsaYTotales() async {
    final totalesEither = await calcularTotales(state.envioId);
    totalesEither.fold(
      (_) {},
      (totales) {
        emit(
          state.copyWith(
            bolsa: List<LineaBolsa>.unmodifiable(store.bolsa),
            totalesBolsa: totales,
          ),
        );
      },
    );
  }

  Future<void> agregarPrendaABolsa({
    required Prenda prenda,
    int colorIndice = 0,
    String? talla,
  }) async {
    await agregarALaBolsa(
      AgregarALaBolsaParams(
        prendaId: prenda.id,
        talla: talla ?? prenda.tallaSugerida,
        colorIndice: colorIndice,
      ),
    );
    await _refrescarBolsaYTotales();
  }

  Future<void> pedirLookCompleto() async {
    for (final capa in state.look.capas.values) {
      final p = state.prendaPorId(capa.prendaId);
      if (p != null) {
        await agregarALaBolsa(
          AgregarALaBolsaParams(
            prendaId: p.id,
            talla: capa.talla,
            colorIndice: capa.colorIndice,
          ),
        );
      }
    }
    await _refrescarBolsaYTotales();
  }

  Future<void> modificarCantidadBolsa(int indice, int delta) async {
    await cambiarCantidad(
      CambiarCantidadParams(indiceLinea: indice, delta: delta),
    );
    await _refrescarBolsaYTotales();
  }

  Future<void> vaciarTodaLaBolsa() async {
    await vaciarBolsa(const NoParams());
    await _refrescarBolsaYTotales();
  }

  Future<void> seleccionarDireccionPago(String dirId) async {
    emit(state.copyWith(direccionId: dirId));
  }

  Future<void> seleccionarEnvioPago(String envioId) async {
    emit(state.copyWith(envioId: envioId));
    await _refrescarBolsaYTotales();
  }

  Future<void> seleccionarMetodoPago(String metodoId) async {
    emit(state.copyWith(metodoPagoId: metodoId));
  }

  Future<Pedido?> confirmarPago({
    required String direccionTexto,
    required String envioNombre,
  }) async {
    if (state.bolsa.isEmpty) {
      // Si se entra por atajo directo sin bolsa previa, precarga Abrigo Paño como el prototipo
      final pano = state.prendaPorId('paño');
      if (pano != null) {
        await agregarPrendaABolsa(prenda: pano, colorIndice: 0, talla: 'M');
      }
    }
    final res = await crearPedido(
      CrearPedidoParams(
        direccion: direccionTexto,
        envioNombre: envioNombre,
        tipoEnvioId: state.envioId,
      ),
    );
    return await res.fold(
      (_) async => null,
      (pedido) async {
        await _refrescarBolsaYTotales();
        emit(
          state.copyWith(
            pedidoActivo: pedido,
            pedidos: List<Pedido>.unmodifiable(store.pedidos),
          ),
        );
        return pedido;
      },
    );
  }

  Future<void> seleccionarPedidoParaSeguimiento(String pedidoId) async {
    final res = await seguirPedido(pedidoId);
    res.fold((_) {}, (p) => emit(state.copyWith(pedidoActivo: p)));
  }

  // --- Avisos ---
  void marcarAvisosLeidos() {
    for (var i = 0; i < store.avisos.length; i++) {
      store.avisos[i] = store.avisos[i].copyWith(nuevo: false);
    }
    emit(
      state.copyWith(
        avisos: List<Aviso>.unmodifiable(store.avisos),
      ),
    );
  }
}
