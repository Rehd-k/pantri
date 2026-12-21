import 'package:dio/dio.dart';

import '../../../core/network/dio_client.dart';
import '../domain/auth_response.dart';
import '../domain/auth_user.dart';
import '../domain/login_request.dart';
import '../domain/register_employee_request.dart';
import '../domain/register_logistics_request.dart';
import '../domain/register_supplier_request.dart';
import 'social_sign_in_service.dart';

class AuthApi {
  AuthApi(this._dio);

  final Dio _dio;

  Future<AuthResponse> login(LoginRequest request) async {
    try {
      final response = await _dio.post<Map<String, dynamic>>(
        '/auth/login',
        data: request.toJson(),
      );
      return AuthResponse.fromJson(response.data!);
    } on DioException catch (e) {
      throw mapDioError(e);
    }
  }

  Future<AuthResponse> registerEmployee(RegisterEmployeeRequest request) async {
    try {
      final response = await _dio.post<Map<String, dynamic>>(
        '/auth/register/employee',
        data: request.toJson(),
      );
      return AuthResponse.fromJson(response.data!);
    } on DioException catch (e) {
      throw mapDioError(e);
    }
  }

  Future<AuthResponse> registerSupplier(RegisterSupplierRequest request) async {
    try {
      final response = await _dio.post<Map<String, dynamic>>(
        '/auth/register/supplier',
        data: request.toJson(),
      );
      return AuthResponse.fromJson(response.data!);
    } on DioException catch (e) {
      throw mapDioError(e);
    }
  }

  Future<AuthResponse> registerLogistics(
    RegisterLogisticsRequest request,
  ) async {
    try {
      final response = await _dio.post<Map<String, dynamic>>(
        '/auth/register/logistics',
        data: request.toJson(),
      );
      return AuthResponse.fromJson(response.data!);
    } on DioException catch (e) {
      throw mapDioError(e);
    }
  }

  Future<AuthResponse> socialLogin(SocialCredential credential) async {
    try {
      final response = await _dio.post<Map<String, dynamic>>(
        '/auth/social',
        data: {
          'provider': credential.provider.apiValue,
          'idToken': credential.idToken,
          if (credential.firstName?.isNotEmpty == true)
            'firstName': credential.firstName,
          if (credential.lastName?.isNotEmpty == true)
            'lastName': credential.lastName,
        },
      );
      return AuthResponse.fromJson(response.data!);
    } on DioException catch (e) {
      throw mapDioError(e);
    }
  }

  Future<AuthUser> linkEmployer({
    required String inviteCode,
    String? phone,
  }) async {
    try {
      final response = await _dio.post<Map<String, dynamic>>(
        '/employees/me/link-employer',
        data: {
          'inviteCode': inviteCode,
          if (phone != null && phone.isNotEmpty) 'phone': phone,
        },
      );
      return AuthUser.fromJson(response.data!);
    } on DioException catch (e) {
      throw mapDioError(e);
    }
  }

  Future<void> deleteAccount() async {
    try {
      await _dio.delete<void>('/auth/me');
    } on DioException catch (e) {
      throw mapDioError(e);
    }
  }

  Future<AuthUser> me() async {
    try {
      final response = await _dio.get<Map<String, dynamic>>('/auth/me');
      return AuthUser.fromJson(response.data!);
    } on DioException catch (e) {
      throw mapDioError(e);
    }
  }
}
