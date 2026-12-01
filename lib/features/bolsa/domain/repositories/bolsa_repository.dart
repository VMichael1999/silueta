import 'package:dartz/dartz.dart';
import 'package:silueta/core/error/failures.dart';
import 'package:silueta/features/bolsa/domain/entities/linea_bolsa.dart';
import 'package:silueta/features/bolsa/domain/entities/pedido.dart';

abstract class BolsaRepository {
  List<LineaBolsa> obtenerLineas();

  Future<Either<Failure, List<LineaBolsa>>> agregarALaBolsa({
    required String prendaId,
    required String talla,
    required int colorIndice,
  });

  Future<Either<Failure, List<LineaBolsa>>> cambiarCantidad({
    required int indiceLinea,
    required int delta,
  });

  Future<Either<Failure, Unit>> vaciarBolsa();

  Future<Either<Failure, TotalesBolsa>> calcularTotales({
    String tipoEnvio = 'std',
  });

  Future<Either<Failure, Pedido>> crearPedido({
    required String direccion,
    required String envioNombre,
    required String tipoEnvioId,
  });

  Future<Either<Failure, List<Pedido>>> obtenerPedidos();

  Future<Either<Failure, Pedido>> seguirPedido(String pedidoId);

  Future<Either<Failure, String>> solicitarDevolucion({
    required String pedidoId,
    required String motivo,
  });
}
