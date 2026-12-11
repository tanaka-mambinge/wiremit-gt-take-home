import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;

typedef Json = Map<String, dynamic>;
typedef Money = ({String amount, String fee, String total});

Money _money(Json json) => (
  amount: json['amount'] as String,
  fee: json['fee'] as String,
  total: json['total'] as String,
);

class Person {
  Person.fromJson(Json json)
    : id = json['id'] as int,
      fullName = json['fullName'] as String,
      phone = json['phone'] as String,
      pinned = json['pinned'] as bool? ?? false;

  final int id;
  final String fullName;
  final String phone;
  final bool pinned;
}

class Transfer {
  Transfer.fromJson(Json json)
    : id = json['id'] as int,
      recipientId = json['recipientId'] as int,
      money = _money(json),
      status = json['status'] as String,
      createdAt = DateTime.parse(json['createdAt'] as String);

  final int id;
  final int recipientId;
  final Money money;
  final String status;
  final DateTime createdAt;
}

class Limits {
  Limits.fromJson(Json json)
    : currency = json['currency'] as String,
      minimum = json['minimumAmount'] as String,
      maximum = json['maximumAmount'] as String;

  final String currency;
  final String minimum;
  final String maximum;
}

class ApiError implements Exception {
  const ApiError(this.message, {this.fields = const {}});

  factory ApiError.fromDetail(Object? detail) {
    if (detail is String) return ApiError(detail);
    if (detail is Map<String, dynamic>) {
      return ApiError(
        'Check the details and try again.',
        fields: {
          for (final entry in detail.entries)
            if (entry.value is List)
              entry.key: (entry.value as List).whereType<String>().join('\n'),
        },
      );
    }
    return const ApiError('Something went wrong. Try again.');
  }

  final String message;
  final Map<String, String> fields;

  String? field(String name) => fields[name];

  String? otherThan([Set<String> shown = const {}]) {
    if (fields.isEmpty) return message;
    final remaining = fields.entries.where((e) => !shown.contains(e.key));
    return remaining.isEmpty ? null : remaining.map((e) => e.value).join('\n');
  }
}

class TransfersApi {
  TransfersApi(this._client);

  final http.Client _client;

  static const _address = String.fromEnvironment(
    'API_URL',
    defaultValue: 'http://10.0.2.2:8000',
  );

  Future<Object?> _request(
    String method,
    String path, {
    Map<String, String>? query,
    Json? body,
  }) async {
    final base = Uri.parse(_address);
    if (base.scheme != 'https' && !(kDebugMode && base.scheme == 'http')) {
      throw const ApiError("Can't connect to Wiremit securely.");
    }
    final uri = base.replace(
      path: '${base.path.replaceFirst(RegExp(r'/+$'), '')}$path',
      queryParameters: query,
    );
    final request = http.Request(method, uri)..followRedirects = false;
    if (body != null) {
      request.headers['Content-Type'] = 'application/json';
      request.body = jsonEncode(body);
    }

    late final http.Response response;
    try {
      response = await _client
          .send(request)
          .then(http.Response.fromStream)
          .timeout(const Duration(seconds: 15));
    } on Exception {
      throw const ApiError("Couldn't connect. Try again.");
    }

    Object? data;
    try {
      data = jsonDecode(utf8.decode(response.bodyBytes));
    } on FormatException {
      throw const ApiError("Couldn't read the reply. Try again.");
    }
    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw ApiError.fromDetail(data is Json ? data['detail'] : null);
    }
    return data;
  }

  Future<List<Person>> customers() => _people('/customers');

  String _recipients(int customerId) => '/customers/$customerId/recipients';

  Future<List<Person>> recipients(int customerId) =>
      _people(_recipients(customerId));

  Future<List<Person>> _people(String path) async {
    final rows = await _request('GET', path) as List;
    return rows.cast<Json>().map(Person.fromJson).toList();
  }

  Future<Person> addRecipient(
    int customerId,
    String fullName,
    String phone,
  ) async {
    final json =
        await _request(
              'POST',
              _recipients(customerId),
              body: {'fullName': fullName, 'phone': phone},
            )
            as Json;
    return Person.fromJson(json);
  }

  Future<Person> updateRecipient(
    int customerId,
    int recipientId,
    Json changes,
  ) async {
    final json =
        await _request(
              'PATCH',
              '${_recipients(customerId)}/$recipientId',
              body: changes,
            )
            as Json;
    return Person.fromJson(json);
  }

  Future<Limits> limits() async =>
      Limits.fromJson(await _request('GET', '/transfer-limits') as Json);

  Future<Money> quote(String amount) async => _money(
    await _request('POST', '/transfers/quote', body: {'amount': amount})
        as Json,
  );

  Future<List<Transfer>> transfers(int customerId, {String? status}) async {
    final rows =
        await _request(
              'GET',
              '/customers/$customerId/transfers',
              query: status == null ? null : {'status': status},
            )
            as List;
    return rows.cast<Json>().map(Transfer.fromJson).toList();
  }

  Future<Transfer> transfer(int id) async =>
      Transfer.fromJson(await _request('GET', '/transfers/$id') as Json);

  Future<Transfer> send(int customerId, int recipientId, String amount) async {
    final json =
        await _request(
              'POST',
              '/transfers',
              body: {
                'customerId': customerId,
                'recipientId': recipientId,
                'amount': amount,
              },
            )
            as Json;
    return Transfer.fromJson(json);
  }

  Future<Transfer> cancel(int id) async => Transfer.fromJson(
    await _request('PATCH', '/transfers/$id/cancel') as Json,
  );
}
