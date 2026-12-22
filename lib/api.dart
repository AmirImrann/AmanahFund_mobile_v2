import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

import 'config.dart';
import 'organization_login_page.dart';

/// Lets the API helper return to the login page from anywhere.
final navigatorKey = GlobalKey<NavigatorState>();

/// An error with a message that is ready to show to the user.
class ApiException implements Exception {
  final String message;

  const ApiException(this.message);

  @override
  String toString() => message;
}

class UploadFile {
  final String field;
  final String path;
  final String? name;

  const UploadFile(this.field, this.path, {this.name});
}

/// Saved login details.
class Session {
  static const _keys = [
    'token', 'user_id', 'name', 'email', 'role', 'remember_me', //
  ];

  static Future<String?> token() async {
    return (await SharedPreferences.getInstance()).getString('token');
  }

  static Future<void> save(Map<String, dynamic> login, bool remember) async {
    final prefs = await SharedPreferences.getInstance();
    final user = Map<String, dynamic>.from(login['user'] as Map);

    await prefs.setString('token', login['token'].toString());
    await prefs.setBool('remember_me', remember);
    await prefs.setString('name', user['name']?.toString() ?? '');
    await prefs.setString('email', user['email']?.toString() ?? '');
  }

  static Future<void> clear() async {
    final prefs = await SharedPreferences.getInstance();

    for (final key in _keys) {
      await prefs.remove(key);
    }
  }
}

/// Every request to Laravel goes through here, so the login token, time
/// limits and error messages work the same way on every page.
class Api {
  static Future<Map<String, dynamic>> get(String path) {
    return _run(path, (uri, headers) => http.get(uri, headers: headers));
  }

  static Future<Map<String, dynamic>> send(
    String method,
    String path, {
    Map<String, dynamic> body = const {},
    bool signedIn = true,
    int seconds = 30,
  }) {
    return _run(path, signedIn: signedIn, seconds: seconds, (
      uri,
      headers,
    ) async {
      final request = http.Request(method, uri)
        ..headers.addAll({...headers, 'Content-Type': 'application/json'})
        ..body = jsonEncode(body);

      return http.Response.fromStream(await request.send());
    });
  }

  static Future<Map<String, dynamic>> upload(
    String path, {
    Map<String, String> fields = const {},
    List<UploadFile> files = const [],
  }) {
    return _run(path, seconds: 120, (uri, headers) async {
      final request = http.MultipartRequest('POST', uri)
        ..headers.addAll(headers)
        ..fields.addAll(fields);

      for (final file in files) {
        request.files.add(
          await http.MultipartFile.fromPath(
            file.field,
            file.path,
            filename: file.name,
          ),
        );
      }

      return http.Response.fromStream(await request.send());
    });
  }

  static Future<void> logout() async {
    try {
      await send('POST', '/logout', seconds: 5);
    } on ApiException {
      // Still sign out on this phone if the server cannot be reached.
    }

    await _returnToLogin();
  }

  static Future<Map<String, dynamic>> _run(
    String path,
    Future<http.Response> Function(Uri uri, Map<String, String> headers) call, {
    bool signedIn = true,
    int seconds = 30,
  }) async {
    final headers = {'Accept': 'application/json'};

    if (signedIn) {
      headers['Authorization'] = 'Bearer ${await Session.token() ?? ''}';
    }

    final http.Response response;

    try {
      response = await call(
        Uri.parse('$apiBaseUrl/api$path'),
        headers,
      ).timeout(Duration(seconds: seconds));
    } on TimeoutException {
      throw const ApiException('The server took too long. Please try again.');
    } on FileSystemException {
      throw const ApiException('A file could not be read. Select it again.');
    } catch (_) {
      throw const ApiException(
        'Cannot reach the server. Check your connection and try again.',
      );
    }

    Map<String, dynamic> data;

    try {
      data = Map<String, dynamic>.from(jsonDecode(response.body) as Map);
    } catch (_) {
      data = {};
    }

    if (response.statusCode >= 200 && response.statusCode < 300) return data;

    if (response.statusCode == 401 && signedIn) {
      await _returnToLogin();
      throw const ApiException('Your session has ended. Please log in again.');
    }

    if (response.statusCode == 413) {
      throw const ApiException('The files are too large for the server.');
    }

    throw ApiException(_errorMessage(data, response.statusCode));
  }

  static String _errorMessage(Map<String, dynamic> data, int status) {
    final errors = data['errors'];

    if (errors is Map && errors.isNotEmpty) {
      final first = errors.values.first;
      if (first is List && first.isNotEmpty) return first.first.toString();
    }

    if (status >= 500) return 'The server had a problem. Please try again.';

    return data['message']?.toString() ?? 'Something went wrong ($status).';
  }

  static Future<void> _returnToLogin() async {
    await Session.clear();

    navigatorKey.currentState?.pushAndRemoveUntil(
      MaterialPageRoute(builder: (_) => const OrganizationLoginPage()),
      (route) => false,
    );
  }
}

/// Reads a list of records from an API response.
List<Map<String, dynamic>> readList(Map<String, dynamic> response) {
  return [
    for (final item in (response['data'] as List? ?? []))
      Map<String, dynamic>.from(item as Map),
  ];
}
