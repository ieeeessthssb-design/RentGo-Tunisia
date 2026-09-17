LINK GITHUB : (https://github.com/ieeeessthssb-design/RentGo-Tunisia)
RentGo Tunisia is a mobile application for renting electric bikes and scooters, developed as an end-of-year academic group project by a four-person team. The project follows Scrum methodology and an Esprit-style academic report structure.

📋 Table of Contents
Overview
Tech Stack
Architecture
Features
Project Structure
Getting Started
Prerequisites
Backend Setup
Frontend Setup
Database Setup
Environment Variables
API Overview
Known Limitations & Future Work
Team
Academic Report
License
Overview

RentGo Tunisia lets users locate, unlock, ride, and pay for electric bikes/scooters through a mobile app. The project was built to demonstrate a full-stack mobile application with a REST API backend, a relational database, and real-time location features, while staying strictly within the bounds of what was actually implemented and tested.

Core roles supported:

Rider — browses available vehicles, reserves, rides, and pays via in-app wallet
Operator / Admin — manages the fleet (with some functionality currently front-end only; see Known Limitations)
Tech Stack
Layer	Technology
Frontend (Mobile)	Flutter / Dart
Backend	Node.js + Express (REST API)
Database	PostgreSQL (schema + runtime migrations)
Maps & Location	Google Maps API
Methodology	Scrum (Agile)
Documentation	LaTeX (Esprit-style academic report)
Architecture

RentGo Tunisia follows a classic three-tier architecture:

┌─────────────────────┐         ┌──────────────────────┐        ┌─────────────────┐
│   Flutter Mobile App │  HTTP   │  Node.js / Express    │  SQL   │   PostgreSQL     │
│   (Dart, UI/UX)      │ ──────► │  REST API             │ ─────► │   Database       │
│                       │ ◄────── │                        │ ◄───── │                  │
└─────────────────────┘         └──────────────────────┘        └─────────────────┘
          │
          ▼
   Google Maps API
  (vehicle location,
   navigation)
The mobile app consumes a REST API exposed by the Express backend.
The backend handles business logic, authentication, and wallet transactions, and applies database migrations at runtime via config/db.js and schema.sql.
Google Maps integration powers vehicle discovery and location display on the rider's map.
Features
✅ Implemented
Vehicle browsing and map-based discovery (Google Maps integration)
Rider reservation and ride flow
In-app wallet payments (no external banking gateway — payments are wallet-based only)
Manual code entry to unlock a vehicle (not camera-based QR scanning)
User authentication and role-based screens
19 distinct mobile interface screens covering the rider journey
🚧 UI Present, Backend Not Connected
Admin dashboard — exists in the UI but is not wired to real API calls; no admin endpoints exist server-side yet
Issue reporting screen — exists in the UI but currently has no backend endpoint

These two items are intentionally documented as évolutions futures (future evolutions) rather than completed features, to keep the academic report accurate to the real implementation rather than aspirational.

Project Structure
rentgo-tunisia/
├── backend/
│   ├── routes/          # Express route handlers (REST API endpoints)
│   ├── config/
│   │   └── db.js        # Database connection + runtime migrations
│   ├── schema.sql        # PostgreSQL schema definition
│   └── server.js         # Express app entry point
├── lib/                   # Flutter application source (screens, widgets, services)
│   ├── screens/
│   ├── widgets/
│   └── services/
├── docs/
│   └── RENTGO_TUNISIA_FULL_TECHNICAL_REPORT.txt   # Technical audit reference
└── README.md

⚠️ Adjust folder names above to match your actual repository layout if they differ — this reflects the general structure referenced in the project's technical documentation.

Getting Started
Prerequisites

Make sure you have the following installed:

Flutter SDK (3.x or later)
Node.js (v18+ recommended) and npm
PostgreSQL (v14+ recommended)
A Google Maps API key (get one here)
Android Studio / Xcode (for running the mobile app on emulator or device)
Backend Setup
bash
# Navigate to the backend directory
cd backend

# Install dependencies
npm install

# Set up environment variables (see below)
cp .env.example .env

# Start the server
npm start

The API should now be running on http://localhost:<PORT> (default typically 3000).

Frontend Setup
bash
# Navigate to the Flutter app directory
cd lib   # or your Flutter project root

# Get Flutter dependencies
flutter pub get

# Run the app on a connected device/emulator
flutter run

Make sure to configure your Google Maps API key in:

android/app/src/main/AndroidManifest.xml (Android)
ios/Runner/AppDelegate.swift (iOS)
Database Setup
bash
# Create the database
createdb rentgo_tunisia

# The backend applies migrations automatically at runtime via config/db.js,
# using schema.sql as the base schema.
Environment Variables

Create a .env file in the backend/ directory with the following variables:

env
PORT=3000
DATABASE_URL=postgresql://user:password@localhost:5432/rentgo_tunisia
GOOGLE_MAPS_API_KEY=your_google_maps_api_key
JWT_SECRET=your_jwt_secret

Adjust variable names to match your actual config/db.js and authentication setup.

API Overview

The backend exposes a REST API consumed by the Flutter app. Key endpoint categories include:

Category	Description
Auth	User registration, login, session/token management
Vehicles	List/search available e-bikes and scooters, get location data
Reservations	Create, view, and manage ride reservations
Rides	Start/end a ride, unlock via manual code entry
Wallet	View balance, top up, deduct funds for rides

No admin-specific endpoints currently exist server-side; the admin dashboard UI is not yet connected to the API.

For the full, verified endpoint table, refer to Chapitre III of the academic report.

Known Limitations & Future Work

These are deliberately documented for academic integrity — the report reflects the real implementation, not planned features:

❌ No external banking gateway — payments are wallet-only
❌ QR "scanning" is actually manual code entry, not camera-based
❌ Admin dashboard UI exists but has no connected backend endpoints
❌ Issue reporting screen exists in the UI but has no backend support
🔜 Planned as future evolutions: full admin API, camera-based QR scanning, issue-reporting backend, external payment gateway integration
Team
