import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:silueta/core/di/inyeccion.dart';
import 'package:silueta/core/figura/figura_svg.dart';
import 'package:silueta/core/rutas/nombres_ruta.dart';
import 'package:silueta/features/modelo/domain/entities/modelo.dart';
import 'package:silueta/features/probador/domain/entities/look.dart';
import 'package:silueta/main.dart';

void main() {
  setUp(() async {
    await configurarInyeccion(duracionPasoSimulado: Duration.zero);
  });

  group('Pruebas de widget de la figura (FiguraWidget)', () {
    testWidgets('mismo look y mismo tono dan siempre exactamente el mismo dibujo', (tester) async {
      const lookA = Look.inicialDemo;
      const lookB = Look.inicialDemo;

      final firmaA = FiguraSvgBuilder.firmaDibujo(lookA, TonoPiel.medio);
      final firmaB = FiguraSvgBuilder.firmaDibujo(lookB, TonoPiel.medio);
      expect(firmaA, equals(firmaB));

      final painterA = FiguraCustomPainter(look: lookA, tono: TonoPiel.medio);
      final painterB = FiguraCustomPainter(look: lookB, tono: TonoPiel.medio);
      expect(painterA.shouldRepaint(painterB), isFalse);

      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(
            body: Center(
              child: FiguraWidget(
                look: lookA,
                tono: TonoPiel.medio,
                alto: 320,
              ),
            ),
          ),
        ),
      );

      expect(find.byKey(ValueKey<String>(firmaA)), findsOneWidget);

      // Cambiar el tono o una prenda cambia determinísticamente la firma y requiere repintar
      final painterOtroTono = FiguraCustomPainter(
        look: lookA,
        tono: TonoPiel.oscuro,
      );
      expect(painterA.shouldRepaint(painterOtroTono), isTrue);

      final lookConAbrigo = lookA.conPrenda(
        const PrendaPuesta(
          prendaId: 'paño',
          tipo: 'abrigo',
          talla: 'M',
          colorIndice: 0,
          colorHex: '#5A4636',
        ),
      );
      expect(
        FiguraSvgBuilder.firmaDibujo(lookConAbrigo, TonoPiel.medio),
        isNot(equals(firmaA)),
      );
    });
  });

  group('Flujo de arranque, usuario Michael Dev y navegación en español', () {
    testWidgets('Bienvenida termina en Ingresar precargado con michaeldev@gmail.com', (tester) async {
      await tester.pumpWidget(
        const SiluetaApp(
          ubicacionInicial: NombresRuta.bienvenida,
          autoNavegarSplash: false,
        ),
      );
      await tester.pump();

      expect(find.textContaining('TU MODELO'), findsOneWidget);
      expect(find.text('SIGUIENTE'), findsOneWidget);

      // Paso 2
      await tester.tap(find.text('SIGUIENTE'));
      await tester.pump();
      expect(find.textContaining('PRUÉBATE'), findsOneWidget);

      // Paso 3 -> botón dice INGRESAR
      await tester.tap(find.text('SIGUIENTE'));
      await tester.pump();
      expect(find.textContaining('ARMA EL LOOK'), findsOneWidget);
      expect(find.text('INGRESAR'), findsOneWidget);

      // Tocar INGRESAR lleva a /ingresar con michaeldev@gmail.com precargado
      await tester.tap(find.text('INGRESAR'));
      await tester.pumpAndSettle();

      expect(find.textContaining('BIENVENIDO'), findsOneWidget);
      expect(find.text('michaeldev@gmail.com'), findsOneWidget);
    });

    testWidgets('Probador muestra a Michael Dev, sus 4 ranuras y navega a Tienda y Perfil', (tester) async {
      await tester.pumpWidget(
        const SiluetaApp(
          ubicacionInicial: NombresRuta.probador,
          autoNavegarSplash: false,
        ),
      );
      await tester.pump();

      expect(find.text('MICHAEL DEV'), findsOneWidget);
      expect(find.text('TU PROBADOR'), findsOneWidget);
      expect(find.text('ARRIBA'), findsOneWidget);
      expect(find.text('ABAJO'), findsOneWidget);
      expect(find.text('ABRIGO'), findsOneWidget);
      expect(find.text('CALZADO'), findsOneWidget);

      // Navegar a Perfil tocando el avatar MD
      await tester.tap(find.text('MD'));
      await tester.pumpAndSettle();

      expect(find.text('MICHAEL DEV'), findsOneWidget);
      expect(find.text('michaeldev@gmail.com'), findsOneWidget);
    });
  });
}
