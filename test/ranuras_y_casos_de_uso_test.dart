import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:silueta/core/database/silueta_store.dart';
import 'package:silueta/core/privacy/privacidad_guard.dart';
import 'package:silueta/core/usecase/usecase.dart';
import 'package:silueta/features/autenticacion/data/repositories/autenticacion_repository_impl.dart';
import 'package:silueta/features/autenticacion/domain/usecases/cerrar_sesion.dart';
import 'package:silueta/features/autenticacion/domain/usecases/crear_cuenta.dart';
import 'package:silueta/features/autenticacion/domain/usecases/iniciar_sesion.dart';
import 'package:silueta/features/bolsa/data/repositories/bolsa_repository_impl.dart';
import 'package:silueta/features/bolsa/domain/usecases/agregar_a_la_bolsa.dart';
import 'package:silueta/features/bolsa/domain/usecases/calcular_totales.dart';
import 'package:silueta/features/bolsa/domain/usecases/cambiar_cantidad.dart';
import 'package:silueta/features/bolsa/domain/usecases/crear_pedido.dart';
import 'package:silueta/features/bolsa/domain/usecases/obtener_pedidos.dart';
import 'package:silueta/features/bolsa/domain/usecases/seguir_pedido.dart';
import 'package:silueta/features/bolsa/domain/usecases/solicitar_devolucion.dart';
import 'package:silueta/features/bolsa/domain/usecases/vaciar_bolsa.dart';
import 'package:silueta/features/catalogo/data/repositories/catalogo_repository_impl.dart';
import 'package:silueta/features/catalogo/domain/usecases/buscar_prendas.dart';
import 'package:silueta/features/catalogo/domain/usecases/obtener_catalogo.dart';
import 'package:silueta/features/catalogo/domain/usecases/obtener_prenda.dart';
import 'package:silueta/features/catalogo/domain/usecases/sugerir_talla.dart';
import 'package:silueta/features/modelo/data/repositories/modelo_repository_impl.dart';
import 'package:silueta/features/modelo/domain/entities/modelo.dart';
import 'package:silueta/features/modelo/domain/usecases/actualizar_medidas.dart';
import 'package:silueta/features/modelo/domain/usecases/borrar_modelo.dart';
import 'package:silueta/features/modelo/domain/usecases/crear_modelo_desde_foto.dart';
import 'package:silueta/features/probador/data/datasources/probador_remote_datasource.dart';
import 'package:silueta/features/probador/data/repositories/probador_repository_impl.dart';
import 'package:silueta/features/probador/domain/entities/look.dart';
import 'package:silueta/features/probador/domain/entities/ranura.dart';
import 'package:silueta/features/probador/domain/usecases/borrar_look.dart';
import 'package:silueta/features/probador/domain/usecases/guardar_look.dart';
import 'package:silueta/features/probador/domain/usecases/poner_look.dart';
import 'package:silueta/features/probador/domain/usecases/probar_prenda.dart';
import 'package:silueta/features/probador/domain/usecases/quitar_prenda.dart';
import 'package:tryon_providers/tryon_providers.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('Regla de desplazamiento de ranuras (Look.conPrenda)', () {
    test('una prenda nueva reemplaza a la que ocupaba su misma ranura', () {
      const lookInicial = Look.inicialDemo;
      expect(lookInicial.capas[Ranura.top]?.prendaId, 'ceniza');

      final actualizado = lookInicial.conPrenda(
        const PrendaPuesta(
          prendaId: 'lino',
          tipo: 'camisa',
          talla: 'M',
          colorIndice: 0,
          colorHex: '#C9CFD6',
        ),
      );

      expect(actualizado.capas[Ranura.top]?.prendaId, 'lino');
      expect(actualizado.capas[Ranura.bottom]?.prendaId, 'denim');
      expect(actualizado.capas[Ranura.pies]?.prendaId, 'lona');
    });

    test('un entero (vestido) quita top y bottom conservando abrigo y calzado', () {
      final lookConAbrigo = Look.inicialDemo.conPrenda(
        const PrendaPuesta(
          prendaId: 'paño',
          tipo: 'abrigo',
          talla: 'M',
          colorIndice: 0,
          colorHex: '#5A4636',
        ),
      );
      expect(lookConAbrigo.capas.containsKey(Ranura.top), isTrue);
      expect(lookConAbrigo.capas.containsKey(Ranura.bottom), isTrue);

      final conVestido = lookConAbrigo.conPrenda(
        const PrendaPuesta(
          prendaId: 'columna',
          tipo: 'vestido',
          talla: 'S',
          colorIndice: 0,
          colorHex: '#7A2E3E',
        ),
      );

      expect(conVestido.capas.containsKey(Ranura.entero), isTrue);
      expect(conVestido.capas.containsKey(Ranura.top), isFalse);
      expect(conVestido.capas.containsKey(Ranura.bottom), isFalse);
      expect(conVestido.capas.containsKey(Ranura.outer), isTrue);
      expect(conVestido.capas.containsKey(Ranura.pies), isTrue);
    });

    test('poner un top o un bottom quita el entero (vestido)', () {
      final conVestido = Look.inicialDemo.conPrenda(
        const PrendaPuesta(
          prendaId: 'columna',
          tipo: 'vestido',
          talla: 'S',
          colorIndice: 0,
          colorHex: '#7A2E3E',
        ),
      );
      expect(conVestido.capas.containsKey(Ranura.entero), isTrue);

      final conCamiseta = conVestido.conPrenda(
        const PrendaPuesta(
          prendaId: 'ceniza',
          tipo: 'camiseta',
          talla: 'M',
          colorIndice: 0,
          colorHex: '#E8E2D8',
        ),
      );
      expect(conCamiseta.capas.containsKey(Ranura.entero), isFalse);
      expect(conCamiseta.capas[Ranura.top]?.prendaId, 'ceniza');

      final conPantalon = conVestido.conPrenda(
        const PrendaPuesta(
          prendaId: 'recto',
          tipo: 'pantalon',
          talla: '32',
          colorIndice: 0,
          colorHex: '#23242A',
        ),
      );
      expect(conPantalon.capas.containsKey(Ranura.entero), isFalse);
      expect(conPantalon.capas[Ranura.bottom]?.prendaId, 'recto');
    });
  });

  group('Pruebas unitarias de los 23 casos de uso, TryOnRegistry y privacidad', () {
    late SiluetaStore store;
    late PrivacidadGuard guard;
    late CatalogoRepositoryImpl catalogoRepo;
    late ModeloRepositoryImpl modeloRepo;
    late ProbadorRepositoryImpl probadorRepo;
    late BolsaRepositoryImpl bolsaRepo;
    late AutenticacionRepositoryImpl authRepo;

    setUp(() {
      store = SiluetaStore();
      guard = PrivacidadGuard();
      catalogoRepo = CatalogoRepositoryImpl(store);
      modeloRepo = ModeloRepositoryImpl(store, guard);

      final registry = TryOnRegistry();
      registry.register(FakeTryOnProvider(latenciaSimulada: Duration.zero));

      probadorRepo = ProbadorRepositoryImpl(
        store: store,
        remoteDataSource: ProbadorRemoteDataSourceImpl(
          provider: registry.byId('fake'),
        ),
      );
      bolsaRepo = BolsaRepositoryImpl(store);
      authRepo = AutenticacionRepositoryImpl(store);
    });

    test('Catálogo: ObtenerCatalogo, BuscarPrendas, ObtenerPrenda, SugerirTalla', () async {
      final obtenerCatalogo = ObtenerCatalogo(catalogoRepo);
      final buscarPrendas = BuscarPrendas(catalogoRepo);
      final obtenerPrenda = ObtenerPrenda(catalogoRepo);
      final sugerirTalla = SugerirTalla(catalogoRepo);

      final todoRes = await obtenerCatalogo(const ObtenerCatalogoParams());
      expect(todoRes.isRight(), isTrue);
      expect(todoRes.getOrElse(() => []).length, 12);

      final busqRes = await buscarPrendas(
        const BuscarPrendasParams(consulta: 'lino'),
      );
      expect(busqRes.getOrElse(() => []).single.id, 'lino');

      final prendaRes = await obtenerPrenda('paño');
      expect(prendaRes.isRight(), isTrue);
      final abrigo = prendaRes.getOrElse(() => throw StateError('No encontrado'));
      expect(abrigo.nombre, 'Abrigo Paño');

      final tallaRes = await sugerirTalla(
        SugerirTallaParams(prenda: abrigo, modelo: store.modeloActual),
      );
      expect(tallaRes.getOrElse(() => ''), 'M');
    });

    test('Modelo y Privacidad: CrearModeloDesdeFoto, ActualizarMedidas, BorrarModelo', () async {
      final crearModelo = CrearModeloDesdeFoto(modeloRepo);
      final actualizarMedidas = ActualizarMedidas(modeloRepo);
      final borrarModelo = BorrarModelo(modeloRepo);

      // Bloquea menores de 18 años (Requisito 5)
      final menorRes = await crearModelo(
        const CrearModeloDesdeFotoParams(
          consentimientoExplicito: true,
          mayorDe18: false,
        ),
      );
      expect(menorRes.isLeft(), isTrue);

      // Bloquea sin consentimiento explícito (Requisito 1)
      final sinConsentRes = await crearModelo(
        const CrearModeloDesdeFotoParams(
          consentimientoExplicito: false,
          mayorDe18: true,
        ),
      );
      expect(sinConsentRes.isLeft(), isTrue);

      // Procesa y descarta foto temporal en el acto (Requisito 2)
      final tempFile = File(
        '${Directory.systemTemp.path}/silueta_test_foto_${DateTime.now().millisecondsSinceEpoch}.tmp',
      );
      await tempFile.writeAsBytes([1, 2, 3, 4]);
      final bytes = Uint8List.fromList([10, 20, 30]);

      final okRes = await crearModelo(
        CrearModeloDesdeFotoParams(
          consentimientoExplicito: true,
          mayorDe18: true,
          tono: TonoPiel.oliva,
          fotoBytesTemporal: bytes,
          archivoTemporal: tempFile,
        ),
      );
      expect(okRes.isRight(), isTrue);
      expect(await tempFile.exists(), isFalse);
      expect(bytes.every((b) => b == 0), isTrue);

      final medidasRes = await actualizarMedidas(
        const ActualizarMedidasParams(alturaCm: 180, pesoKg: 76),
      );
      expect(medidasRes.getOrElse(() => Modelo.inicialDemo).alturaCm, 180);

      // Borrado físico real (Requisito 7)
      await borrarModelo(const NoParams());
      expect(store.modeloActual.listo, isFalse);
      expect(store.looksGuardados, isEmpty);
      expect(store.cantidadResultadosEnCache, 0);
    });

    test('Probador: ProbarPrenda (con prompt oficial y TryOnResult), PonerLook, QuitarPrenda, GuardarLook, BorrarLook', () async {
      final probarPrenda = ProbarPrenda(probadorRepo);
      final ponerLook = PonerLook(probadorRepo);
      final quitarPrenda = QuitarPrenda(probadorRepo);
      final guardarLook = GuardarLook(probadorRepo);
      final borrarLook = BorrarLook(probadorRepo);

      final abrigo = store.catalogoCache.firstWhere((p) => p.id == 'paño');
      final resPrueba = await probarPrenda(
        ProbarPrendaParams(
          modelo: store.modeloActual,
          lookActual: store.lookActual,
          prenda: abrigo,
          colorIndice: 0,
          talla: 'M',
        ),
      );
      expect(resPrueba.isRight(), isTrue);
      final probado = resPrueba.getOrElse(() => throw StateError(''));
      expect(probado.sentPrompt, contains('vistiendo Abrigo Paño en color Camel'));
      expect(probado.sentPrompt, contains('Mantén el resto del atuendo:'));
      expect(store.lookActual.capas.containsKey(Ranura.outer), isTrue);

      final resQuitar = await quitarPrenda(Ranura.outer);
      expect(
        resQuitar.getOrElse(() => const Look.vacio()).capas.containsKey(Ranura.outer),
        isFalse,
      );

      final resGuardar = await guardarLook(
        GuardarLookParams(nombre: 'Look de prueba', look: store.lookActual),
      );
      expect(resGuardar.isRight(), isTrue);
      final nuevoId = resGuardar.getOrElse(() => throw StateError('')).id;

      final resPoner = await ponerLook(Look.inicialDemo);
      expect(resPoner.isRight(), isTrue);

      final resBorrar = await borrarLook(nuevoId);
      expect(
        resBorrar.getOrElse(() => []).any((l) => l.id == nuevoId),
        isFalse,
      );
    });

    test('Bolsa y Pedidos: AgregarALaBolsa, CambiarCantidad, CalcularTotales, CrearPedido, ObtenerPedidos, SeguirPedido, SolicitarDevolucion, VaciarBolsa', () async {
      final agregar = AgregarALaBolsa(bolsaRepo);
      final cambiar = CambiarCantidad(bolsaRepo);
      final totales = CalcularTotales(bolsaRepo);
      final crearPedido = CrearPedido(bolsaRepo);
      final obtenerPedidos = ObtenerPedidos(bolsaRepo);
      final seguirPedido = SeguirPedido(bolsaRepo);
      final devolver = SolicitarDevolucion(bolsaRepo);
      final vaciar = VaciarBolsa(bolsaRepo);

      await agregar(
        const AgregarALaBolsaParams(
          prendaId: 'lino',
          talla: 'M',
          colorIndice: 0,
        ),
      );
      await cambiar(const CambiarCantidadParams(indiceLinea: 0, delta: 1));
      final totRes = await totales('std');
      expect(totRes.getOrElse(() => throw StateError('')).subtotal, 144.0);
      expect(totRes.getOrElse(() => throw StateError('')).costoEnvio, 9.0);

      final pedRes = await crearPedido(
        const CrearPedidoParams(
          direccion: '1420 Rosewood Ave, apto 5B',
          envioNombre: 'Estándar',
        ),
      );
      expect(pedRes.isRight(), isTrue);
      final pedidoCreado = pedRes.getOrElse(() => throw StateError(''));

      final listaRes = await obtenerPedidos(const NoParams());
      expect(listaRes.getOrElse(() => []).length, greaterThanOrEqualTo(2));

      final segRes = await seguirPedido(pedidoCreado.id);
      expect(segRes.getOrElse(() => throw StateError('')).id, pedidoCreado.id);

      final devRes = await devolver(
        SolicitarDevolucionParams(
          pedidoId: pedidoCreado.id,
          motivo: 'Cambiar la talla',
        ),
      );
      expect(devRes.isRight(), isTrue);

      await agregar(
        const AgregarALaBolsaParams(
          prendaId: 'ceniza',
          talla: 'M',
          colorIndice: 0,
        ),
      );
      await vaciar(const NoParams());
      expect(store.bolsa, isEmpty);
    });

    test('Autenticación y Seguridad: IniciarSesion, CrearCuenta, CerrarSesion, redactKey y TryOnRegistry', () async {
      final iniciar = IniciarSesion(authRepo);
      final crear = CrearCuenta(authRepo);
      final cerrar = CerrarSesion(authRepo);

      final loginRes = await iniciar(
        const IniciarSesionParams(
          correo: 'michaeldev@gmail.com',
          contrasena: 'silueta2026',
        ),
      );
      expect(loginRes.isRight(), isTrue);
      expect(loginRes.getOrElse(() => throw StateError('')).nombre, 'Michael Dev');

      final crearRes = await crear(
        const CrearCuentaParams(
          nombre: 'Michael Dev',
          correo: 'michaeldev@gmail.com',
          contrasena: 'silueta2026',
        ),
      );
      expect(crearRes.isRight(), isTrue);

      final cerrarRes = await cerrar(const NoParams());
      expect(cerrarRes.isRight(), isTrue);

      // Verificación de redactKey(texto, clave) del paquete tryon_providers
      const claveSecreta = 'sk-proj1234567890abcdef';
      const textoConLlave = 'Error con clave sk-proj1234567890abcdef en relay';
      expect(redactKey(textoConLlave, claveSecreta), 'Error con clave *** en relay');

      // Verificación de los 5 proveedores oficiales en TryOnRegistry + registro de FakeTryOnProvider
      final registry = TryOnRegistry();
      expect(registry.byId('openai').id, 'openai');
      expect(registry.byId('gemini').id, 'gemini');
      expect(registry.byId('seedream').id, 'seedream');
      expect(registry.byId('xai').id, 'xai');
      expect(registry.byId('custom').id, 'custom');
      registry.register(FakeTryOnProvider());
      expect(registry.byId('fake').id, 'fake');
    });
  });
}
