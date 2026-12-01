import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:silueta/core/figura/figura_svg.dart';
import 'package:silueta/core/rutas/nombres_ruta.dart';
import 'package:silueta/core/tema/colores.dart';
import 'package:silueta/core/tema/dimensiones.dart';
import 'package:silueta/core/tema/tipografia.dart';
import 'package:silueta/core/widgets/aviso_flotante.dart';
import 'package:silueta/core/widgets/barra_pestanas.dart';
import 'package:silueta/core/widgets/boton_primario.dart';
import 'package:silueta/core/widgets/campo_texto.dart';
import 'package:silueta/core/widgets/silueta_icono.dart';
import 'package:silueta/features/modelo/domain/entities/modelo.dart';
import 'package:silueta/features/probador/domain/entities/look.dart';
import 'package:silueta/features/probador/domain/entities/ranura.dart';
import 'package:silueta/features/probador/presentation/bloc/silueta_app_cubit.dart';

/// 1 · Pantalla `/` — Splash (`#s-splash` en `silueta-prototipo.html`).
class SplashPage extends StatefulWidget {
  const SplashPage({
    super.key,
    this.autoNavegar = true,
  });

  final bool autoNavegar;

  @override
  State<SplashPage> createState() => _SplashPageState();
}

class _SplashPageState extends State<SplashPage>
    with SingleTickerProviderStateMixin {
  late final AnimationController _ctrl;
  Timer? _navTimer;

  static const Look _splashLook = Look(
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
        prendaId: 'paño',
        tipo: 'abrigo',
        talla: 'M',
        colorIndice: 0,
        colorHex: '#5A4636',
      ),
      Ranura.pies: PrendaPuesta(
        prendaId: 'borcego',
        tipo: 'bota',
        talla: '41',
        colorIndice: 0,
        colorHex: '#2A2622',
      ),
    },
  );

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2800),
    )..forward();

    if (widget.autoNavegar) {
      _navTimer = Timer(const Duration(milliseconds: 2800), () {
        if (mounted) {
          context.go(NombresRuta.bienvenida);
        }
      });
    }
  }

  @override
  void dispose() {
    _navTimer?.cancel();
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final disableAnim = MediaQuery.maybeDisableAnimationsOf(context) ?? false;

    return Scaffold(
      backgroundColor: SiluetaColores.bgSplash,
      body: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: () {
          _navTimer?.cancel();
          context.go(NombresRuta.bienvenida);
        },
        child: AnimatedBuilder(
          animation: _ctrl,
          builder: (context, _) {
            final t = disableAnim ? 1.0 : _ctrl.value;
            final figCurve = const Interval(
              0.0,
              0.42,
              curve: Cubic(0.2, 1.0, 0.32, 1.0),
            ).transform(t);
            final marcaCurve = const Interval(
              0.18,
              0.56,
              curve: Cubic(0.22, 1.0, 0.3, 1.0),
            ).transform(t);
            final barCurve = const Interval(
              0.10,
              0.85,
              curve: Cubic(0.4, 0.0, 0.2, 1.0),
            ).transform(t);
            final sweepCurve = const Interval(
              0.18,
              0.95,
              curve: Cubic(0.4, 0.0, 0.3, 1.0),
            ).transform(t);

            final letterSpacingEm = 0.60 - (0.60 - 0.34) * marcaCurve;

            return Stack(
              fit: StackFit.expand,
              children: [
                // Figura vestida centrada
                Positioned(
                  top: 116,
                  left: 0,
                  right: 0,
                  child: Center(
                    child: Opacity(
                      opacity: figCurve.clamp(0.0, 1.0),
                      child: Transform.translate(
                        offset: Offset(0, 26 * (1 - figCurve)),
                        child: Transform.scale(
                          scale: 0.94 + 0.06 * figCurve,
                          child: const SizedBox(
                            width: 214,
                            child: FiguraWidget(
                              look: _splashLook,
                              tono: TonoPiel.medio,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),

                // Barrido de luz de pasarela una sola vez
                if (!disableAnim)
                  Positioned.fill(
                    child: IgnorePointer(
                      child: FractionalTranslation(
                        translation: Offset(-0.6 + 1.8 * sweepCurve, 0),
                        child: Transform.rotate(
                          angle: 14 * 3.14159265 / 180,
                          child: Container(
                            decoration: const BoxDecoration(
                              gradient: LinearGradient(
                                colors: [
                                  Colors.transparent,
                                  Color(0x28EDE7DF),
                                  Color(0x4CEDE7DF),
                                  Color(0x28EDE7DF),
                                  Colors.transparent,
                                ],
                                stops: [0.20, 0.42, 0.50, 0.58, 0.80],
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),

                // Marca "SILUETA" + lema
                Positioned(
                  left: 20,
                  right: 20,
                  bottom: 168,
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Opacity(
                        opacity: marcaCurve.clamp(0.0, 1.0),
                        child: Text(
                          'SILUETA',
                          textAlign: TextAlign.center,
                          style: SiluetaTipografia.archivo(
                            size: 46,
                            weight: FontWeight.w600,
                            color: SiluetaColores.ink,
                            height: 1.0,
                            letterSpacing: 46 * letterSpacingEm,
                          ),
                        ),
                      ),
                      const SizedBox(height: 14),
                      Opacity(
                        opacity: marcaCurve.clamp(0.0, 1.0),
                        child: Text(
                          'PRUÉBATELO ANTES DE COMPRARLO',
                          textAlign: TextAlign.center,
                          style: SiluetaTipografia.archivo(
                            size: 10,
                            weight: FontWeight.w500,
                            color: SiluetaColores.ink3,
                            letterSpacing: 10 * 0.42,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),

                // Barra de carga de 90 × 2 px en cobalto
                Positioned(
                  bottom: 118,
                  left: 0,
                  right: 0,
                  child: Center(
                    child: Container(
                      width: 90,
                      height: 2,
                      decoration: const BoxDecoration(
                        color: SiluetaColores.line,
                        borderRadius: SiluetaDimensiones.brPildora,
                      ),
                      alignment: Alignment.centerLeft,
                      child: FractionallySizedBox(
                        widthFactor: barCurve.clamp(0.0, 1.0),
                        child: Container(
                          height: 2,
                          decoration: const BoxDecoration(
                            color: SiluetaColores.ac,
                            borderRadius: SiluetaDimensiones.brPildora,
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}

/// 2 · Pantalla `/bienvenida` — Onboarding de 3 pasos (`#s-onb` en `silueta-prototipo.html`).
/// Cada paso cambia el look de la figura; los puntos son líneas, no círculos.
/// Termina en Ingresar (`/ingresar`), y "Saltar" va al mismo sitio.
class BienvenidaPage extends StatefulWidget {
  const BienvenidaPage({super.key});

  @override
  State<BienvenidaPage> createState() => _BienvenidaPageState();
}

class _BienvenidaPageState extends State<BienvenidaPage> {
  int _paso = 0;

  static const List<(String titulo, String texto, Look look)> _pasos = [
    (
      'Tu modelo,\nuna sola vez',
      'Una foto de frente y tus medidas. A partir de ahí toda la tienda se prueba sobre ti, no sobre una modelo de catálogo.',
      Look(
        capas: {
          Ranura.top: PrendaPuesta(
            prendaId: 'ceniza',
            tipo: 'camiseta',
            talla: 'M',
            colorIndice: 0,
            colorHex: '#E8E2D8',
          ),
          Ranura.bottom: PrendaPuesta(
            prendaId: 'denim',
            tipo: 'jean',
            talla: '32',
            colorIndice: 0,
            colorHex: '#3A5272',
          ),
          Ranura.pies: PrendaPuesta(
            prendaId: 'lona',
            tipo: 'zapatilla',
            talla: '41',
            colorIndice: 0,
            colorHex: '#F2EFE9',
          ),
        },
      ),
    ),
    (
      'Pruébate\nsin probarte',
      'Tocas una prenda y la ves puesta en segundos. Cambias el color y se actualiza sin volver a empezar.',
      Look(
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
    (
      'Arma el look\ncompleto',
      'Camisa, pantalón, abrigo y zapatos sobre la misma figura. Lo guardas con nombre y lo pides entero.',
      Look(
        capas: {
          Ranura.top: PrendaPuesta(
            prendaId: 'lino',
            tipo: 'camisa',
            talla: 'M',
            colorIndice: 2,
            colorHex: '#F2EFE9',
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
            colorIndice: 1,
            colorHex: '#6B4A2E',
          ),
        },
      ),
    ),
  ];

  void _avanzar() {
    if (_paso < _pasos.length - 1) {
      setState(() => _paso++);
    } else {
      context.go(NombresRuta.ingresar);
    }
  }

  @override
  Widget build(BuildContext context) {
    final actual = _pasos[_paso];
    final tono = context.select<SiluetaAppCubit, TonoPiel>(
      (c) => c.state.modelo.tono,
    );

    return Scaffold(
      backgroundColor: SiluetaColores.bgSplash,
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Botón Saltar arriba a la derecha -> lleva a Ingresar
              Align(
                alignment: Alignment.centerRight,
                child: Semantics(
                  button: true,
                  label: 'Saltar',
                  child: GestureDetector(
                    behavior: HitTestBehavior.opaque,
                    onTap: () => context.go(NombresRuta.ingresar),
                    child: Container(
                      constraints: const BoxConstraints(
                        minWidth: SiluetaDimensiones.minTouchTarget,
                        minHeight: SiluetaDimensiones.minTouchTarget,
                      ),
                      alignment: Alignment.center,
                      padding: const EdgeInsets.symmetric(horizontal: 8),
                      child: Text(
                        'SALTAR',
                        style: SiluetaTipografia.archivo(
                          size: 10,
                          weight: FontWeight.w600,
                          color: SiluetaColores.ink3,
                          letterSpacing: 10 * 0.20,
                        ),
                      ),
                    ),
                  ),
                ),
              ),

              // Figura vestida según el paso actual
              Expanded(
                child: Center(
                  child: AnimatedSwitcher(
                    duration: const Duration(milliseconds: 280),
                    child: Padding(
                      key: ValueKey<int>(_paso),
                      padding: const EdgeInsets.symmetric(vertical: 8),
                      child: FiguraWidget(
                        look: actual.$3,
                        tono: tono,
                      ),
                    ),
                  ),
                ),
              ),

              // Copy del paso
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 10),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      actual.$1.toUpperCase(),
                      style: SiluetaTipografia.ttl(size: 30),
                    ),
                    const SizedBox(height: 14),
                    Text(
                      actual.$2,
                      style: SiluetaTipografia.archivo(
                        size: 14.5,
                        color: SiluetaColores.ink2,
                        height: 1.62,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 28),

              // Indicadores lineales (.pts i: height 2px, flex 1, no círculos)
              Row(
                children: [
                  for (var i = 0; i < _pasos.length; i++) ...[
                    Expanded(
                      child: AnimatedContainer(
                        duration: const Duration(milliseconds: 240),
                        height: 2,
                        decoration: BoxDecoration(
                          color: i <= _paso
                              ? SiluetaColores.ac
                              : SiluetaColores.line,
                          borderRadius: SiluetaDimensiones.brPildora,
                        ),
                      ),
                    ),
                    if (i < _pasos.length - 1) const SizedBox(width: 6),
                  ],
                ],
              ),
              const SizedBox(height: 20),

              BotonPrimario(
                texto: _paso == _pasos.length - 1 ? 'Ingresar' : 'Siguiente',
                onPressed: _avanzar,
              ),
              const SizedBox(height: 24),
            ],
          ),
        ),
      ),
    );
  }
}

/// 3 · Pantalla `/ingresar` — Iniciar sesión (`#s-login` en `silueta-prototipo.html`).
/// Es donde termina el onboarding; precargado con `michaeldev@gmail.com` y `silueta2026`.
class IngresarPage extends StatefulWidget {
  const IngresarPage({super.key});

  @override
  State<IngresarPage> createState() => _IngresarPageState();
}

class _IngresarPageState extends State<IngresarPage> {
  late final TextEditingController _correoCtrl;
  late final TextEditingController _passCtrl;

  @override
  void initState() {
    super.initState();
    final user = context.read<SiluetaAppCubit>().state.usuario;
    _correoCtrl = TextEditingController(text: user.correo);
    _passCtrl = TextEditingController(text: 'silueta2026');
  }

  @override
  void dispose() {
    _correoCtrl.dispose();
    _passCtrl.dispose();
    super.dispose();
  }

  Future<void> _ingresar() async {
    final cubit = context.read<SiluetaAppCubit>();
    await cubit.login(
      correo: _correoCtrl.text,
      contrasena: _passCtrl.text,
    );
    if (!mounted) return;
    AvisoFlotante.mostrar(
      context,
      'Bienvenido, ${cubit.state.usuario.nombre}',
    );
    context.go(NombresRuta.probador);
  }

  void _social(String proveedor) {
    AvisoFlotante.mostrar(context, 'Continuando con $proveedor…');
    context.go(NombresRuta.probador);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: SiluetaColores.bg,
      body: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const BarraNavegacionSuperior(titulo: 'Ingresar'),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 26, 20, 40),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'BIENVENIDO\nDE VUELTA',
                    style: SiluetaTipografia.ttl(),
                  ),
                  const SizedBox(height: 12),
                  Text(
                    'Tu modelo y tus looks te están esperando.',
                    style: SiluetaTipografia.lbl(),
                  ),
                  const SizedBox(height: 26),
                  CampoTexto(
                    etiqueta: 'Correo',
                    icono: 'i-mail',
                    controller: _correoCtrl,
                    teclado: TextInputType.emailAddress,
                  ),
                  CampoTexto(
                    etiqueta: 'Contraseña',
                    icono: 'i-lock',
                    controller: _passCtrl,
                    esContrasena: true,
                  ),
                  Align(
                    alignment: Alignment.centerRight,
                    child: GestureDetector(
                      behavior: HitTestBehavior.opaque,
                      onTap: () => AvisoFlotante.mostrar(
                        context,
                        'Recuperar contraseña: pendiente en el prototipo',
                      ),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(vertical: 8),
                        child: Text(
                          '¿Olvidaste tu contraseña?',
                          style: SiluetaTipografia.archivo(
                            size: 13,
                            color: SiluetaColores.ink2,
                          ),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 14),
                  BotonPrimario(
                    texto: 'Ingresar',
                    onPressed: _ingresar,
                  ),
                  const _DivisorOBien(),
                  _BotonesSociales(onSocial: _social),
                  const SizedBox(height: 20),
                  Center(
                    child: Semantics(
                      button: true,
                      label: '¿Primera vez? Crea tu cuenta',
                      child: GestureDetector(
                        behavior: HitTestBehavior.opaque,
                        onTap: () => context.go(NombresRuta.crearCuenta),
                        child: Padding(
                          padding: const EdgeInsets.all(8),
                          child: RichText(
                            text: TextSpan(
                              style: SiluetaTipografia.archivo(
                                size: 13,
                                color: SiluetaColores.ink2,
                              ),
                              children: [
                                const TextSpan(text: '¿Primera vez? '),
                                TextSpan(
                                  text: 'Crea tu cuenta',
                                  style: SiluetaTipografia.archivo(
                                    size: 13,
                                    weight: FontWeight.w600,
                                    color: SiluetaColores.ac2,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// 4 · Pantalla `/crear` — Crear cuenta (`#s-crear` en `silueta-prototipo.html`).
class CrearCuentaPage extends StatefulWidget {
  const CrearCuentaPage({super.key});

  @override
  State<CrearCuentaPage> createState() => _CrearCuentaPageState();
}

class _CrearCuentaPageState extends State<CrearCuentaPage> {
  final TextEditingController _nombreCtrl = TextEditingController();
  final TextEditingController _correoCtrl = TextEditingController();
  final TextEditingController _passCtrl = TextEditingController();

  @override
  void dispose() {
    _nombreCtrl.dispose();
    _correoCtrl.dispose();
    _passCtrl.dispose();
    super.dispose();
  }

  Future<void> _crear() async {
    final cubit = context.read<SiluetaAppCubit>();
    await cubit.registrar(
      nombre: _nombreCtrl.text.trim().isEmpty
          ? 'Michael Dev'
          : _nombreCtrl.text.trim(),
      correo: _correoCtrl.text.trim().isEmpty
          ? 'michaeldev@gmail.com'
          : _correoCtrl.text.trim(),
      contrasena:
          _passCtrl.text.isEmpty ? 'silueta2026' : _passCtrl.text,
    );
    if (!mounted) return;
    AvisoFlotante.mostrar(
      context,
      'Bienvenido, ${cubit.state.usuario.nombre}',
    );
    context.go(NombresRuta.probador);
  }

  void _social(String proveedor) {
    AvisoFlotante.mostrar(context, 'Continuando con $proveedor…');
    context.go(NombresRuta.probador);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: SiluetaColores.bg,
      body: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const BarraNavegacionSuperior(titulo: 'Crear cuenta'),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 26, 20, 40),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'EMPECEMOS\nPOR TI',
                    style: SiluetaTipografia.ttl(),
                  ),
                  const SizedBox(height: 12),
                  Text(
                    'Con tu cuenta guardas tu modelo, tus medidas y tus looks.',
                    style: SiluetaTipografia.lbl(),
                  ),
                  const SizedBox(height: 26),
                  CampoTexto(
                    etiqueta: 'Nombre',
                    icono: 'i-user',
                    controller: _nombreCtrl,
                    placeholder: 'Tu nombre y apellido',
                  ),
                  CampoTexto(
                    etiqueta: 'Correo',
                    icono: 'i-mail',
                    controller: _correoCtrl,
                    placeholder: 'tucorreo@ejemplo.com',
                    teclado: TextInputType.emailAddress,
                  ),
                  CampoTexto(
                    etiqueta: 'Contraseña',
                    icono: 'i-lock',
                    controller: _passCtrl,
                    placeholder: 'Mínimo 8 caracteres',
                    esContrasena: true,
                  ),
                  const SizedBox(height: 8),
                  BotonPrimario(
                    texto: 'Crear cuenta',
                    onPressed: _crear,
                  ),
                  const _DivisorOBien(),
                  _BotonesSociales(onSocial: _social),
                  const SizedBox(height: 20),
                  Center(
                    child: Semantics(
                      button: true,
                      label: '¿Ya tienes cuenta? Ingresa',
                      child: GestureDetector(
                        behavior: HitTestBehavior.opaque,
                        onTap: () => context.go(NombresRuta.ingresar),
                        child: Padding(
                          padding: const EdgeInsets.all(8),
                          child: RichText(
                            text: TextSpan(
                              style: SiluetaTipografia.archivo(
                                size: 13,
                                color: SiluetaColores.ink2,
                              ),
                              children: [
                                const TextSpan(text: '¿Ya tienes cuenta? '),
                                TextSpan(
                                  text: 'Ingresa',
                                  style: SiluetaTipografia.archivo(
                                    size: 13,
                                    weight: FontWeight.w600,
                                    color: SiluetaColores.ac2,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _DivisorOBien extends StatelessWidget {
  const _DivisorOBien();

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: 20),
      child: Row(
        children: [
          const Expanded(
            child: Divider(color: SiluetaColores.line, height: 1),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12),
            child: Text(
              'O',
              style: SiluetaTipografia.archivo(
                size: 9.5,
                weight: FontWeight.w600,
                color: SiluetaColores.ink3,
                letterSpacing: 9.5 * 0.20,
              ),
            ),
          ),
          const Expanded(
            child: Divider(color: SiluetaColores.line, height: 1),
          ),
        ],
      ),
    );
  }
}

class _BotonesSociales extends StatelessWidget {
  const _BotonesSociales({required this.onSocial});

  final ValueChanged<String> onSocial;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: 12),
      child: Row(
        children: [
          Expanded(
            child: _BotonSocial(
              icono: 'i-apple',
              nombre: 'Apple',
              onTap: () => onSocial('Apple'),
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: _BotonSocial(
              icono: 'i-google',
              nombre: 'Google',
              onTap: () => onSocial('Google'),
            ),
          ),
        ],
      ),
    );
  }
}

class _BotonSocial extends StatelessWidget {
  const _BotonSocial({
    required this.icono,
    required this.nombre,
    required this.onTap,
  });

  final String icono;
  final String nombre;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: nombre,
      child: Material(
        color: SiluetaColores.surf2,
        shape: const StadiumBorder(
          side: BorderSide(color: SiluetaColores.line, width: 1),
        ),
        child: InkWell(
          customBorder: SiluetaDimensiones.pildoraShape,
          onTap: onTap,
          child: SizedBox(
            height: 50,
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                SiluetaIcono(icono, size: 17, color: SiluetaColores.ink),
                const SizedBox(width: 8),
                Text(
                  nombre.toUpperCase(),
                  style: SiluetaTipografia.archivo(
                    size: 11,
                    weight: FontWeight.w600,
                    color: SiluetaColores.ink,
                    letterSpacing: 11 * 0.12,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
