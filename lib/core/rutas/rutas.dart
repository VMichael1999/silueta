import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:silueta/core/rutas/nombres_ruta.dart';
import 'package:silueta/core/widgets/barra_pestanas.dart';
import 'package:silueta/features/autenticacion/presentation/pages/autenticacion_pages.dart';
import 'package:silueta/features/bolsa/presentation/pages/bolsa_pages.dart';
import 'package:silueta/features/catalogo/presentation/pages/catalogo_pages.dart';
import 'package:silueta/features/cuenta/presentation/pages/cuenta_pages.dart';
import 'package:silueta/features/modelo/presentation/pages/modelo_pages.dart';
import 'package:silueta/features/probador/presentation/bloc/silueta_app_cubit.dart';
import 'package:silueta/features/probador/presentation/pages/probador_pages.dart';

/// Enrutador `GoRouter` con `ShellRoute` para las cuatro pestañas
/// (`probador`, `tienda`, `looks`, `bolsa`) y rutas normales para las otras 19 pantallas.
GoRouter crearEnrutadorSilueta({
  String ubicacionInicial = NombresRuta.splash,
  bool autoNavegarSplash = true,
}) {
  return GoRouter(
    initialLocation: ubicacionInicial,
    routes: [
      GoRoute(
        path: NombresRuta.splash,
        builder: (context, state) => SplashPage(
          autoNavegar: autoNavegarSplash,
        ),
      ),
      GoRoute(
        path: NombresRuta.bienvenida,
        builder: (context, state) => const BienvenidaPage(),
      ),
      GoRoute(
        path: NombresRuta.ingresar,
        builder: (context, state) => const IngresarPage(),
      ),
      GoRoute(
        path: NombresRuta.crearCuenta,
        builder: (context, state) => const CrearCuentaPage(),
      ),

      // ShellRoute de las 4 pestañas principales
      ShellRoute(
        builder: (context, state, child) {
          return _ShellConPestanas(
            ubicacion: state.uri.path,
            child: child,
          );
        },
        routes: [
          GoRoute(
            path: NombresRuta.probador,
            builder: (context, state) => const ProbadorPage(),
          ),
          GoRoute(
            path: NombresRuta.tienda,
            builder: (context, state) => const TiendaPage(),
          ),
          GoRoute(
            path: NombresRuta.looks,
            builder: (context, state) => const LooksPage(),
          ),
          GoRoute(
            path: NombresRuta.bolsa,
            builder: (context, state) => const BolsaPage(),
          ),
        ],
      ),

      // Rutas del modelo
      GoRoute(
        path: NombresRuta.modelo,
        builder: (context, state) => const ModeloPage(),
      ),
      GoRoute(
        path: NombresRuta.modeloCamara,
        builder: (context, state) => const CamaraPage(),
      ),
      GoRoute(
        path: NombresRuta.modeloMedidas,
        builder: (context, state) => const MedidasPage(),
      ),
      GoRoute(
        path: NombresRuta.modeloPrivacidad,
        builder: (context, state) => const PrivacidadPage(),
      ),

      // Catálogo y ficha
      GoRoute(
        path: NombresRuta.buscar,
        builder: (context, state) => const BuscarPage(),
      ),
      GoRoute(
        path: '/producto/:id',
        builder: (context, state) => FichaProductoPage(
          prendaId: state.pathParameters['id'] ?? 'paño',
        ),
      ),

      // Flujo de generación del probador
      GoRoute(
        path: NombresRuta.probando,
        builder: (context, state) => const ProbandoPage(),
      ),
      GoRoute(
        path: NombresRuta.resultado,
        builder: (context, state) => const ResultadoPage(),
      ),
      GoRoute(
        path: NombresRuta.comparar,
        builder: (context, state) => const CompararPage(),
      ),

      // Pago y pedidos
      GoRoute(
        path: NombresRuta.pago,
        builder: (context, state) => const PagoPage(),
      ),
      GoRoute(
        path: NombresRuta.confirmado,
        builder: (context, state) => const ConfirmadoPage(),
      ),
      GoRoute(
        path: '/pedido/:id',
        builder: (context, state) => SeguimientoPage(
          pedidoId: state.pathParameters['id'] ?? 'SL-7398',
        ),
      ),
      GoRoute(
        path: NombresRuta.pedidos,
        builder: (context, state) => const PedidosPage(),
      ),

      // Cuenta
      GoRoute(
        path: NombresRuta.perfil,
        builder: (context, state) => const PerfilPage(),
      ),
      GoRoute(
        path: NombresRuta.avisos,
        builder: (context, state) => const AvisosPage(),
      ),
    ],
  );
}

class _ShellConPestanas extends StatelessWidget {
  const _ShellConPestanas({
    required this.ubicacion,
    required this.child,
  });

  final String ubicacion;
  final Widget child;

  int get _indiceActual {
    if (ubicacion.startsWith(NombresRuta.tienda)) return 1;
    if (ubicacion.startsWith(NombresRuta.looks)) return 2;
    if (ubicacion.startsWith(NombresRuta.bolsa)) return 3;
    return 0;
  }

  @override
  Widget build(BuildContext context) {
    final cantidadBolsa = context.select<SiluetaAppCubit, int>(
      (c) => c.state.totalesBolsa.cantidadItems,
    );

    return Scaffold(
      body: Stack(
        fit: StackFit.expand,
        children: [
          child,
          Positioned(
            left: 0,
            right: 0,
            bottom: 0,
            child: BarraPestanas(
              indiceActual: _indiceActual,
              cantidadBolsa: cantidadBolsa,
              onTap: (idx) {
                switch (idx) {
                  case 0:
                    context.go(NombresRuta.probador);
                  case 1:
                    context.go(NombresRuta.tienda);
                  case 2:
                    context.go(NombresRuta.looks);
                  case 3:
                    context.go(NombresRuta.bolsa);
                }
              },
            ),
          ),
        ],
      ),
    );
  }
}
