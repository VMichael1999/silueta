import 'package:get_it/get_it.dart';
import 'package:silueta/core/database/silueta_store.dart';
import 'package:silueta/core/network/dio_cliente.dart';
import 'package:silueta/core/privacy/privacidad_guard.dart';
import 'package:silueta/features/autenticacion/data/repositories/autenticacion_repository_impl.dart';
import 'package:silueta/features/autenticacion/domain/repositories/autenticacion_repository.dart';
import 'package:silueta/features/autenticacion/domain/usecases/cerrar_sesion.dart';
import 'package:silueta/features/autenticacion/domain/usecases/crear_cuenta.dart';
import 'package:silueta/features/autenticacion/domain/usecases/iniciar_sesion.dart';
import 'package:silueta/features/bolsa/data/repositories/bolsa_repository_impl.dart';
import 'package:silueta/features/bolsa/domain/repositories/bolsa_repository.dart';
import 'package:silueta/features/bolsa/domain/usecases/agregar_a_la_bolsa.dart';
import 'package:silueta/features/bolsa/domain/usecases/calcular_totales.dart';
import 'package:silueta/features/bolsa/domain/usecases/cambiar_cantidad.dart';
import 'package:silueta/features/bolsa/domain/usecases/crear_pedido.dart';
import 'package:silueta/features/bolsa/domain/usecases/obtener_pedidos.dart';
import 'package:silueta/features/bolsa/domain/usecases/seguir_pedido.dart';
import 'package:silueta/features/bolsa/domain/usecases/solicitar_devolucion.dart';
import 'package:silueta/features/bolsa/domain/usecases/vaciar_bolsa.dart';
import 'package:silueta/features/catalogo/data/repositories/catalogo_repository_impl.dart';
import 'package:silueta/features/catalogo/domain/repositories/catalogo_repository.dart';
import 'package:silueta/features/catalogo/domain/usecases/buscar_prendas.dart';
import 'package:silueta/features/catalogo/domain/usecases/obtener_catalogo.dart';
import 'package:silueta/features/catalogo/domain/usecases/obtener_prenda.dart';
import 'package:silueta/features/catalogo/domain/usecases/sugerir_talla.dart';
import 'package:silueta/features/modelo/data/repositories/modelo_repository_impl.dart';
import 'package:silueta/features/modelo/domain/repositories/modelo_repository.dart';
import 'package:silueta/features/modelo/domain/usecases/actualizar_medidas.dart';
import 'package:silueta/features/modelo/domain/usecases/borrar_modelo.dart';
import 'package:silueta/features/modelo/domain/usecases/crear_modelo_desde_foto.dart';
import 'package:silueta/features/probador/data/datasources/probador_remote_datasource.dart';
import 'package:silueta/features/probador/data/repositories/probador_repository_impl.dart';
import 'package:silueta/features/probador/domain/repositories/probador_repository.dart';
import 'package:silueta/features/probador/domain/usecases/borrar_look.dart';
import 'package:silueta/features/probador/domain/usecases/guardar_look.dart';
import 'package:silueta/features/probador/domain/usecases/poner_look.dart';
import 'package:silueta/features/probador/domain/usecases/probar_prenda.dart';
import 'package:silueta/features/probador/domain/usecases/quitar_prenda.dart';
import 'package:silueta/features/probador/presentation/bloc/probar_prenda_bloc.dart';
import 'package:silueta/features/probador/presentation/bloc/silueta_app_cubit.dart';
import 'package:tryon_providers/tryon_providers.dart';

final GetIt getIt = GetIt.instance;

