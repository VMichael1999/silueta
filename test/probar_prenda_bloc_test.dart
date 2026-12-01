import 'package:bloc_test/bloc_test.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:silueta/core/database/silueta_store.dart';
import 'package:silueta/features/catalogo/domain/entities/prenda.dart';
import 'package:silueta/features/modelo/domain/entities/modelo.dart';
import 'package:silueta/features/probador/data/datasources/probador_remote_datasource.dart';
import 'package:silueta/features/probador/data/repositories/probador_repository_impl.dart';
import 'package:silueta/features/probador/domain/entities/look.dart';
import 'package:silueta/features/probador/domain/usecases/probar_prenda.dart';
import 'package:silueta/features/probador/presentation/bloc/probar_prenda_bloc.dart';
import 'package:tryon_providers/tryon_providers.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late Prenda abrigoPano;

  setUp(() {
    abrigoPano = SiluetaStore.catalogoInicialDemo.firstWhere(
      (p) => p.id == 'paño',
    );
  });

  group('ProbarPrendaBloc integrado con tryon_providers (Sección 7 y 10)', () {
    blocTest<ProbarPrendaBloc, ProbarPrendaState>(
      '1. Éxito: emite los 4 pasos nombrados en orden y finaliza en ProbarPrendaExito con warning preservado',
      build: () {
        final store = SiluetaStore();
        final registry = TryOnRegistry();
        final fake = FakeTryOnProvider(
          latenciaSimulada: const Duration(milliseconds: 100),
          advertenciaSimulada:
              'Se reintentó con el campo de imagen «image» y funcionó.',
        );
        registry.register(fake);
        final repo = ProbadorRepositoryImpl(
          store: store,
          remoteDataSource: ProbadorRemoteDataSourceImpl(
            provider: registry.byId('fake'),
          ),
        );
        return ProbarPrendaBloc(
          probarPrenda: ProbarPrenda(repo),
          duracionPaso: const Duration(milliseconds: 15),
        );
      },
      act: (bloc) => bloc.add(
        IniciarPruebaEvent(
          modelo: Modelo.inicialDemo,
          lookActual: Look.inicialDemo,
          prenda: abrigoPano,
          colorIndice: 0,
          talla: 'M',
        ),
      ),
      wait: const Duration(milliseconds: 220),
      verify: (bloc) {
        expect(bloc.state, isA<ProbarPrendaExito>());
        final exito = bloc.state as ProbarPrendaExito;
        expect(exito.desdeCache, isFalse);
        expect(exito.prenda.id, 'paño');
        expect(
          exito.resultado.warning,
          contains('Se reintentó con el campo de imagen'),
        );
      },
      expect: () => [
        isA<ProbarPrendaEnProgreso>().having(
          (s) => s.nombrePaso,
          'paso 1',
          'Leyendo tu modelo',
        ),
        isA<ProbarPrendaEnProgreso>().having(
          (s) => s.nombrePaso,
          'paso 2',
          'Ajustando la prenda a tu silueta',
        ),
        isA<ProbarPrendaEnProgreso>().having(
          (s) => s.nombrePaso,
          'paso 3',
          'Resolviendo la caída y las sombras',
        ),
        isA<ProbarPrendaEnProgreso>().having(
          (s) => s.nombrePaso,
          'paso 4',
          'Afinando el color',
        ),
        isA<ProbarPrendaExito>(),
      ],
    );

    blocTest<ProbarPrendaBloc, ProbarPrendaState>(
      '2. SafetyBlocked: traduce explicarBloqueo(e) a ProbarPrendaBloqueoSeguridad sin reintentar y conserva el look',
      build: () {
        final store = SiluetaStore();
        final blocked = detectSafetyBlock(
          message: 'IMAGE_SAFETY blocked by InputImage filter: sexual content',
          apiKey: 'sk-test',
        )!;
        final fake = FakeTryOnProvider(
          latenciaSimulada: Duration.zero,
          falloSimulado: blocked,
        );
        final repo = ProbadorRepositoryImpl(
          store: store,
          remoteDataSource: ProbadorRemoteDataSourceImpl(provider: fake),
        );
        return ProbarPrendaBloc(
          probarPrenda: ProbarPrenda(repo),
          duracionPaso: Duration.zero,
        );
      },
      act: (bloc) => bloc.add(
        IniciarPruebaEvent(
          modelo: Modelo.inicialDemo,
          lookActual: Look.inicialDemo,
          prenda: abrigoPano,
          colorIndice: 0,
          talla: 'M',
        ),
      ),
      expect: () => [
        isA<ProbarPrendaBloqueoSeguridad>()
            .having(
              (s) => s.mensaje,
              'mensaje explicarBloqueo',
              'El proveedor bloqueó esta imagen por contenido sexual o muy revelador. Revisa la foto que subiste.',
            )
            .having((s) => s.lookSinCambios, 'look intacto', Look.inicialDemo),
      ],
    );

    blocTest<ProbarPrendaBloc, ProbarPrendaState>(
      '3. RateLimited: traduce RateLimited a ProbarPrendaLimiteUso con el mensaje de tráfico',
      build: () {
        final store = SiluetaStore();
        final fake = FakeTryOnProvider(
          latenciaSimulada: Duration.zero,
          falloSimulado: const RateLimited(
            'Demasiadas peticiones',
            retryAfter: Duration(seconds: 20),
          ),
        );
        final repo = ProbadorRepositoryImpl(
          store: store,
          remoteDataSource: ProbadorRemoteDataSourceImpl(provider: fake),
        );
        return ProbarPrendaBloc(
          probarPrenda: ProbarPrenda(repo),
          duracionPaso: Duration.zero,
        );
      },
      act: (bloc) => bloc.add(
        IniciarPruebaEvent(
          modelo: Modelo.inicialDemo,
          lookActual: Look.inicialDemo,
          prenda: abrigoPano,
          colorIndice: 0,
          talla: 'M',
        ),
      ),
      expect: () => [
        isA<ProbarPrendaLimiteUso>()
            .having(
              (s) => s.mensaje,
              'mensaje',
              'Hay mucha gente probándose ropa ahora mismo',
            )
            .having((s) => s.reintentarEnSegundos, 'retryAfter', 20),
      ],
    );

    blocTest<ProbarPrendaBloc, ProbarPrendaState>(
      '4. Error de red (NetworkFailure): emite ProbarPrendaSinConexion con la figura dibujada de respaldo',
      build: () {
        final store = SiluetaStore();
        final fake = FakeTryOnProvider(
          latenciaSimulada: Duration.zero,
          falloSimulado: const NetworkFailure(
            'No se pudo conectar con el proveedor. Revisa la red.',
          ),
        );
        final repo = ProbadorRepositoryImpl(
          store: store,
          remoteDataSource: ProbadorRemoteDataSourceImpl(provider: fake),
        );
        return ProbarPrendaBloc(
          probarPrenda: ProbarPrenda(repo),
          duracionPaso: Duration.zero,
        );
      },
      act: (bloc) => bloc.add(
        IniciarPruebaEvent(
          modelo: Modelo.inicialDemo,
          lookActual: Look.inicialDemo,
          prenda: abrigoPano,
          colorIndice: 0,
          talla: 'M',
        ),
      ),
      expect: () => [
        isA<ProbarPrendaSinConexion>(),
      ],
    );

    blocTest<ProbarPrendaBloc, ProbarPrendaState>(
      '5. Cancelación: aborta el CancelToken y emite ProbarPrendaCancelado dejando el look como estaba',
      build: () {
        final store = SiluetaStore();
        final fake = FakeTryOnProvider(
          latenciaSimulada: const Duration(milliseconds: 240),
        );
        final repo = ProbadorRepositoryImpl(
          store: store,
          remoteDataSource: ProbadorRemoteDataSourceImpl(provider: fake),
        );
        return ProbarPrendaBloc(
          probarPrenda: ProbarPrenda(repo),
          duracionPaso: const Duration(milliseconds: 60),
        );
      },
      act: (bloc) async {
        bloc.add(
          IniciarPruebaEvent(
            modelo: Modelo.inicialDemo,
            lookActual: Look.inicialDemo,
            prenda: abrigoPano,
            colorIndice: 0,
            talla: 'M',
          ),
        );
        await Future<void>.delayed(const Duration(milliseconds: 20));
        bloc.add(const CancelarPruebaEvent());
      },
      wait: const Duration(milliseconds: 100),
      expect: () => [
        isA<ProbarPrendaEnProgreso>(),
        isA<ProbarPrendaCancelado>().having(
          (s) => s.lookSinCambios,
          'look intacto',
          Look.inicialDemo,
        ),
      ],
    );

    test('6. Acierto de caché: segunda prueba idéntica sale del caché al instante sin llamar al proveedor', () async {
      final store = SiluetaStore();
      final fake = FakeTryOnProvider(latenciaSimulada: Duration.zero);
      final repo = ProbadorRepositoryImpl(
        store: store,
        remoteDataSource: ProbadorRemoteDataSourceImpl(provider: fake),
      );
      final usecase = ProbarPrenda(repo);

      // Primera llamada: genera y guarda en caché
      final res1 = await usecase(
        ProbarPrendaParams(
          modelo: Modelo.inicialDemo,
          lookActual: Look.inicialDemo,
          prenda: abrigoPano,
          colorIndice: 0,
          talla: 'M',
        ),
      );
      expect(res1.isRight(), isTrue);
      expect(fake.llamadas, 1);

      // Segunda llamada con mismos parámetros: acierto de caché instantáneo
      final bloc = ProbarPrendaBloc(
        probarPrenda: usecase,
        duracionPaso: const Duration(milliseconds: 50),
      );
      bloc.add(
        IniciarPruebaEvent(
          modelo: Modelo.inicialDemo,
          lookActual: Look.inicialDemo,
          prenda: abrigoPano,
          colorIndice: 0,
          talla: 'M',
        ),
      );
      await Future<void>.delayed(const Duration(milliseconds: 20));

      expect(bloc.state, isA<ProbarPrendaExito>());
      expect((bloc.state as ProbarPrendaExito).desdeCache, isTrue);
      expect(fake.llamadas, 1); // No volvió a invocar al proveedor
      await bloc.close();
    });
  });
}
