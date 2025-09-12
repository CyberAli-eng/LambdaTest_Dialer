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

## 📱 Screenshots
*(Add screenshots of Overlay, Logs, Feedback form, Contact details here)*

---

## ⚡ Setup

1. Clone the repo:
   ```bash
   git clone https://github.com/CyberAli-eng/LambdaTest_Dialer.git
   cd LambdaTest_Dialer
