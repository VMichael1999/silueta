import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:silueta/core/rutas/nombres_ruta.dart';
import 'package:silueta/core/tema/colores.dart';
import 'package:silueta/core/tema/tipografia.dart';
import 'package:silueta/core/widgets/aviso_flotante.dart';
import 'package:silueta/core/widgets/barra_pestanas.dart';
import 'package:silueta/core/widgets/boton_suave.dart';
import 'package:silueta/core/widgets/fila_lista.dart';
import 'package:silueta/core/widgets/hoja_inferior.dart';
import 'package:silueta/features/probador/presentation/bloc/silueta_app_cubit.dart';

/// 22 · Pantalla `/perfil` — Perfil (`#s-perfil` en `silueta-prototipo.html`).
class PerfilPage extends StatelessWidget {
  const PerfilPage({super.key});

  @override
  Widget build(BuildContext context) {
    final cubit = context.watch<SiluetaAppCubit>();
    final state = cubit.state;

    return Scaffold(
      backgroundColor: SiluetaColores.bg,
      body: SingleChildScrollView(
        padding: const EdgeInsets.only(bottom: 110),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            BarraNavegacionSuperior(
              titulo: 'Perfil',
              onAtras: () =>
                  context.canPop() ? context.pop() : context.go(NombresRuta.probador),
              accionDerecha: BotonRedondoIcono(
                icono: 'i-editar',
                semanticLabel: 'Editar',
                onPressed: () => AvisoFlotante.mostrar(
                  context,
                  'Editar perfil: pendiente en el prototipo',
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 26, 20, 0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    state.usuario.nombre.toUpperCase(),
                    style: SiluetaTipografia.ttl(),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    state.usuario.correo,
                    style: SiluetaTipografia.lbl(),
                  ),
                ],
              ),
            ),
            GrupoCajaLista(
              titulo: 'Mi modelo',
              filas: [
                FilaLista(
                  icono: 'i-regla',
                  titulo: 'Mis medidas',
                  tag: '${state.modelo.alturaCm} cm',
                  mostrarChevron: true,
                  onTap: () => context.push(NombresRuta.modeloMedidas),
                ),
                FilaLista(
                  icono: 'i-camara',
                  titulo: 'Rehacer mi modelo',
                  mostrarChevron: true,
                  onTap: () => context.push(NombresRuta.modelo),
                ),
                FilaLista(
                  icono: 'i-escudo',
                  titulo: 'Privacidad de mi foto',
                  mostrarChevron: true,
                  onTap: () => context.push(NombresRuta.modeloPrivacidad),
                ),
              ],
            ),
            GrupoCajaLista(
              titulo: 'Compras',
              filas: [
                FilaLista(
                  icono: 'i-caja',
                  titulo: 'Mis pedidos',
                  tag: '${state.pedidos.isEmpty ? 1 : state.pedidos.length}',
                  mostrarChevron: true,
                  onTap: () => context.push(NombresRuta.pedidos),
                ),
                FilaLista(
                  icono: 'i-marcador',
                  titulo: 'Mis looks',
                  tag: '${state.looksGuardados.length}',
                  mostrarChevron: true,
                  onTap: () => context.go(NombresRuta.looks),
                ),
                FilaLista(
                  icono: 'i-pin',
                  titulo: 'Direcciones',
                  tag: '2',
                  mostrarChevron: true,
                  onTap: () => HojaInferior.mostrarDirecciones(context),
                ),
                FilaLista(
                  icono: 'i-tarjeta',
                  titulo: 'Métodos de pago',
                  tag: '3',
                  mostrarChevron: true,
                  onTap: () => HojaInferior.mostrarMetodosPago(context),
                ),
                FilaLista(
                  icono: 'i-volver',
                  titulo: 'Devoluciones',
                  mostrarChevron: true,
                  onTap: () => HojaInferior.mostrarDevolverOCambiar(context),
                ),
              ],
            ),
            GrupoCajaLista(
              filas: [
                FilaLista(
                  icono: 'i-salir',
                  titulo: 'Cerrar sesión',
                  colorTitulo: SiluetaColores.mal,
                  onTap: () async {
                    final ok = await HojaInferior.confirmar(
                      context: context,
                      titulo: '¿Cerrar sesión?',
                      texto:
                          'Tu modelo y tus looks quedan guardados en tu cuenta.',
                      textoOk: 'Cerrar sesión',
                    );
                    if (!ok || !context.mounted) return;
                    await cubit.salir();
                    if (!context.mounted) return;
                    AvisoFlotante.mostrar(context, 'Sesión cerrada');
                    context.go(NombresRuta.ingresar);
                  },
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

/// 23 · Pantalla `/avisos` — Avisos (`#s-avisos` en `silueta-prototipo.html`).
class AvisosPage extends StatelessWidget {
  const AvisosPage({super.key});

  @override
  Widget build(BuildContext context) {
    final cubit = context.watch<SiluetaAppCubit>();
    final avisos = cubit.state.avisos;

    return Scaffold(
      backgroundColor: SiluetaColores.bg,
      body: SingleChildScrollView(
        padding: const EdgeInsets.only(bottom: 40),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            BarraNavegacionSuperior(
              titulo: 'Avisos',
              onAtras: () =>
                  context.canPop() ? context.pop() : context.go(NombresRuta.probador),
              accionDerecha: BotonRedondoIcono(
                icono: 'i-check',
                semanticLabel: 'Marcar leídos',
                onPressed: () {
                  cubit.marcarAvisosLeidos();
                  AvisoFlotante.mostrar(
                    context,
                    'Avisos marcados como leídos',
                  );
                },
              ),
            ),
            GrupoCajaLista(
              padding: const EdgeInsets.fromLTRB(20, 16, 20, 0),
              filas: [
                for (final a in avisos)
                  FilaLista(
                    icono: a.icono,
                    titulo: a.titulo,
                    subtitulo: a.descripcion,
                    tag: a.cuando,
                    puntoNuevo: a.nuevo,
                    fondoDestacadoCobalto: a.nuevo,
                    alinearArriba: true,
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
