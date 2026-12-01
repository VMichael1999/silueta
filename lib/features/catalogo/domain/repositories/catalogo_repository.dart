import 'package:dartz/dartz.dart';
import 'package:silueta/core/error/failures.dart';
import 'package:silueta/features/catalogo/domain/entities/prenda.dart';
import 'package:silueta/features/modelo/domain/entities/modelo.dart';

abstract class CatalogoRepository {
  Future<Either<Failure, List<Prenda>>> obtenerCatalogo({String familia = 'todo'});

  Future<Either<Failure, List<Prenda>>> buscarPrendas({
    required String consulta,
    String familia = 'todo',
  });

  Future<Either<Failure, Prenda>> obtenerPrenda(String id);

  Future<Either<Failure, String>> sugerirTalla({
    required Prenda prenda,
    required Modelo modelo,
  });

  List<String> obtenerFavoritos();
  bool alternarFavorito(String prendaId);
}
