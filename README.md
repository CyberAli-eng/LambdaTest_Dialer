# 📞 LambdaTest Dialer

A custom Android + Flutter-based Dialer app with **real call handling**, 
**overlay in-call UI**, **call recording**, **logs & feedback system**, and **contact integration**.  
Designed as a BDR (Business Development Representative) tool for efficient calling workflows.

---

## 🚀 Features

- **Native Call Overlay**  
  - Fullscreen overlay during calls  
  - Buttons for End Call, Mute, Speaker, Keypad, Recording  
  - Live call timer  
  - Tabs for "My Details" and "Call Script"  

- **Call Recording**  
  - Automatic start/stop from overlay  
  - Recordings linked to contacts  
  - View per-contact recordings inside `ContactDetailsPage`  

- **Call Logs & Feedback**  
  - Stores call history locally (Hive)  
  - Feedback form with ⭐ rating, notes, tags, and recording preview  
  - Filter logs (incoming, outgoing, missed, blocked, favorites)  

- **Contacts Integration**  
  - Fetches real phone contacts (instead of mock CRM)  
  - Contact photo, phone number, and logs displayed in details page  
  - Search bar to instantly filter contacts  

---

## 🛠 Tech Stack

- **Frontend**: Flutter (Dart)  
- **Backend/Native**: Kotlin (Android Services, Recording, Overlay)  
- **Storage**: Hive (local NoSQL DB)  
- **Playback**: [just_audio](https://pub.dev/packages/just_audio)  
- **Contacts**: [flutter_contacts](https://pub.dev/packages/flutter_contacts)  

---

## ⚡ Setup

1. Clone the repo:
   ```bash
   git clone https://github.com/CyberAli-eng/LambdaTest_Dialer.git
   cd LambdaTest_Dialer
Install Flutter dependencies:

flutter pub get


Run on device:

flutter run

## 🔒 Permissions Required

- **SYSTEM_ALERT_WINDOW** → For overlay

- **RECORD_AUDIO** → For call recording

- **READ_CONTACTS** → To fetch phone contacts

- **CALL_PHONE** → To place calls

- **READ_PHONE_STATE** → To detect call status

(Motorola & some OEMs may need extra background/overlay permissions manually enabled.)

## 🗺 Roadmap

 - Fix OEM-specific overlay restrictions (Motorola, Xiaomi, Oppo)

 - Add search + filters for call logs

 - Add CRM API integration (future)

 - Improve UI polish with Material 3 design

 - Export logs + recordings

## 🤝 Contributing

- PRs are welcome. Please fork, create a branch, and submit a pull request.
