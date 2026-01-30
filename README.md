![Python](https://img.shields.io/badge/Python-3.10-blue)
![FastAPI](https://img.shields.io/badge/FastAPI-Backend-green)
![Flutter](https://img.shields.io/badge/Flutter-Frontend-blue)
![TensorFlow](https://img.shields.io/badge/TensorFlow-Model-orange)
![License: MIT](https://img.shields.io/badge/License-MIT-yellow.svg)
MediVision AI

Multi-Disease Explainable AI Screening Platform
Empowering preliminary medical analysis through AI and visual explanations.

🧠 Overview

MediVision AI is a scalable, multi-disease explainable AI (XAI) screening platform that analyzes medical images and patient metadata using specialized “expert” deep learning models.
Each module focuses on a specific disease area (Skin, Pneumonia, Brain Tumor, Parkinson’s, etc.) and provides both prediction and a Grad-CAM–based visual explanation for transparency and trust.

🧩 Features
| Feature                             | Description                                                          | Status               |
| ----------------------------------- | -------------------------------------------------------------------- | -------------------- |
| 🧬 **Multi-Disease Modules**        | AI models for Skin Disease, Pneumonia, Brain Tumor, and Parkinson’s. | ✅ Completed          |
| 🔍 **Explainable AI (Grad-CAM)**    | Highlights regions influencing the prediction for interpretability.  | ✅ Functional         |
| 📊 **PDF Report Generation**        | Exports diagnosis, patient info, and Grad-CAM visualization.         | ✅ Done               |
| ⚙️ **FastAPI Backend**              | Serves modular endpoints for each disease model.                     | ✅ Done               |
| 📱 **Flutter Frontend**             | Cross-platform app for image upload and report viewing.              | ✅ Partially Complete |
| ☁️ **MongoDB Atlas Integration**    | For user authentication and report storage.                          | ✅ Completed          |
| 💬 **AI Chatbot Assistant**         | Explains disease terms and results to users.                         |  ✅ Completed         |
 👁️ **Diabetic Retinopathy Module** | Under retraining for better generalization.                           |✅ Completed           |

🧰 Tech Stack
| Layer                | Technology                                   |
| -------------------- | -------------------------------------------- |
| **Frontend**         | Flutter (Dart)                               |
| **Backend**          | FastAPI (Python)                             |
| **AI/ML Frameworks** | TensorFlow / Keras                           |
| **Data Processing**  | Scikit-learn, OpenCV                         |
| **Database**         | MongoDB Atlas (Planned)                      |
| **Visualization**    | Grad-CAM (Explainability)                    |
| **PDF Generation**   | `pdf`, `printing` (Flutter), `fpdf` (Python) |

🧬 Model Summary
| Module               | Dataset         | Model                    | Accuracy | Notes                         |
| -------------------- | --------------- | ------------------------ | -------- | ----------------------------- |
| Skin Disease         | HAM10000        | Multimodal (CNN + ANN)   | 80.08%   | Combines metadata + image     |
| Pneumonia            | Chest X-ray     | EfficientNetB3           | 91.83%   | Optimized for recall          |
| Brain Tumor          | MRI Dataset     | EfficientNetB3           | 95.12%   | Attention + L2 regularization |
| Parkinson’s          | Spiral Drawings | EfficientNetB1           | 97.85%   | Strong augmentation           |
| Diabetic Retinopathy | APTOS/ODIR-5K   | CNN + Metadata (Planned) | 76.7%    | Retraining planned            |

⚙️ System Architecture
Flutter App → FastAPI Gateway → Disease-Specific Model → Grad-CAM → PDF/JSON → User
Workflow
1. User uploads an image and metadata via the app.
2.FastAPI routes to the correct disease module (/api/diagnose/skin, etc.).
3.Preprocessing and inference happen on the server.
4.Grad-CAM generates a heatmap explanation.
5.API returns prediction + confidence + explanation image (Base64).
6.Flutter app displays results and allows PDF download.

🚀 Setup Instructions
🖥️ Backend (FastAPI)
# Clone repo
git clone https://github.com/prajwal-1210/MediVision_AI.git
cd MediVision_AI/backend

# Create virtual environment
python -m venv venv
venv\Scripts\activate   # on Windows

# Install dependencies
pip install -r requirements.txt

# Run FastAPI
uvicorn main:app --reload

📱 Frontend (Flutter)
cd frontend
flutter pub get
flutter run

🗄️ MongoDB Atlas Integration (Next Phase)
Create a free MongoDB Atlas cluster.
Use motor (async driver) to connect FastAPI:
from motor.motor_asyncio import AsyncIOMotorClient
client = AsyncIOMotorClient(MONGO_URI)
db = client.medivision
Add routes for:
/user/register
/user/login
/user/history

Chatbot Integration (Planned)
Two modes:
1.Rule-Based Explainer (offline): simple disease FAQ logic.
2.LLM-Powered (online): connect to an LLM API (e.g., GPT or Gemini).

☁️ Deployment Plan
| Component              | Platform                      | Notes                       |
| ---------------------- | ----------------------------- | --------------------------- |
| **Backend (FastAPI)**  | Render / Google Cloud Run     | Use Docker for portability  |
| **Frontend (Flutter)** | Firebase Hosting / Play Store | Build web + mobile versions |
| **Database**           | MongoDB Atlas                 | Secure remote cluster       |

⚠️ Medical Disclaimer
This application provides AI-based preliminary analysis and is not a substitute for professional medical diagnosis or advice.

📈 Future Improvements
Retrain Diabetic Retinopathy model with oversampling (e.g., SMOTE).
Add voice and text accessibility features.
Integrate multilingual chatbot responses.
Deploy all modules under a unified dashboard.

🧑‍💻 Author
Prajwal P Nashi
AI Developer | FastAPI + Flutter Enthusiast

License
This project is released under the MIT License.

