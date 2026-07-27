# PredictX 🔧⚡

**AI + AR Based Predictive Maintenance System for Mechanical Equipment**

A mobile application built with Flutter that combines Artificial Intelligence and Augmented Reality to deliver next-generation predictive maintenance for industrial environments.

---

## 📱 Features

- 🔍 **QR Code Machine Identification** — Scan any machine's QR code for instant identification
- 🤖 **AR 3D Visualization** — Rotating 3D models overlaid on live camera feed
- 🏷️ **Part Annotations** — Floating labels pointing to key machine components
- 📊 **Real-Time Sensor Monitoring** — Temperature, Vibration, RPM, Operating Hours
- 🧠 **AI Health Scoring** — 0–100% machine health score with failure prediction
- 🔔 **Push Notifications** — Critical alerts via Firebase Cloud Messaging
- 📝 **Defect Reporting** — Digital field reports with photo capture
- 📄 **PDF Report Export** — Professional maintenance reports
- 🎙️ **AI Voice Copilot** — Hands-free voice commands

---

## 🏭 Supported Machine Types

| Machine | 3D Model | Part Labels |
|---------|----------|-------------|
| Motor | motor.glb | Rotor, Stator, Bearing |
| Pump | pump.glb | Impeller, Casing, Shaft Seal |
| Compressor | compressor.glb | Piston, Cylinder, Crankshaft |
| Conveyor | conveyor.glb | Drive Roller, Belt, Idler Roller |
| Generator | generator.glb | Alternator, Fuel System, Controls |
| Lathe | lathe.glb | Headstock, Tailstock, Tool Rest |
| Milling | milling.glb | Spindle, Work Table, Cutter |
| Drilling | drilling.glb | Chuck, Column, Base Plate |

---

## 🛠️ Tech Stack

- **Frontend:** Flutter 3.16+ (Dart 3.2+)
- **State Management:** Flutter Riverpod 2.x
- **Navigation:** GoRouter
- **Backend:** Firebase (Firestore, Auth, Cloud Messaging)
- **IoT:** MQTT Client
- **3D Rendering:** model_viewer_plus (GLB format)
- **QR Scanning:** mobile_scanner
- **Charts:** fl_chart

---

## 🚀 Getting Started

### Prerequisites
- Flutter SDK 3.16+
- Android Studio / VS Code
- Firebase project with Firestore, Auth, and Messaging enabled

### Setup

1. **Clone the repository**
```bash
git clone https://github.com/yourusername/predictx.git
cd predictx
```

2. **Install dependencies**
```bash
flutter pub get
```

3. **Firebase Setup**
   - Create a Firebase project at [console.firebase.google.com](https://console.firebase.google.com)
   - Add an Android app with package name `com.predictx.maintenance`
   - Download `google-services.json` and place it in `android/app/`
   - Enable Firestore, Authentication, and Cloud Messaging

4. **Add GLB Models**
   - Place your `.glb` files in `assets/models/`
   - Required files: `motor.glb`, `pump.glb`, `compressor.glb`, `conveyor.glb`, `generator.glb`, `lathe.glb`, `milling.glb`, `drilling.glb`

5. **Run the app**
```bash
flutter run
```

---

## 🗄️ Firestore Setup

Add a machine document to the `machines` collection:

```json
{
  "name": "Test Motor",
  "type": "motor",
  "status": "healthy",
  "location": "Lab",
  "qrCode": "machine001",
  "installationDate": "<timestamp>",
  "createdAt": "<timestamp>"
}
```

Generate a QR code with value `predictx:machine:machine001` and scan it in the app.

---

## 📁 Project Structure

```
lib/
├── core/              # Shared constants, theme, routing
├── features/
│   ├── auth/          # Authentication
│   ├── dashboard/     # Main dashboard
│   ├── machines/      # Machine management
│   ├── ar_inspection/ # AR camera & 3D overlay
│   ├── sensor_monitor/ # Live sensor data
│   ├── ai_copilot/    # AI assistant
│   ├── defect_reports/ # Field reporting
│   ├── maintenance/   # Maintenance logs
│   ├── notifications/ # Push alerts
│   └── reports/       # PDF generation
└── main.dart
```

---

## 👨‍💻 Developer

**Kanishk Giri** — 23BAI11017  
VIT Bhopal University  
Under the guidance of **Dr. Santosh Kumar**

---

## 📄 License

This project is developed for academic purposes at VIT Bhopal University.

---

## 🔮 Future Roadmap

- [ ] ARCore surface detection for floor-placed 3D models
- [ ] TensorFlow Lite on-device ML for improved predictions
- [ ] Offline mode with SQLite caching
- [ ] Smart glasses (RealWear) support
- [ ] ERP system integration (SAP/Oracle)
- [ ] Web dashboard for management analytics
