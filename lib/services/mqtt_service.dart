import 'dart:async';
import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:mqtt_client/mqtt_client.dart';
import 'package:mqtt_client/mqtt_server_client.dart';
import '../features/sensor_monitor/data/datasources/sensor_firestore_datasource.dart';
import '../features/sensor_monitor/domain/entities/sensor_reading.dart';

enum AppMqttState { disconnected, connecting, connected, error }

class MqttService extends ChangeNotifier {
  final SensorFirestoreDatasource _sensorDs;
  MqttServerClient? _client;
  AppMqttState _state = AppMqttState.disconnected;
  String? _lastError;

  // Broadcast stream so multiple listeners can subscribe
  final _readingController =
      StreamController<SensorReading>.broadcast();

  Stream<SensorReading> get readingStream => _readingController.stream;
  AppMqttState get connectionState => _state;
  String? get lastError => _lastError;
  bool get isConnected => _state == AppMqttState.connected;

  MqttService(this._sensorDs);

  // ── Connect ───────────────────────────────────────────────────────
  Future<void> connect({
    String broker    = 'broker.hivemq.com',
    int    port      = 1883,
    String clientId  = 'predictx_flutter',
  }) async {
    if (_state == AppMqttState.connected) return;
    _setState(AppMqttState.connecting);

    _client = MqttServerClient.withPort(broker, clientId, port)
      ..logging(on: kDebugMode)
      ..keepAlivePeriod = 30
      ..autoReconnect = true
      ..onConnected    = _onConnected
      ..onDisconnected = _onDisconnected
      ..onAutoReconnect = () => debugPrint('[MQTT] Auto-reconnecting…');

    final connMsg = MqttConnectMessage()
        .withClientIdentifier(clientId)
        .startClean()
        .withWillQos(MqttQos.atLeastOnce);
    _client!.connectionMessage = connMsg;

    try {
      await _client!.connect();
    } catch (e) {
      _lastError = e.toString();
      _setState(AppMqttState.error);
      _client!.disconnect();
      return;
    }

    if (_client!.connectionStatus?.state !=
        MqttConnectionState.connected) {
      _lastError = 'Connection failed: '
          '${_client!.connectionStatus?.returnCode}';
      _setState(AppMqttState.error);
      return;
    }

    // Subscribe to all machine sensor topics
    _subscribeAll();
    _listenMessages();
  }

  // ── Subscribe to wildcard topic ───────────────────────────────────
  void _subscribeAll() {
    // Topic format: machines/{machineId}/sensors
    _client!.subscribe('machines/+/sensors', MqttQos.atLeastOnce);
    debugPrint('[MQTT] Subscribed to machines/+/sensors');
  }

  // ── Subscribe to a specific machine ──────────────────────────────
  void subscribeMachine(String machineId) {
    _client?.subscribe(
        'machines/$machineId/sensors', MqttQos.atLeastOnce);
  }

  // ── Parse incoming messages ───────────────────────────────────────
  void _listenMessages() {
    _client!.updates!.listen((List<MqttReceivedMessage<MqttMessage>> msgs) {
      for (final msg in msgs) {
        final pubMsg = msg.payload as MqttPublishMessage;
        final payload = MqttPublishPayload.bytesToStringAsString(
            pubMsg.payload.message);
        _handlePayload(msg.topic, payload);
      }
    });
  }

  void _handlePayload(String topic, String payload) {
    try {
      final data = jsonDecode(payload) as Map<String, dynamic>;
      final reading = SensorReading(
        id:             '',
        machineId:      data['machineId'] ?? _extractMachineId(topic),
        timestamp:      DateTime.now(),
        temperature:    (data['temperature'] as num?)?.toDouble() ?? 0,
        vibration:      (data['vibration']   as num?)?.toDouble() ?? 0,
        rpm:            (data['rpm']         as num?)?.toDouble() ?? 0,
        operatingHours: (data['operatingHours'] as num?)?.toDouble() ?? 0,
        source:         'mqtt',
      );

      // Push to stream for UI
      _readingController.add(reading);

      // Persist to Firestore
      _sensorDs.write(reading);

      debugPrint('[MQTT] ${reading.machineId}: '
          'T=${reading.temperature}°C '
          'V=${reading.vibration}mm/s '
          'R=${reading.rpm}rpm');
    } catch (e) {
      debugPrint('[MQTT] Parse error: $e | payload: $payload');
    }
  }

  String _extractMachineId(String topic) {
    // 'machines/MCH-001/sensors' → 'MCH-001'
    final parts = topic.split('/');
    return parts.length >= 2 ? parts[1] : 'unknown';
  }

  // ── Publish (for testing / manual commands) ───────────────────────
  void publish(String topic, String message) {
    if (!isConnected) return;
    final builder = MqttClientPayloadBuilder()..addString(message);
    _client!.publishMessage(
        topic, MqttQos.atLeastOnce, builder.payload!);
  }

  // ── Disconnect ────────────────────────────────────────────────────
  void disconnect() {
    _client?.disconnect();
    _setState(AppMqttState.disconnected);
  }

  void _onConnected() {
    debugPrint('[MQTT] Connected');
    _setState(AppMqttState.connected);
  }

  void _onDisconnected() {
    debugPrint('[MQTT] Disconnected');
    _setState(AppMqttState.disconnected);
  }

  void _setState(AppMqttState s) {
    _state = s;
    notifyListeners();
  }

  @override
  void dispose() {
    disconnect();
    _readingController.close();
    super.dispose();
  }
}
