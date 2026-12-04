import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:web_socket_channel/web_socket_channel.dart';

import 'api_endpoints.dart';
import 'api_service.dart';

/// Live queue socket. Matches the backend hub in `services/realtime.js`:
///
///   wss://HOST/ws?token=<JWT>
///   -> {"type":"subscribe","doctor_id":12,"date":"2026-12-03"}
///   <- {"event":"token.updated","data":{...}}   (this patient's token)
///   <- {"event":"queue.updated","data":{...}}   (everyone watching that queue)
class QueueSocket {
  QueueSocket._();
  static final QueueSocket instance = QueueSocket._();

  final _events = StreamController<Map<String, dynamic>>.broadcast();
  Stream<Map<String, dynamic>> get events => _events.stream;

  WebSocketChannel? _channel;
  StreamSubscription<dynamic>? _sub;
  Timer? _retry;
  Timer? _ping;
  bool _connecting = false;
  bool _ready = false;
  bool _closedByUser = false;
  int _attempt = 0;
  final Set<String> _rooms = {};
  final Set<String> _patientRooms = {};
  String? _managerRoom;

  bool get isReady => _ready;

  Uri _uri(String jwt) {
    final httpUri = Uri.parse(ApiEndpoints.baseUrl);
    final scheme = httpUri.scheme == 'https' ? 'wss' : 'ws';
    return Uri(
      scheme: scheme,
      host: httpUri.host,
      port: httpUri.hasPort ? httpUri.port : null,
      path: '/ws',
      queryParameters: {'token': jwt},
    );
  }

  Future<void> ensureConnected() async {
    _closedByUser = false;
    if (_ready || _connecting) return;
    _connecting = true;
    try {
      final token = await ApiService.getToken();
      if (token == null || token.isEmpty || _closedByUser) return;
      await _open(token);
    } catch (e) {
      debugPrint('[ws] connect failed: $e');
      _scheduleReconnect();
    } finally {
      _connecting = false;
    }
  }

  Future<void> _open(String jwt) async {
    await _sub?.cancel();
    _sub = null;
    try {
      await _channel?.sink.close();
    } catch (_) {}
    _channel = null;
    _ready = false;

    final channel = WebSocketChannel.connect(_uri(jwt));
    _channel = channel;
    await channel.ready.timeout(const Duration(seconds: 12));
    if (_closedByUser) {
      await channel.sink.close();
      return;
    }
    _attempt = 0;
    _sub = channel.stream.listen(
      _onMessage,
      onError: (Object e) {
        debugPrint('[ws] error: $e');
        _scheduleReconnect();
      },
      onDone: _scheduleReconnect,
    );
    _ping?.cancel();
    _ping = Timer.periodic(const Duration(seconds: 25), (_) {
      _send({'type': 'ping'});
    });
  }

  void _onMessage(dynamic raw) {
    Map<String, dynamic> message;
    try {
      final decoded = jsonDecode(raw.toString());
      if (decoded is! Map) return;
      message = Map<String, dynamic>.from(decoded);
    } catch (_) {
      return;
    }
    if (message['event'] == 'ready') {
      _ready = true;
      for (final room in _rooms) {
        _sendRoom('subscribe', room);
      }
    }
    if (!_events.isClosed) _events.add(message);
  }

  /// Replace the patient-owned doctor/date queues. The manager queue is kept.
  void watchQueues(Iterable<({int doctorId, String date})> rooms) {
    _patientRooms
      ..clear()
      ..addAll(_roomKeys(rooms));
    _pushRooms();
  }

  /// Doctor/date queue open on the manager control screen. Pass null to release it.
  void watchManagerQueue(({int doctorId, String date})? room) {
    final keys = room == null ? const <String>{} : _roomKeys([room]);
    _managerRoom = keys.isEmpty ? null : keys.first;
    _pushRooms();
  }

  Set<String> _roomKeys(Iterable<({int doctorId, String date})> rooms) {
    return {
      for (final room in rooms)
        if (room.doctorId > 0 && room.date.length == 10) '${room.doctorId}|${room.date}',
    };
  }

  void _pushRooms() {
    final next = {..._patientRooms};
    final managerRoom = _managerRoom;
    if (managerRoom != null) next.add(managerRoom);
    final removed = _rooms.difference(next);
    final added = next.difference(_rooms);
    _rooms
      ..clear()
      ..addAll(next);
    if (!_ready) return;
    for (final room in removed) {
      _sendRoom('unsubscribe', room);
    }
    for (final room in added) {
      _sendRoom('subscribe', room);
    }
  }

  void _sendRoom(String type, String room) {
    final parts = room.split('|');
    if (parts.length != 2) return;
    final doctorId = int.tryParse(parts[0]);
    if (doctorId == null) return;
    _send({'type': type, 'doctor_id': doctorId, 'date': parts[1]});
  }

  void _send(Map<String, dynamic> message) {
    final channel = _channel;
    if (channel == null) return;
    try {
      channel.sink.add(jsonEncode(message));
    } catch (e) {
      debugPrint('[ws] send failed: $e');
    }
  }

  void _scheduleReconnect() {
    _ready = false;
    _ping?.cancel();
    if (_closedByUser) return;
    _retry?.cancel();
    final delay = Duration(seconds: (1 << _attempt).clamp(1, 15));
    _attempt = (_attempt + 1).clamp(0, 4);
    _retry = Timer(delay, () {
      if (!_closedByUser) unawaited(ensureConnected());
    });
  }

  Future<void> disconnect() async {
    _closedByUser = true;
    _ready = false;
    _rooms.clear();
    _patientRooms.clear();
    _managerRoom = null;
    _retry?.cancel();
    _ping?.cancel();
    await _sub?.cancel();
    _sub = null;
    try {
      await _channel?.sink.close();
    } catch (_) {}
    _channel = null;
  }
}
