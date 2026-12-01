import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:intl/intl.dart';
import 'package:silueta/core/di/inyeccion.dart';
import 'package:silueta/core/rutas/nombres_ruta.dart';
import 'package:silueta/core/rutas/rutas.dart';
import 'package:silueta/core/tema/tema_oscuro.dart';
import 'package:silueta/core/widgets/aviso_flotante.dart';
import 'package:silueta/features/probador/presentation/bloc/probar_prenda_bloc.dart';
import 'package:silueta/features/probador/presentation/bloc/silueta_app_cubit.dart';
import 'package:silueta/l10n/generated/app_localizations.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  SystemChrome.setSystemUIOverlayStyle(
    const SystemUiOverlayStyle(
      statusBarColor: Colors.transparent,
      statusBarIconBrightness: Brightness.light,
      statusBarBrightness: Brightness.dark,
    ),
  );
  await initializeDateFormatting('es_PE');
  Intl.defaultLocale = 'es_PE';
  await configurarInyeccion();

  final envRuta = Platform.environment['SILUETA_ROUTE'];
  runApp(
    SiluetaApp(
      ubicacionInicial:
          (envRuta != null && envRuta.startsWith('/')) ? envRuta : NombresRuta.splash,
    ),
  );
}

class SiluetaApp extends StatefulWidget {
  const SiluetaApp({
    super.key,
    this.ubicacionInicial = NombresRuta.splash,
    this.autoNavegarSplash = true,
  });

  final String ubicacionInicial;
  final bool autoNavegarSplash;

  @override
  State<SiluetaApp> createState() => _SiluetaAppState();
}

class _SiluetaAppState extends State<SiluetaApp> {
  late final GoRouter _router;

  @override
  void initState() {
    super.initState();
    _router = crearEnrutadorSilueta(
      ubicacionInicial: widget.ubicacionInicial,
      autoNavegarSplash: widget.autoNavegarSplash,
    );
  }

  @override
  Widget build(BuildContext context) {
    return MultiBlocProvider(
      providers: [
        BlocProvider<SiluetaAppCubit>.value(
          value: getIt<SiluetaAppCubit>(),
        ),
        BlocProvider<ProbarPrendaBloc>(
          create: (_) => getIt<ProbarPrendaBloc>(),
        ),
      ],
      child: MaterialApp.router(
        title: 'Silueta',
        debugShowCheckedModeBanner: false,
        theme: SiluetaTemaOscuro.theme,
        routerConfig: _router,
        locale: const Locale('es', 'PE'),
        supportedLocales: const [
          Locale('es', 'PE'),
          Locale('es'),
        ],
        localizationsDelegates: const [
          AppLocalizations.delegate,
          GlobalMaterialLocalizations.delegate,
          GlobalWidgetsLocalizations.delegate,
          GlobalCupertinoLocalizations.delegate,
        ],
        builder: (context, child) {
          return AvisoFlotanteOverlay(
            child: child ?? const SizedBox.shrink(),
          );
        },
      ),
    );
  }
}
