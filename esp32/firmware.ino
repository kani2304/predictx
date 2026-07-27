/**
 * PredictX ESP32 Firmware v1.0
 * Reads Temperature (DHT22), Vibration (ADXL345), RPM (Hall effect)
 * Publishes to MQTT topic: machines/{MACHINE_ID}/sensors
 *
 * Hardware:
 *   DHT22  → GPIO 4
 *   ADXL345 → I2C (SDA 21, SCL 22)
 *   Hall sensor → GPIO 34 (interrupt)
 *
 * Libraries:
 *   DHT sensor library by Adafruit
 *   Adafruit ADXL345 library
 *   PubSubClient by Nick O'Leary
 *   ArduinoJson by Benoit Blanchon
 */

#include <WiFi.h>
#include <PubSubClient.h>
#include <ArduinoJson.h>
#include <DHT.h>
#include <Wire.h>
#include <Adafruit_Sensor.h>
#include <Adafruit_ADXL345_U.h>
#include <time.h>

// ── Config ────────────────────────────────────────────────────────────
#define MACHINE_ID        "MCH-001"
#define WIFI_SSID         "YourWiFiSSID"
#define WIFI_PASSWORD     "YourWiFiPassword"
#define MQTT_BROKER       "broker.hivemq.com"
#define MQTT_PORT         1883
#define MQTT_CLIENT_ID    "esp32_" MACHINE_ID
#define PUBLISH_INTERVAL  5000    // ms

#define DHT_PIN           4
#define DHT_TYPE          DHT22
#define HALL_PIN          34

// ── Globals ───────────────────────────────────────────────────────────
WiFiClient        wifiClient;
PubSubClient      mqttClient(wifiClient);
DHT               dht(DHT_PIN, DHT_TYPE);
Adafruit_ADXL345_Unified adxl(12345);

volatile uint32_t _pulseCount    = 0;
uint32_t          _lastRpmCalc   = 0;
float             _rpm           = 0;
float             _operatingHours = 0;
uint32_t          _startTime     = 0;

char topic[64];

// ── ISR for hall effect sensor ────────────────────────────────────────
void IRAM_ATTR onHallPulse() { _pulseCount++; }

// ── WiFi ──────────────────────────────────────────────────────────────
void connectWifi() {
  Serial.printf("[WiFi] Connecting to %s", WIFI_SSID);
  WiFi.begin(WIFI_SSID, WIFI_PASSWORD);
  while (WiFi.status() != WL_CONNECTED) {
    delay(500);
    Serial.print(".");
  }
  Serial.printf("\n[WiFi] Connected: %s\n", WiFi.localIP().toString().c_str());
}

// ── MQTT ──────────────────────────────────────────────────────────────
void connectMqtt() {
  while (!mqttClient.connected()) {
    Serial.printf("[MQTT] Connecting to %s…\n", MQTT_BROKER);
    if (mqttClient.connect(MQTT_CLIENT_ID)) {
      Serial.println("[MQTT] Connected");
    } else {
      Serial.printf("[MQTT] Failed (rc=%d), retrying in 5s\n", mqttClient.state());
      delay(5000);
    }
  }
}

// ── Read vibration (RMS of X/Y/Z) ────────────────────────────────────
float readVibration() {
  sensors_event_t event;
  adxl.getEvent(&event);
  float x = event.acceleration.x;
  float y = event.acceleration.y;
  float z = event.acceleration.z - 9.81f;  // remove gravity
  return sqrt(x*x + y*y + z*z) * 10.0f;   // convert to mm/s approx
}

// ── Calculate RPM ─────────────────────────────────────────────────────
float calculateRpm() {
  uint32_t now      = millis();
  uint32_t elapsed  = now - _lastRpmCalc;
  if (elapsed < 500) return _rpm;           // don't update too often

  noInterrupts();
  uint32_t pulses = _pulseCount;
  _pulseCount     = 0;
  interrupts();

  _rpm        = (pulses / (float)elapsed) * 60000.0f;  // 1 pulse per revolution
  _lastRpmCalc = now;
  return _rpm;
}

// ── Setup ─────────────────────────────────────────────────────────────
void setup() {
  Serial.begin(115200);
  Serial.println("\n[PredictX] ESP32 Firmware v1.0 starting…");

  snprintf(topic, sizeof(topic), "machines/%s/sensors", MACHINE_ID);

  dht.begin();

  if (!adxl.begin()) {
    Serial.println("[ADXL345] Not found — check wiring!");
  } else {
    adxl.setRange(ADXL345_RANGE_4_G);
    Serial.println("[ADXL345] Ready");
  }

  pinMode(HALL_PIN, INPUT_PULLUP);
  attachInterrupt(digitalPinToInterrupt(HALL_PIN), onHallPulse, RISING);

  connectWifi();

  mqttClient.setServer(MQTT_BROKER, MQTT_PORT);
  mqttClient.setKeepAlive(30);
  connectMqtt();

  _startTime   = millis();
  _lastRpmCalc = millis();

  Serial.printf("[PredictX] Publishing to: %s every %dms\n", topic, PUBLISH_INTERVAL);
}

// ── Loop ──────────────────────────────────────────────────────────────
void loop() {
  if (WiFi.status() != WL_CONNECTED) connectWifi();
  if (!mqttClient.connected()) connectMqtt();
  mqttClient.loop();

  static uint32_t lastPublish = 0;
  uint32_t        now         = millis();

  if (now - lastPublish >= PUBLISH_INTERVAL) {
    lastPublish = now;

    float temperature = dht.readTemperature();
    float humidity    = dht.readHumidity();
    float vibration   = readVibration();
    float rpm         = calculateRpm();
    _operatingHours   = (now - _startTime) / 3600000.0f;

    // Validate DHT reading
    if (isnan(temperature)) {
      Serial.println("[DHT] Read failed, skipping");
      return;
    }

    // Build JSON payload
    StaticJsonDocument<256> doc;
    doc["machineId"]      = MACHINE_ID;
    doc["temperature"]    = round(temperature * 10) / 10.0f;
    doc["vibration"]      = round(vibration * 100) / 100.0f;
    doc["rpm"]            = round(rpm);
    doc["operatingHours"] = round(_operatingHours * 10) / 10.0f;
    doc["humidity"]       = round(humidity * 10) / 10.0f;
    doc["firmware"]       = "1.0.0";

    char payload[256];
    serializeJson(doc, payload);

    bool ok = mqttClient.publish(topic, payload, /*retained=*/true);
    Serial.printf("[MQTT] %s → T:%.1f°C V:%.2fmm/s R:%.0frpm [%s]\n",
      MACHINE_ID, temperature, vibration, rpm, ok ? "OK" : "FAIL");
  }
}
