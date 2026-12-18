import 'package:dio/dio.dart';
import '../domain/contact.dart';

class ApiService {
  ApiService() : _dio = Dio(BaseOptions(
    baseUrl: 'https://dummyjson.com',
    connectTimeout: const Duration(seconds: 10),
    receiveTimeout: const Duration(seconds: 10),
  ));
  final Dio _dio;

  Future<List<Contact>> fetchUsers({int limit = 20, int skip = 0, String? search}) async {
    final path = (search != null && search.trim().isNotEmpty) ? '/users/search' : '/users';
    final response = await _dio.get(path, queryParameters: {
      'limit': limit, 'skip': skip, if (search != null && search.trim().isNotEmpty) 'q': search.trim(),
    });
    final users = (response.data['users'] as List<dynamic>? ?? []);
    return users.map((raw) {
      final m = raw as Map<String, dynamic>;
      return Contact(id: 'remote-${m['id']}', remoteId: m['id'] as int?,
        firstName: m['firstName']?.toString() ?? '', lastName: m['lastName']?.toString() ?? '',
        email: m['email']?.toString() ?? '', phone: m['phone']?.toString() ?? '',
        image: m['image']?.toString() ?? '');
    }).toList();
  }

  Future<void> create(Contact c) async => _dio.post('/users/add', data: _payload(c));
  Future<void> update(Contact c) async => _dio.put('/users/${c.remoteId ?? 0}', data: _payload(c));
  Future<void> deleteById(int? remoteId) async { if (remoteId != null) await _dio.delete('/users/$remoteId'); }

  Map<String, dynamic> _payload(Contact c) => {
    'firstName': c.firstName, 'lastName': c.lastName, 'email': c.email, 'phone': c.phone,
  };
}
