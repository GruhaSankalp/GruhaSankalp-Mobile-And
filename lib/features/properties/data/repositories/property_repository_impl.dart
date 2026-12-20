import '../../domain/entities/property_entity.dart';
import '../../domain/repositories/property_repository.dart';
import '../datasources/property_remote_datasource.dart';

class PropertyRepositoryImpl implements PropertyRepository {
  final PropertyRemoteDataSource _remoteDataSource;

  PropertyRepositoryImpl({required PropertyRemoteDataSource remoteDataSource})
      : _remoteDataSource = remoteDataSource;

  @override
  Future<PropertySearchPage> searchProperties({
    PropertyFilterCriteria? filter,
  }) {
    return _remoteDataSource.searchProperties(filter: filter);
  }

  @override
  Future<List<PropertyEntity>> getProperties({
    PropertyFilterCriteria? filter,
  }) async {
    return await _remoteDataSource.getProperties(filter: filter);
  }

  @override
  Future<PropertyEntity> getPropertyById(String id) async {
    return await _remoteDataSource.getPropertyById(id);
  }

  @override
  Future<List<PropertyEntity>> getSimilarProperties(
    String id, {
    int limit = 4,
  }) async {
    return await _remoteDataSource.getSimilarProperties(id, limit: limit);
  }

  @override
  Future<({String phone, String email})?> getOwnerContact(String id) async {
    return await _remoteDataSource.getOwnerContact(id);
  }

  @override
  Future<PropertyEntity> createProperty(Map<String, dynamic> payload) async {
    return await _remoteDataSource.createProperty(payload);
  }

  @override
  Future<void> updateProperty(String id, Map<String, dynamic> payload) async {
    await _remoteDataSource.updateProperty(id, payload);
  }

  @override
  Future<void> deleteProperty(String id) async {
    await _remoteDataSource.deleteProperty(id);
  }

  @override
  Future<List<PropertyEntity>> getTrendingCorridorProperties(
    String corridor,
  ) async {
    return await _remoteDataSource.getProperties(
      filter: PropertyFilterCriteria(
        locality: corridor == 'All' ? null : corridor,
      ),
    );
  }
}
