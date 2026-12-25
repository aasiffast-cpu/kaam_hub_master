# KaamHub • کام ہب

Verified Local Services & Home Maintenance Marketplace in Pakistan (Sahiwal, Lahore, Okara, Multan, Faisalabad).

## 🚀 Key Features & Deployment
- **Firebase Auth & Real-Time Mobile OTP Authentication**
- **Cloud Firestore Database & Firebase Storage**
- **Real-Time Customer ↔ Worker Live Chat (Text, Photos, Videos)**
- **OpenFreeMap & CartoDB HD Retina Interactive Map**
- **KaamHub Support Assistant AI Chatbot**
- **Admin Verification Console & Document Inspection**
- **24/7 Emergency Mode & 7-Day Guarantee Warranty**
- **Urdu & English Multi-Language Localization**
- **Vercel Web Production Deployment Ready**

## Live updates and Firebase setup

Booking lists, worker listings, admin booking/verification boards, and in-app
notifications subscribe to Firestore snapshots. Worker applications stay
pending and become visible in customer search only after an admin approves
them. Foreground notifications appear in-app; operating-system push delivery
requires a trusted Firebase Cloud Functions/server sender and platform
messaging setup.

Web App Check is enabled only when a reCAPTCHA v3 site key is provided at
build time with `--dart-define=RECAPTCHA_V3_SITE_KEY=<site-key>`. Configure
Firestore security rules for customer, worker, and admin access in the Firebase
project; this repository does not include deployable Firestore rules.
