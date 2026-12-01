import 'package:dartz/dartz.dart';
import 'package:silueta/core/database/silueta_store.dart';
import 'package:silueta/core/error/failures.dart';
import 'package:silueta/features/catalogo/domain/entities/prenda.dart';
import 'package:silueta/features/catalogo/domain/repositories/catalogo_repository.dart';
import 'package:silueta/features/modelo/domain/entities/modelo.dart';
import 'package:silueta/features/probador/domain/entities/ranura.dart';

/// Implementación del repositorio de catálogo con estrategia *stale-while-revalidate*:
/// devuelve de inmediato lo que hay en drift/memoria local sin pantallas de carga bloqueantes.
class CatalogoRepositoryImpl implements CatalogoRepository {
  CatalogoRepositoryImpl(this._store);

  final SiluetaStore _store;

  @override
  Future<Either<Failure, List<Prenda>>> obtenerCatalogo({
    String familia = 'todo',
  }) async {
    final lista = _store.catalogoCache;
    if (familia == 'todo' || familia.isEmpty) {
      return Right(List<Prenda>.unmodifiable(lista));
    }
    return Right(
      List<Prenda>.unmodifiable(
        lista.where((p) => p.familia == familia),
      ),
    );
  }

  @override
  Future<Either<Failure, List<Prenda>>> buscarPrendas({
    required String consulta,
    String familia = 'todo',
  }) async {
    final q = consulta.trim().toLowerCase();
    final filtradas = _store.catalogoCache.where((p) {
      final okFamilia = familia == 'todo' || familia.isEmpty || p.familia == familia;
      if (!okFamilia) return false;
      if (q.isEmpty) return true;
      final texto = '${p.nombre} ${p.marca} ${p.descripcion}'.toLowerCase();
      return texto.contains(q);
    }).toList();
    return Right(filtradas);
  }

  @override
  Future<Either<Failure, Prenda>> obtenerPrenda(String id) async {
    for (final p in _store.catalogoCache) {
      if (p.id == id || (id == 'pano' && p.id == 'paño')) {
        return Right(p);
      }
    }
    return Left(ValidationFailure('Prenda "$id" no encontrada en el catálogo'));
  }

  @override
  Future<Either<Failure, String>> sugerirTalla({
    required Prenda prenda,
    required Modelo modelo,
  }) async {
    final ran = ranuraDe[prenda.tipo] ?? Ranura.top;
    String candidata;
    if (ran == Ranura.pies) {
      candidata = modelo.tallaCalzado;
    } else if (ran == Ranura.bottom && prenda.tipo != 'falda') {
      candidata = modelo.tallaAbajo;
    } else {
      candidata = modelo.tallaArriba;
    }

    if (prenda.tallas.contains(candidata) &&
        !prenda.sinStock.contains(candidata)) {
      return Right(candidata);
    }
    return Right(prenda.tallaSugerida);
  }

  @override
  List<String> obtenerFavoritos() =>
      List<String>.unmodifiable(_store.favoritosIds);

  @override
  bool alternarFavorito(String prendaId) {
    if (_store.favoritosIds.contains(prendaId)) {
      _store.favoritosIds.remove(prendaId);
      return false;
    } else {
      _store.favoritosIds.add(prendaId);
      return true;
    }
  }
}
