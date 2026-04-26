# 🩺 Medico AI — Medical Study Assistant

**Medico AI** is an AI-powered Flutter application designed for medical students and professionals. It translates complex medical queries into **interactive flowcharts** and **sequential schematics** using state-of-the-art Large Language Models.

---

## ✨ Features

- **🤖 AI Medical Chat**: Conversational assistant specialized in medical education and clinical management.
- **📊 Interactive Flowcharts**: Automatically generates zoomable, exportable flowcharts of medical processes.
- **📝 Step-by-Step Schematics**: Visualizes sequential mechanisms with medical keyword highlighting.
- **🔐 Secure RBAC System**: Role-Based Access Control with admin-mediated user approval.
- **🔥 Firebase Backend**: Real-time history persistence and secure authentication.

---

## 🛠️ Tech Stack

- **Frontend**: Flutter 3.x (Dart)
- **AI Backend**: NVIDIA NIM API / Groq (Moonshot Kimi K2 / Llama 3)
- **Database**: Cloud Firestore
- **Authentication**: Firebase Auth
- **State Management**: Provider

---

## 🚀 Setup & Security

To protect the developer's credentials, sensitive API keys and Firebase configurations have been excluded from this repository.

### Prerequisites
1.  **AI API Key**: Obtain a key from NVIDIA NIM or Groq.
2.  **Firebase Project**: Set up a project with Auth and Firestore enabled.

### Installation
1.  **Firebase**: 
    - Download `google-services.json` to `medico/android/app/`.
    - Rename `medico/lib/firebase_options.dart.example` to `firebase_options.dart` and fill in your credentials.
2.  **AI Key**:
    - Rename `medico/lib/services/ai_service.dart.example` to `ai_service.dart` and paste your API key.
3.  **Run**:
    ```bash
    cd medico
    flutter pub get
    flutter run
    ```

---

## 📂 Project Structure

- `medico/`: Main Flutter application source code.
- `stitch/`: UI components and design assets.
- `medico/lib/services/`: AI and Firebase integration logic.

---

> **Disclaimer:** Medico AI is for educational purposes only. Always consult a healthcare professional for clinical decisions.
