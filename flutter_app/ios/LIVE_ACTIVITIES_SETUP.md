# Configuration Live Activities (Dynamic Island) - iOS

Ce guide explique comment configurer le support des Live Activities pour afficher le timer de repos dans la Dynamic Island et sur l'écran de verrouillage.

## Prérequis

- Xcode 14.0 ou supérieur
- iOS 16.1 minimum (pour Live Activities)
- iPhone 14 Pro/Pro Max ou ultérieur (pour Dynamic Island)

## Étapes de Configuration

### 1. Ouvrir le projet dans Xcode

```bash
cd flutter_app/ios
open Runner.xcworkspace
```

### 2. Créer le Widget Extension

1. Dans Xcode: **File → New → Target**
2. Sélectionner **Widget Extension**
3. Nom: `IronLogWidgets`
4. Cocher **Include Live Activity**
5. Team: Sélectionner votre équipe de développement
6. Cliquer **Finish**

### 3. Configurer le Bundle Identifier

Dans le nouveau target `IronLogWidgets`:
- Bundle Identifier: `com.yourcompany.ironlog.widgets`

### 4. Copier les fichiers Swift

Remplacer le contenu de `IronLogWidgets/IronLogWidgets.swift` par le contenu de:
```
ios/IronLogWidgets/RestTimerLiveActivity.swift
```

### 5. Configurer l'App Group

Pour partager des données entre l'app et le widget:

1. Sélectionner le target **Runner**
2. Onglet **Signing & Capabilities**
3. Cliquer **+ Capability**
4. Ajouter **App Groups**
5. Créer un groupe: `group.com.ironlog.app`

6. Répéter pour le target **IronLogWidgets**

### 6. Activer les Live Activities

Dans le fichier `Info.plist` de **Runner**, ajouter:

```xml
<key>NSSupportsLiveActivities</key>
<true/>
```

### 7. Modifier le Podfile

Ajouter à la fin du `Podfile`:

```ruby
target 'IronLogWidgets' do
  use_frameworks!
end
```

### 8. Configuration du Build

Pour le target `IronLogWidgets`:

1. **Build Settings → iOS Deployment Target**: 16.1
2. **Build Settings → Swift Language Version**: 5.0

### 9. Rebuild

```bash
cd ios
pod install
cd ..
flutter clean
flutter pub get
flutter build ios
```

## Structure des Fichiers

```
ios/
├── Runner/
│   ├── Info.plist          # Ajouter NSSupportsLiveActivities
│   └── ...
├── IronLogWidgets/
│   ├── RestTimerLiveActivity.swift  # Widget Live Activity
│   ├── Info.plist                    # Config du widget
│   └── Assets.xcassets               # Assets du widget
└── Podfile                           # Ajouter target widget
```

## Fonctionnement

### Dynamic Island (iPhone 14 Pro+)

```
┌─────────────────────────────────────┐
│  Compact View (pilule)              │
│  ┌─────┐          ┌─────┐          │
│  │ ⏱  │          │2:34 │          │
│  └─────┘          └─────┘          │
│                                     │
│  Expanded View (tap pour agrandir) │
│  ┌─────────────────────────────┐   │
│  │ ⏱ Repos          Série 3   │   │
│  │         2:34                │   │
│  │  ═══════════════░░░░       │   │
│  │     Développé Couché        │   │
│  └─────────────────────────────┘   │
└─────────────────────────────────────┘
```

### Lock Screen (tous iPhones iOS 16.1+)

```
┌─────────────────────────────────────┐
│                                     │
│  ⏱  Repos - Série 3                │
│     2:34                            │
│     Développé Couché                │
│                           ○ 75%    │
│                                     │
└─────────────────────────────────────┘
```

## Débogage

### Vérifier que Live Activities est activé

```swift
// Dans l'app
if ActivityAuthorizationInfo().areActivitiesEnabled {
    print("Live Activities enabled")
}
```

### Logs

Les logs Live Activity apparaissent dans la console Xcode avec le préfixe `[LiveActivity]`.

## Limitations

- Les Live Activities expirent après 8 heures maximum
- Maximum 1 Live Activity active par app
- Mises à jour limitées à ~10/heure en background
- Dynamic Island uniquement sur iPhone 14 Pro et ultérieur

## Troubleshooting

### "Live Activity not showing"

1. Vérifier iOS 16.1+
2. Vérifier Settings → App → Live Activities = ON
3. Vérifier `NSSupportsLiveActivities` dans Info.plist

### "Widget Extension not building"

1. Vérifier le deployment target (16.1)
2. Vérifier l'App Group configuré des deux côtés
3. `pod install` après modification du Podfile

### "ActivityKit not found"

Ajouter dans le target widget:
```
Build Settings → Other Swift Flags → -framework ActivityKit
```
