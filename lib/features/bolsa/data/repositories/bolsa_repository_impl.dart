import 'package:dartz/dartz.dart';
import 'package:silueta/core/database/silueta_store.dart';
import 'package:silueta/core/error/failures.dart';
import 'package:silueta/features/bolsa/domain/entities/linea_bolsa.dart';
import 'package:silueta/features/bolsa/domain/entities/pedido.dart';
import 'package:silueta/features/bolsa/domain/repositories/bolsa_repository.dart';

class BolsaRepositoryImpl implements BolsaRepository {
  BolsaRepositoryImpl(this._store);

  final SiluetaStore _store;

  static const double costoEnvioEstandar = 9.0;
  static const double costoEnvioExpres = 22.0;
  static const double umbralEnvioGratis = 150.0;

  @override
  List<LineaBolsa> obtenerLineas() =>
      List<LineaBolsa>.unmodifiable(_store.bolsa);

  double _precioDe(String prendaId) {
    for (final p in _store.catalogoCache) {
      if (p.id == prendaId) return p.precio;
    }
    return 0;
  }

  @override
  Future<Either<Failure, List<LineaBolsa>>> agregarALaBolsa({
    required String prendaId,
    required String talla,
    required int colorIndice,
  }) async {
    final idx = _store.bolsa.indexWhere(
      (x) =>
          x.prendaId == prendaId &&
          x.talla == talla &&
          x.colorIndice == colorIndice,
    );
    if (idx >= 0) {
      final actual = _store.bolsa[idx];
      _store.bolsa[idx] = actual.copyWith(cantidad: actual.cantidad + 1);
    } else {
      _store.bolsa.add(
        LineaBolsa(
          prendaId: prendaId,
          talla: talla,
          colorIndice: colorIndice,
          cantidad: 1,
        ),
      );
    }
    return Right(List<LineaBolsa>.unmodifiable(_store.bolsa));
  }

  @override
  Future<Either<Failure, List<LineaBolsa>>> cambiarCantidad({
    required int indiceLinea,
    required int delta,
  }) async {
    if (indiceLinea < 0 || indiceLinea >= _store.bolsa.length) {
      return const Left(ValidationFailure('Línea de bolsa fuera de rango'));
    }
    final actual = _store.bolsa[indiceLinea];
    final nuevaCantidad = actual.cantidad + delta;
    if (nuevaCantidad <= 0) {
      _store.bolsa.removeAt(indiceLinea);
    } else {
      _store.bolsa[indiceLinea] = actual.copyWith(cantidad: nuevaCantidad);
    }
    return Right(List<LineaBolsa>.unmodifiable(_store.bolsa));
  }

  @override
  Future<Either<Failure, Unit>> vaciarBolsa() async {
    _store.bolsa.clear();
    return const Right(unit);
  }

  @override
  Future<Either<Failure, TotalesBolsa>> calcularTotales({
    String tipoEnvio = 'std',
  }) async {
    var subtotal = 0.0;
    var cantidadItems = 0;
    for (final linea in _store.bolsa) {
      subtotal += _precioDe(linea.prendaId) * linea.cantidad;
      cantidadItems += linea.cantidad;
    }
    final bool envioGratis =
        subtotal >= umbralEnvioGratis && tipoEnvio == 'std';
    final double costoEnvio = _store.bolsa.isEmpty
        ? 0.0
        : (envioGratis
            ? 0.0
            : (tipoEnvio == 'exp' ? costoEnvioExpres : costoEnvioEstandar));

    return Right(
      TotalesBolsa(
        cantidadItems: cantidadItems,
        subtotal: subtotal,
        costoEnvio: costoEnvio,
        total: subtotal + costoEnvio,
        envioGratis: envioGratis,
      ),
    );
  }

  @override
  Future<Either<Failure, Pedido>> crearPedido({
    required String direccion,
    required String envioNombre,
    required String tipoEnvioId,
  }) async {
    if (_store.bolsa.isEmpty) {
      return const Left(ValidationFailure('La bolsa está vacía'));
    }
    final totalesEither = await calcularTotales(tipoEnvio: tipoEnvioId);
    final totales = totalesEither.getOrElse(
      () => const TotalesBolsa(
        cantidadItems: 0,
        subtotal: 0,
        costoEnvio: 0,
        total: 0,
        envioGratis: false,
      ),
    );
    final id = 'SL-${7420 + _store.pedidos.length * 9}';
    final nuevo = Pedido(
      id: id,
      lineas: List<LineaBolsa>.unmodifiable(_store.bolsa),
      total: totales.total,
      etapa: 0,
      direccion: direccion,
      envio: envioNombre,
      fecha: DateTime(2026, 11, 26),
      fechaEtiqueta: '26 nov 2026',
    );
    _store.pedidoReciente = nuevo;
    _store.pedidos.insert(0, nuevo);
    _store.bolsa.clear();
    return Right(nuevo);
  }

  @override
  Future<Either<Failure, List<Pedido>>> obtenerPedidos() async {
    if (_store.pedidos.isEmpty) {
      _store.pedidos.add(Pedido.demoEntregado());
    }
    return Right(List<Pedido>.unmodifiable(_store.pedidos));
  }

  @override
  Future<Either<Failure, Pedido>> seguirPedido(String pedidoId) async {
    for (final p in _store.pedidos) {
      if (p.id == pedidoId) {
        _store.pedidoReciente = p;
        return Right(p);
      }
    }
    if (_store.pedidoReciente != null) {
      return Right(_store.pedidoReciente!);
    }
    if (_store.pedidos.isNotEmpty) {
      return Right(_store.pedidos.first);
    }
    return Right(Pedido.demoEntregado());
  }

  @override
  Future<Either<Failure, String>> solicitarDevolucion({
    required String pedidoId,
    required String motivo,
  }) async {
    if (motivo.trim().isEmpty) {
      return const Left(ValidationFailure('Indica qué cambio o devolución deseas'));
    }
    return Right('Solicitud de "$motivo" registrada para el pedido $pedidoId');
  }
}
