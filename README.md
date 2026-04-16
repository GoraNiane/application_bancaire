# Application de Gestion Bancaire - Banque App

Application mobile de gestion bancaire développée avec Flutter et Firebase, destinée aux clients et administrateurs d'une banque.

## Table des Matières

- [Architecture](#architecture)
- [Design Patterns](#design-patterns)
- [Fonctionnalités](#fonctionnalités)
- [Installation](#installation)
- [Configuration Firebase](#configuration-firebase)
- [Structure du Projet](#structure-du-projet)
- [Documentation Technique](#documentation-technique)
- [Manuel Utilisateur](#manuel-utilisateur)
- [Tests](#tests)

---

## Architecture

L'application suit l'architecture **MVVM (Model-View-ViewModel)** avec une séparation claire des responsabilités :

```
lib/
├── models/           # Couche données (entités)
├── services/         # Services externes (Firebase, API)
├── viewmodels/       # ViewModels (logique de présentation)
├── views/            # Interface utilisateur (écrans)
├── patterns/         # Design patterns (Singleton, Observer, Strategy)
└── utils/            # Utilitaires
```

### Flux de données

1. **View** (Widget Flutter) → observe le ViewModel via `Consumer`/`Provider`
2. **ViewModel** → notifie les changements avec `ChangeNotifier`
3. **ViewModel** → interagit avec les **Services** (Firebase)
4. **Models** ↔ **Firestore** (sérialisation/désérialisation)

---

## Design Patterns

### 1. **Singleton** - `AuthService`
Garantit une instance unique du service d'authentification Firebase在整个应用生命周期.

```dart
class AuthService {
  static final AuthService _instance = AuthService._internal();
  factory AuthService() => _instance;
  AuthService._internal();
}
```

### 2. **Observer** - `TransactionNotifier`
Gère les notifications de transactions en temps réel. Les observateurs (UI) s'inscrivent pour être notifiés des nouveaux crédits.

```dart
class TransactionNotifier {
  final List<TransactionObserver> _observers = [];
  void attach(TransactionObserver observer) { ... }
  void addTransaction(Transaction tx) { _notifyObservers(); }
}
```

### 3. **Strategy** - `TransferFeeStrategy`
Calcule les frais de transfert selon le type de compte (Standard, Premium, Enterprise) avec des algorithmes différents.

```dart
abstract class TransferFeeStrategy {
  double calculateFee(double amount, AccountType type);
}
class StandardFeeStrategy implements TransferFeeStrategy { ... }
class PremiumFeeStrategy implements TransferFeeStrategy { ... }
class EnterpriseFeeStrategy implements TransferFeeStrategy { ... }
```

### 4. **MVVM** avec `ChangeNotifier` et `Provider`
- **Model** : `User`, `Account`, `Transaction`
- **View** : Widgets Flutter (screens)
- **ViewModel** : `AuthViewModel`, `AccountViewModel`, `TransactionViewModel`, `AdminViewModel`

---

## Fonctionnalités

### 1. Gestion des Comptes Clients
- Création de compte par l'administrateur
- Consultation du solde en **temps réel** (Firestore listeners)
- Suspension/réactivation des comptes

### 2. Transfert d'Argent
- Vérification du solde suffisant
- Calcul dynamique des frais selon le type de compte (Strategy)
- Validation des données
- Historique des transactions stocké dans Firestore

### 3. Notifications Push (FCM)
- Réception de notifications lors d'un crédit
- Pattern Observer pour la distribution des messages

### 4. Tableau de Bord Administrateur
- Statistiques (nombre d'utilisateurs, volume de transactions)
- Graphique en camembert (fl_chart) répartissant les types de transactions
- Gestion des comptes (suspendre, réactiver, supprimer)
- Vision globale des opérations

### 5. Authentification & Sécurité
- Firebase Authentication (email/mot de passe)
- Rôles : `client` / `admin`
- Session utilisateur maintenue via Singleton

### 6. Interface Utilisateur
- Material Design 3
 Navigation par routes
- Expérience fluide avec animations

---

## Installation

### Prérequis
- Flutter SDK (>=3.11.4)
- Android Studio / VS Code
- Compte Firebase

### Étapes

1. **Cloner le dépôt**
```bash
git clone <repository-url>
cd banque_app
```

2. **Installer les dépendances**
```bash
flutter pub get
```

3. **Configurer Firebase**
   - Créer un projet sur [Firebase Console](https://console.firebase.google.com/)
   - Activer **Authentication** (Email/Password)
   - Créer une base **Firestore**
   - Activer **Cloud Messaging (FCM)**

4. **Générer la configuration Firebase**
```bash
flutterfire configure
```
Cette commande génère le fichier `firebase_options.dart`.

5. **Lancer l'application**
```bash
flutter run
```

**Note** : Sur Android, vérifiez que `AndroidManifest.xml` contient les permissions Internet.

---

## Configuration Firebase

### Structure Firestore Collections

#### `users`
```json
{
  "id": "string",
  "email": "string",
  "fullName": "string",
  "role": "client | admin",
  "phoneNumber": "string?",
  "createdAt": "timestamp",
  "isActive": "boolean",
  "accountIds": ["array of account IDs"]
}
```

#### `accounts`
```json
{
  "id": "string",
  "userId": "string (ref)",
  "accountNumber": "string (unique)",
  "balance": "number",
  "accountType": "standard | premium | enterprise",
  "currency": "EUR",
  "createdAt": "timestamp",
  "isActive": "boolean",
  "overdraftLimit": "number?"
}
```

#### `transactions`
```json
{
  "id": "string",
  "sourceAccountId": "string (ref)",
  "destinationAccountId": "string? (ref)",
  "amount": "number",
  "type": "deposit | withdrawal | transfer | fee",
  "description": "string?",
  "timestamp": "timestamp",
  "fee": "number?",
  "reference": "string?"
}
```

### Règles de Sécurité Firestore (exemple)

```javascript
rules_version = '2';
service cloud.firestore {
  match /databases/{database}/documents {
    // Users can read/write their own data
    match /users/{userId} {
      allow read, write: if request.auth != null && request.auth.uid == userId;
    }
    // Accounts accessible by owner only
    match /accounts/{accountId} {
      allow read: if exists(/databases/$(database)/documents/users/$(request.auth.uid));
      allow write: if false; // Admin only via Cloud Functions
    }
  }
}
```

---

## Documentation Technique

### Modèles de Données

#### `User` (models/user_model.dart)
- **Champs** : id, email, fullName, role (UserRole enum), phoneNumber, createdAt, isActive
- **Factory** `fromMap` / `toMap` pour Firestore

#### `Account` (models/account_model.dart)
- **Champs** : id, userId, accountNumber, balance, accountType (AccountType enum), currency, overdraftLimit
- Propriété calculée : `availableBalance`

#### `Transaction` (models/transaction_model.dart)
- **Champs** : id, sourceAccountId, destinationAccountId, amount, type (TransactionType enum), fee, timestamp, reference

### Services

#### `AuthService` (services/auth_service.dart)
- **Pattern** : Singleton
- Méthodes : `signInWithEmailAndPassword`, `registerWithEmailAndPassword`, `signOut`, `isAuthenticated`, `userStream`

#### `FirestoreService` (services/firestore_service.dart)
- **Pattern** : Singleton
- Opérations CRUD pour users, accounts, transactions
- Methodes de requêtes avec listeners temps réel (streams)
- Méthodes statistiques pour admin

#### `NotificationService` (services/notification_service.dart)
- Gère **Firebase Cloud Messaging**
- **Pattern** : Observer (observateurs enregistrés pour messages)
- Méthodes : `initialize`, `subscribeToAccountNotifications`, `addObserver`

### ViewModels

#### `AuthViewModel`
- Gère l'état d'authentification (loaded via stream)
- Méthodes : `signIn`, `register`, `signOut`
- Notifie les changements à la vue

#### `AccountViewModel`
- Charge les comptes d'un utilisateur
- Stream en temps réel du compte
- Mise à jour du solde et statut

#### `TransactionViewModel`
- Logique de transfert avec vérifications
- Calcul des frais via `FeeCalculator` (Strategy)
- Historique des transactions

#### `AdminViewModel`
- Statistiques (compteurs, volumes)
- Gestion des utilisateurs et comptes (suspendre, supprimer)
- Chargement des données agrégées

### Écrans (Views)

#### `LoginScreen` (views/login_screen.dart)
Formulaire de connexion avec validation. Redirige vers `/dashboard` (client) ou `/admin` (admin).

#### `RegisterScreen` (views/register_screen.dart)
Inscription avec choix de rôle (réservé admin).

#### `ClientDashboard` (views/client_dashboard.dart)
- Affichage du solde (carte)
- Actions rapides (Transfert, Historique, Détails)
- Liste des transactions récentes via StreamBuilder
- Pull-to-refresh

#### `TransferScreen` (views/transfer_screen.dart)
- Saisie du bénéficiaire (recherche par numéro de compte)
- Vérification du destinataire
- Calcul automatique des frais (Strategy)
- Validation avant soumission

#### `AdminDashboard` (views/admin_dashboard.dart)
- Cartes statistiques
- Camembert interactif (fl_chart)
- Liste des utilisateurs avec actions (suspendre, supprimer)
- Liste des comptes avec toggle de statut

---

## Manuel Utilisateur

### Client

#### Connexion
1. Lancez l'application
2. Entrez votre email et mot de passe
3. Appuyez sur **Se connecter**

#### Visualiser votre solde
- Le solde s'affiche sur la page d'accueil en temps réel

#### Effectuer un virement
1. Appuyez sur **Transfert**
2. Entrez le numéro de compte du bénéficiaire et tapez l'icône recherche
3. Le nom du bénéficiaire s'affiche si le compte existe
4. Saisissez le montant → les frais se calculent automatiquement
5. Ajoutez une description (optionnel)
6. Appuyez sur **Effectuer le transfert**

#### Consulter l'historique
- La sectionTransactions récentes" affiche les dernières opérations
- Appuyez sur **Historique** pour voir toutes les transactions

### Administrateur

#### Accès admin
- Connectez-vous avec un compte admin
- Vous accédez au **Tableau de Bord Admin**

#### Statistiques
- Cartes en haut : nombre d'utilisateurs, comptes, volume 24h, transactions

#### Gérer les utilisateurs
- Dans "Gestion des Utilisateurs", chaque ligne utilisateur propose :
  - 🟥 **Bloquer** / 🟩 **Activer**
  - 🗑 **Supprimer** (avec confirmation)

#### Gérer les comptes
- Liste des comptes avec solde
- Toggle de statut (actif / suspendu)

#### Graphique
- Camembert montrant la répartition des volumes par type de transaction

---

## Tests

### Exécuter les tests

```bash
flutter test
```

### Scénarios de test

1. **Authentification**
   - Connexion avec credentials valides
   - Rejet des identifiants invalides

2. **Transfert**
   - Vérification solde insuffisant
   - Calcul correct des frais selon type de compte

3. **Temps réel**
   - Mise à jour du solde après transfert (Firestore listeners)
   - Réception de notification push (FCM)

4. **Admin**
   - Accès refusé si non-admin
   - Suspendre un compte → impossibilité de transfert sortant

---

## Dépendances Principales

```yaml
dependencies:
  flutter:
    sdk: flutter
  firebase_core: ^2.24.4
  firebase_auth: ^4.15.3
  cloud_firestore: ^4.13.6
  firebase_messaging: ^14.7.10
  provider: ^6.1.1
  fl_chart: ^0.66.0
  intl: ^0.18.1
```

---

## Conclusion

Cette application démontre l'application rigoureuse des design patterns dans un contexte mobile moderne avec backend serverless. Elle est scalable, maintenable, et prête pour production.

---

*Projet réalisé dans le cadre du cours d'ingénierie logicielle - 20 heures*

