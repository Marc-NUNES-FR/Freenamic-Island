# Freenamic Island

[![Build iOS](https://github.com/Marc-NUNES-FR/Freenamic-Island/actions/workflows/build.yml/badge.svg)](https://github.com/Marc-NUNES-FR/Freenamic-Island/actions/workflows/build.yml)

Affichez des informations en direct dans la **Dynamic Island réelle** de votre iPhone (14 Pro et plus) via **ActivityKit** (Live Activities natifs). Aucun réseau requis pour le MVP.

> 🌍 *This README is available in [English](#english) and [Español](#español) below.*

---

## 📱 Aperçu (captures simulées)

| Interface principale | UI compacte | UI étendue | Écran verrouillé |
|---|---|---|---|
| ![Interface principale](docs/screenshots/app-main.svg) | ![UI compacte](docs/screenshots/island-compact.svg) | ![UI étendue](docs/screenshots/island-expanded.svg) | ![Écran verrouillé](docs/screenshots/island-lockscreen.svg) |

## ✨ Fonctionnalités (MVP)

- **Minuteur** — compte à rebours auto-actualisé dans l'île avec `Text(timerInterval:)` / `Text(.timer)` : zéro budget de mise à jour consommé.
- **Musique** — sélection d'un titre dans la bibliothèque (`MPMediaPickerController`, hors-processus) ou saisie manuelle : titre, artiste et pochette affichés dans l'île.
- **Batterie** — niveau en temps réel, mis à jour via les notifications système `batteryLevelDidChange`.
- **Texte personnalisé** — tapez un texte, il s'affiche dans l'île.
- **Thème** — sélecteur de couleur d'accent (6 thèmes) appliqué à l'app et aux activités.
- **Menus de contenu** — depuis la barre d'outils ou l'accueil, un menu permet de choisir et lancer directement le contenu de l'île (préréglages de minuteur, musique, batterie, texte) sans ouvrir les formulaires.
- **UI conforme ActivityKit** — régions compactes (leading/trailing), minimale, étendue (leading/center/trailing/bottom) avec boutons d'action, + présentation écran verrouillé.
- **Bouton « Arrêter » natif** dans l'île (iOS 17+) via `LiveActivityIntent`, sans ouvrir l'app ; repli sur lien profond `freenamicisland://stop` en 16.2–16.4.
- **iPhone sans Dynamic Island** : le système utilise automatiquement la présentation écran verrouillé fournie par le widget.

## 🏝️ Andronomic Island — portage Apple de l'app Android

Ce dépôt contient aussi **[`AndronomicIsland/`](AndronomicIsland.xcodeproj)**, la version iOS native
(Swift + SwiftUI, ActivityKit / Live Activities) de l'app Android
[Andronomic Island](https://github.com/Marc-NUNES-FR/Andonamic-island).

Différences vs l'app Android (l'overlay système est impossible sur iOS) :

| Module Android | Équivalent iOS (AndronomicIsland) |
|---|---|
| Minuteur | `Text(timerInterval:)` auto-actualisé, 0 budget de mise à jour |
| Lecture en cours | Titre/artiste/pochette via `MPMediaPickerController` |
| Batterie | Temps réel via notifications système |
| Horloge | `Text(.time)` auto-actualisée |
| Notifications des autres apps | ❌ Impossible sur iOS → remplacé par « Texte personnalisé » |

Look « verre liquide » (`ultraThinMaterial` + liserés spéculaires, égaliseur
musique), accent « Verre » (#30B0C7) par défaut, liens profonds `andronic://`,
bundle `fr.marcnunes.andronomicisland`.

Fidélité à la dernière version Android :

- **Aperçu interactif** dans l'app : recréation des gestes Android — appui
  simple = déployer/réduire, **triple-appui = point 16 dp**, **double-appui sur
  le point = restaurer**, glissement avec effet **jelly stretch** (la vraie
  Dynamic Island n'accepte pas de gestes personnalisés, c'est donc une démo).
- **Minuteur « Terminé ! »** : `staleDate` positionnée à la fin du compte à
  rebours, l'île bascule automatiquement sur l'état terminé (✓ + libellé),
  comme la vibration de fin Android.

Ouvrez `AndronomicIsland.xcodeproj` (Xcode 15.2+).
Le workflow **Build iOS (Andronomic Island)** publie un `.app` simulateur et une
`.ipa` non signée à chaque modification de ces dossiers.

## 🛠 Stack technique

| | |
|---|---|
| Langage / UI | Swift 5.9 · SwiftUI |
| Cible | iOS 16.2 minimum (Live Activities `ActivityContent`), pensée iOS 17+ |
| Live Activities | `ActivityKit` · `ActivityConfiguration` dans une **Widget Extension séparée** |
| CI | GitHub Actions (`macos-14`, `xcodebuild`) — build Debug simulateur + archive Release → `.ipa` non signée |

## 🚀 Installation

1. Clonez le dépôt et ouvrez `FreenamicIsland.xcodeproj` (Xcode 15.2+).
2. Sélectionnez le schéma **FreenamicIsland**.
3. Choisissez une équipe de développement (*Signing & Capabilities*) — la signature est en mode Automatic.
4. Lancez sur un **iPhone 14 Pro / 15 Pro / 16 Pro (simulateur iOS 17+)** ou un appareil réel.
5. Dans l'app : choisissez un module, configurez-le, puis « Lancer dans l'île ».
   - Sur simulateur, la Dynamic Island fonctionne : menu *Device > Trigger Dynamic Island* ou clic long sur l'île.

### Artefacts CI

Le workflow **Build iOS** (`.github/workflows/build.yml`) produit à chaque push :

- `FreenamicIsland-simulator-app` : l'app compilée (Debug) pour le simulateur.
- `FreenamicIsland-unsigned-ipa` : archive Release empaquetée en `Payload/` → `.ipa` non signée, installable via AltStore / Sideloadly / Xcode (avec votre certificat).

### Schéma d'URL

L'app répond aux liens `freenamicisland://module/<timer|music|battery|customText>` et `freenamicisland://stop`.

## 📁 Structure

```
FreenamicIsland.xcodeproj
├── FreenamicIsland/            # App (SwiftUI)
│   ├── FreenamicIslandApp.swift    # Point d'entrée + deep links
│   ├── ContentView.swift           # Liste des modules + thème
│   ├── ModuleViews.swift           # Formulaires minuteur/musique/batterie/texte
│   ├── LiveActivityManager.swift   # ActivityKit : start / update / end
│   ├── ThemeStore.swift            # Couleur d'accent persistée
│   └── Shared/                     # Compilé dans l'app ET le widget
│       ├── IslandAttributes.swift  # ActivityAttributes + ContentState
│       └── IslandIntents.swift     # LiveActivityIntent « Arrêter »
└── FreenamicIslandWidget/      # Widget Extension (Live Activity)
    └── FreenamicIslandLiveActivity.swift  # ActivityConfiguration : compact / minimal / expanded / lock screen
```

## ⚠️ Limites connues

- **iOS seul** : une app tierce ne peut pas dessiner par-dessus l'écran ; les Live Activities sont la seule voie légitime — le projet n'existe donc pas en APK.
- **Batterie en arrière-plan** : les mises à jour proviennent des notifications reçues par l'app ; iOS peut suspendre l'app et retarder l'actualisation.
- **Métadonnées musicales d'autres apps** : iOS n'expose pas la lecture d'Apple Music/Spotify à une app tierce ; la sélection passe par la bibliothèque locale (`MPMediaPickerController`) ou une saisie manuelle.
- **Budget de mise à jour** : `Activity.update` est limité par le système ; seuls le minuteur (minuteur système) et l'horloge ne consomment rien.
- **Durée de vie** : une activité est automatiquement terminée après 8 h (12 h max en affichage verrouillé).
- **Simulateur** : la Dynamic Island est disponible sur les modèles Pro ; l'apparence peut différer légèrement du matériel réel.

## 🇬🇧 English

**Freenamic Island** displays live information in the real iPhone **Dynamic Island** (14 Pro and later) using native **Live Activities** (ActivityKit). No network required.

- Modules: countdown timer (`Text(timerInterval:)`, zero update budget), music metadata (local library picker: title, artist, artwork), live battery level, custom text.
- Full ActivityKit UI: compact leading/trailing, minimal, expanded regions with action buttons (native stop button on iOS 17+ via `LiveActivityIntent`, deep-link fallback on 16.2), plus a lock screen presentation used automatically on iPhones without a Dynamic Island.
- Accent color theme picker (6 themes).

**Install:** open `FreenamicIsland.xcodeproj` in Xcode 15.2+, select the *FreenamicIsland* scheme, set your signing team, run on an iPhone Pro simulator (iOS 17+) or device. CI produces a simulator `.app` and an unsigned `.ipa` artifact on every push.

## 🇪🇸 Español

**Freenamic Island** muestra información en vivo en la **Dynamic Island** real del iPhone (14 Pro o superior) mediante **Live Activities** nativas (ActivityKit). Sin conexión a Internet.

- Módulos: temporizador (`Text(timerInterval:)`, sin consumir presupuesto de actualización), metadatos de música (título, artista y portada desde la biblioteca local), nivel de batería en tiempo real y texto personalizado.
- UI completa de ActivityKit: regiones compacta, mínima y expandida con botones de acción (botón nativo «Detener» en iOS 17+ mediante `LiveActivityIntent`), más la vista de pantalla de bloqueo para iPhone sin Dynamic Island.
- Selector de color de acento (6 temas).

**Instalación:** abre `FreenamicIsland.xcodeproj` en Xcode 15.2+, selecciona el esquema *FreenamicIsland*, configura tu equipo de firma y ejecuta en un simulador iPhone Pro (iOS 17+) o en un dispositivo real.

---

## 📄 Licence

Voir [LICENSE](LICENSE).
