import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;

import 'cached_request.dart';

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

  String get firstName => fullName.trim().split(RegExp(r'\s+')).first;
  String get surname => fullName.trim().substring(firstName.length).trimLeft();

  String get displayPhone {
    final parts = RegExp(
      r'^(\+263|\+27)(\d{2})(\d{3})(\d{4})$',
    ).firstMatch(phone);
    return parts == null ? phone : parts.groups([1, 2, 3, 4]).join(' ');
  }
}

class Transfer {
  Transfer.fromJson(Json json)
    : id = json['id'] as int,
      recipientId = json['recipientId'] as int,
      money = _money(json),
      status = json['status'] as String,
      createdAt = DateTime.parse(json['createdAt'] as String),
      statusChangedAt = DateTime.tryParse(
        json['statusChangedAt'] as String? ?? '',
      );

  final int id;
  final int recipientId;
  final Money money;
  final String status;
  final DateTime createdAt;
  final DateTime? statusChangedAt; // null while pending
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

  String get displayMessage =>
      fields.isEmpty ? message : fields.values.join('\n');
}

class TransfersApi {
  TransfersApi(this._client);

  final http.Client _client;

  static const _address = String.fromEnvironment(
    'API_URL',
    defaultValue: 'http://10.0.2.2:8000',
  );

  Future<Object?> _request(String method, String path, {Json? body}) async {
    final base = Uri.parse(_address);
    if (base.scheme != 'https' && !(kDebugMode && base.scheme == 'http')) {
      throw const ApiError("Can't connect to Wiremit securely.");
    }
    final uri = base.replace(
      path: '${base.path.replaceFirst(RegExp(r'/+$'), '')}$path',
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

  late final customers = CachedRequest(() => _people('/customers'));

  final _recipients = <int, CachedRequest<List<Person>>>{};
  final _transfers = <int, CachedRequest<List<Transfer>>>{};
  final _details = <(int, int), CachedRequest<Transfer>>{};

  CachedRequest<List<Person>> recipients(int customerId) =>
      _recipients.putIfAbsent(
        customerId,
        () => CachedRequest(() => _people('/customers/$customerId/recipients')),
      );

  Future<List<Person>> _people(String path) async {
    final rows = await _request('GET', path) as List;
    return rows.cast<Json>().map(Person.fromJson).toList();
  }

  late final limits = CachedRequest(
    () async =>
        Limits.fromJson(await _request('GET', '/transfer-limits') as Json),
  );

  Future<Money> quote(String amount) async => _money(
    await _request('POST', '/transfers/quote', body: {'amount': amount})
        as Json,
  );

  CachedRequest<List<Transfer>> transfers(int customerId) =>
      _transfers.putIfAbsent(
        customerId,
        () => CachedRequest(() => _loadTransfers(customerId)),
      );

  Future<List<Transfer>> _loadTransfers(int customerId) async {
    final rows =
        await _request('GET', '/customers/$customerId/transfers') as List;
    return rows.cast<Json>().map(Transfer.fromJson).toList();
  }

  CachedRequest<Transfer> transfer(int customerId, int id) =>
      _details.putIfAbsent(
        (customerId, id),
        () => CachedRequest(() async {
          final json = await _request('GET', '/transfers/$id') as Json;
          if (json['customerId'] != customerId) {
            throw const ApiError('Transfer not found.');
          }
          return Transfer.fromJson(json);
        }),
      );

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
    final transfer = Transfer.fromJson(json);
    _revalidateTransfers(customerId, transfer.id, transfer);
    return transfer;
  }

  Future<void> cancel(int customerId, int id) async {
    Transfer? updated;
    try {
      final json = await _request('PATCH', '/transfers/$id/cancel') as Json;
      updated = Transfer.fromJson(json);
    } finally {
      _revalidateTransfers(customerId, id, updated);
    }
  }

  void _revalidateTransfers(int customerId, int id, Transfer? updated) {
    final list = transfers(customerId);
    final current = list.data;
    List<Transfer>? updatedList;
    if (current != null && updated != null) {
      updatedList = [
        if (!current.any((item) => item.id == id)) updated,
        for (final item in current)
          if (item.id == id) updated else item,
      ];
    }
    list.revalidateAfterWrite(updatedList);
    transfer(customerId, id).revalidateAfterWrite(updated);
  }
}

int? centsOf(String text) {
  if (!RegExp(r'^(?:[0-9]+(?:\.[0-9]{0,2})?|\.[0-9]{1,2})$').hasMatch(text)) {
    return null;
  }
  final parts = text.split('.');
  final fraction = parts.length == 2 ? parts.last : '';
  return int.tryParse('${parts.first}${fraction.padRight(2, '0')}');
}

String decimalAmount(int cents) =>
    '${cents ~/ 100}.${(cents % 100).toString().padLeft(2, '0')}';

String dollars(int cents) {
  final parts = decimalAmount(cents).split('.');
  final grouped = parts.first.replaceAllMapped(
    RegExp(r'\d(?=(\d{3})+$)'),
    (match) => '${match[0]},',
  );
  return '\$$grouped.${parts.last}';
}

String moneyText(String amount) => dollars(centsOf(amount)!);