/// Configura el contenedor de inyección de dependencias (`get_it`) con `TryOnRegistry`,
/// `FakeTryOnProvider` registrado con `registry.register(...)`, `ProbadorRemoteDataSource`,
/// los repositorios, los 23 casos de uso y los BLoCs.
Future<void> configurarInyeccion({
  Duration duracionPasoSimulado = const Duration(milliseconds: 520),
}) async {
  await getIt.reset();

  // Infraestructura y seguridad
  getIt.registerLazySingleton<DioCliente>(DioCliente.new);
  getIt.registerLazySingleton<SiluetaStore>(SiluetaStore.new);
  getIt.registerLazySingleton<PrivacidadGuard>(PrivacidadGuard.new);

  // Registro oficial de proveedores de Try-On (`TryOnRegistry`) + `FakeTryOnProvider`
  getIt.registerLazySingleton<TryOnRegistry>(() {
    final dio = getIt<DioCliente>().dio;
    final registry = TryOnRegistry(dio: dio);
    registry.register(
      FakeTryOnProvider(
        dio: dio,
        latenciaSimulada: duracionPasoSimulado * 4,
      ),
    );
    return registry;
  });

  // Resuelve el proveedor activo por `providerId` desde variables de entorno / backend
  getIt.registerFactory<TryOnProvider>(() {
    const providerId = String.fromEnvironment(
      'SILUETA_TRYON_PROVIDER',
      defaultValue: 'fake',
    );
    const relayUrl = String.fromEnvironment(
      'SILUETA_TRYON_RELAY_URL',
      defaultValue: '',
    );
    final registry = getIt<TryOnRegistry>();
    final idEfectivo =
        (relayUrl.isNotEmpty && providerId == 'fake') ? 'custom' : providerId;
    try {
      return registry.byId(idEfectivo);
    } catch (_) {
      return registry.byId('fake');
    }
  });

  getIt.registerLazySingleton<ProbadorRemoteDataSource>(
    () => ProbadorRemoteDataSourceImpl(
      provider: getIt<TryOnProvider>(),
    ),
  );

  // Repositorios
  getIt.registerLazySingleton<AutenticacionRepository>(
    () => AutenticacionRepositoryImpl(getIt<SiluetaStore>()),
  );
  getIt.registerLazySingleton<ModeloRepository>(
    () => ModeloRepositoryImpl(
      getIt<SiluetaStore>(),
      getIt<PrivacidadGuard>(),
    ),
  );
  getIt.registerLazySingleton<CatalogoRepository>(
    () => CatalogoRepositoryImpl(getIt<SiluetaStore>()),
  );
  getIt.registerLazySingleton<ProbadorRepository>(
    () => ProbadorRepositoryImpl(
      store: getIt<SiluetaStore>(),
      remoteDataSource: getIt<ProbadorRemoteDataSource>(),
    ),
  );
  getIt.registerLazySingleton<BolsaRepository>(
    () => BolsaRepositoryImpl(getIt<SiluetaStore>()),
  );

  // Los 23 casos de uso
  getIt.registerLazySingleton(() => ObtenerCatalogo(getIt<CatalogoRepository>()));
  getIt.registerLazySingleton(() => BuscarPrendas(getIt<CatalogoRepository>()));
  getIt.registerLazySingleton(() => ObtenerPrenda(getIt<CatalogoRepository>()));
  getIt.registerLazySingleton(() => SugerirTalla(getIt<CatalogoRepository>()));

  getIt.registerLazySingleton(
    () => CrearModeloDesdeFoto(getIt<ModeloRepository>()),
  );
  getIt.registerLazySingleton(
    () => ActualizarMedidas(getIt<ModeloRepository>()),
  );
  getIt.registerLazySingleton(() => BorrarModelo(getIt<ModeloRepository>()));

  getIt.registerLazySingleton(() => ProbarPrenda(getIt<ProbadorRepository>()));
  getIt.registerLazySingleton(() => PonerLook(getIt<ProbadorRepository>()));
  getIt.registerLazySingleton(() => QuitarPrenda(getIt<ProbadorRepository>()));
  getIt.registerLazySingleton(() => GuardarLook(getIt<ProbadorRepository>()));
  getIt.registerLazySingleton(() => BorrarLook(getIt<ProbadorRepository>()));

  getIt.registerLazySingleton(() => AgregarALaBolsa(getIt<BolsaRepository>()));
  getIt.registerLazySingleton(() => CambiarCantidad(getIt<BolsaRepository>()));
  getIt.registerLazySingleton(() => VaciarBolsa(getIt<BolsaRepository>()));
  getIt.registerLazySingleton(() => CalcularTotales(getIt<BolsaRepository>()));
  getIt.registerLazySingleton(() => CrearPedido(getIt<BolsaRepository>()));
  getIt.registerLazySingleton(() => ObtenerPedidos(getIt<BolsaRepository>()));
  getIt.registerLazySingleton(() => SeguirPedido(getIt<BolsaRepository>()));
  getIt.registerLazySingleton(
    () => SolicitarDevolucion(getIt<BolsaRepository>()),
  );

  getIt.registerLazySingleton(
    () => IniciarSesion(getIt<AutenticacionRepository>()),
  );
  getIt.registerLazySingleton(
    () => CrearCuenta(getIt<AutenticacionRepository>()),
  );
  getIt.registerLazySingleton(
    () => CerrarSesion(getIt<AutenticacionRepository>()),
  );

  // BLoCs / Cubits
  getIt.registerLazySingleton<SiluetaAppCubit>(
    () => SiluetaAppCubit(
      store: getIt<SiluetaStore>(),
      privacidadGuard: getIt<PrivacidadGuard>(),
      catalogoRepository: getIt<CatalogoRepository>(),
      obtenerCatalogo: getIt<ObtenerCatalogo>(),
      buscarPrendas: getIt<BuscarPrendas>(),
      obtenerPrenda: getIt<ObtenerPrenda>(),
      sugerirTalla: getIt<SugerirTalla>(),
      crearModeloDesdeFoto: getIt<CrearModeloDesdeFoto>(),
      actualizarMedidas: getIt<ActualizarMedidas>(),
      borrarModelo: getIt<BorrarModelo>(),
      ponerLook: getIt<PonerLook>(),
      quitarPrenda: getIt<QuitarPrenda>(),
      guardarLook: getIt<GuardarLook>(),
      borrarLook: getIt<BorrarLook>(),
      agregarALaBolsa: getIt<AgregarALaBolsa>(),
      cambiarCantidad: getIt<CambiarCantidad>(),
      vaciarBolsa: getIt<VaciarBolsa>(),
      calcularTotales: getIt<CalcularTotales>(),
      crearPedido: getIt<CrearPedido>(),
      obtenerPedidos: getIt<ObtenerPedidos>(),
      seguirPedido: getIt<SeguirPedido>(),
      solicitarDevolucion: getIt<SolicitarDevolucion>(),
      iniciarSesion: getIt<IniciarSesion>(),
      crearCuenta: getIt<CrearCuenta>(),
      cerrarSesion: getIt<CerrarSesion>(),
    ),
  );

  getIt.registerFactory<ProbarPrendaBloc>(
    () => ProbarPrendaBloc(
      probarPrenda: getIt<ProbarPrenda>(),
      duracionPaso: duracionPasoSimulado,
    ),
  );
}
