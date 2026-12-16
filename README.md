# InstaFree

Application iOS native **SwiftUI + WKWebView** conçue pour retrouver les fonctionnalités sociales essentielles d’Instagram Web dans une interface sombre, calme, éditoriale et anti-dumbscrolling.

- **Identifiant fixe (`Bundle ID`)** : `org.instafree.app` (1 seule cible App — 1 seul slot sur `iloader`)
- **Plateforme** : iPhone uniquement — **iOS 17.0+**
- **Licence** : [Unlicense](LICENSE) (domaine public)
- **Zéro dépendance tierce** : 100 % frameworks Apple (`SwiftUI`, `WebKit`, `Network`, `SafariServices`, `XCTest`)

---

## Architecture & Design System

```text
Sources/
├── App/InstaFreeApp.swift                 # Point d'entrée, thème sombre exclusif
├── DesignSystem/
│   ├── ThemeTokens.swift                  # Palette (#080808, #121212, #1B1B1B, #F5F5F5, #A0A0A0, #707070), grille 4pt, SF Pro, Motion
│   └── Components/                        # LoadingBarView, StateOverlayView, ScrollAwarenessBar, CalmToastView
├── Core/
│   ├── Network/NetworkMonitor.swift       # NWPathMonitor temps réel
│   ├── Settings/AppPreferences.swift      # Persistance UserDefaults des filtres & options
│   └── WebEngine/
│       ├── URLRouter.swift                # Routage pur (domaines, /reels/ vs /reel/ID, auth, liens externes)
│       ├── FilterEngine.swift             # Injection anti-flashbang + règles CSS/JS modulaires Option B
│       ├── ScrollAwarenessTracker.swift   # Jauge progressive anti-dumbscroll
│       ├── WebSessionManager.swift        # Unique WKWebView + WKWebsiteDataStore.default()
│       ├── InstagramWebCoordinator.swift  # WKNavigationDelegate, WKUIDelegate, KVO, Pull-to-refresh
│       └── PersistentWebView.swift        # Encapsulation UIViewRepresentable
└── Features/
    ├── Navigation/                        # AppSection, NativeTabBar (5 onglets + appui long Profil)
    ├── Settings/SettingsSheetView.swift   # Panneau "Réglages & Bidouille"
    └── Shell/                             # MainShellView (Option 1 plein écran), SafariSheetView
```

---

## Fonctionnalités implémentées

1. **Zéro Flashbang (`#080808`)** : écran de lancement `#080808`, `WKWebView` non opaque fond `#080808`, script `.atDocumentStart` forçant `color-scheme: dark`, apparition douce une fois prêt.
2. **Session persistante & connexion officielle** : connexion directe sur `https://www.instagram.com` via `WKWebsiteDataStore.default()`. Aucun mot de passe, cookie ou token n’est lu ni collecté.
3. **Navigation Option 1 (Plein écran)** :
   - Barre inférieure native à 5 sections (`Accueil`, `Recherche`, `Publier`, `Messages`, `Profil`) avec haptique léger.
   - Re-tap sur `Accueil` = retour en haut ; swipe bord gauche + pilule `< Retour` contextuelle ; *pull-to-refresh* natif.
   - Masquage automatique de la barre quand le clavier est ouvert ou sur les écrans de connexion/2FA.
   - Accès aux réglages par **appui long sur `Profil`** (ou bouton contextuel sur la page Profil).
4. **Anti-dumbscrolling & Filtrage modulaire (Option B)** :
   - Blocage du flux infini `/reels/` tout en conservant la lecture des vidéos `/reel/<ID>` partagées par des amis, avec verrouillage du défilement vers la vidéo suivante.
   - Jauge anti-scroll progressive dès le 1er scroll (non-supprimable pendant la descente, réinitialisée au retour en haut).
   - Interrupteurs individuels : masquage barre web / popups « Ouvrir dans l’app », réduction « Sponsorisé / Suggestions » (*Expérimental*), masquage des compteurs, masquage Stories, blocage autoplay vidéo.
5. **Panneau « Réglages & Bidouille »** :
   - **Mode Brut (Kill-switch)** en 1 tap si une mise à jour d’Instagram Web casse un affichage.
   - **Switch User-Agent** (iPhone Safari / iPad Bureau).
   - **Console de diagnostic** (URL active, Bundle ID, règles injectées, bouton *Copier le rapport*).
   - **Maintenance sûre** : *Vider le cache images et scripts* sans perdre la session connectée.
6. **Liens externes** : ouverts dans `SFSafariViewController` sombre sans quitter InstaFree.

---

## Limites techniques réelles & Fonctionnalités non prises en charge

- **Notifications push en arrière-plan (DM / Mentions / Stories)** : iOS suspend `WKWebView` en arrière-plan et n’autorise pas Web Push dans un conteneur `WKWebView` tiers pour un compte Instagram personnel. Aucun polling ni scraping en arrière-plan n’est utilisé.
- **Robustesse des filtres DOM (*Expérimental*)** : Instagram Web utilise des classes générées dynamiquement ; les filtres *Sponsorisé / Suggestions* et *Compteurs* s’appuient sur des libellés visibles et attributs ARIA qui peuvent nécessiter une mise à jour si Meta modifie son DOM. Le **Mode Brut** permet de tout désactiver instantanément.
- **Compression des médias** : `<input type="file">` utilise le sélecteur photo/vidéo natif d’iOS sans recompression locale ajoutée par InstaFree, mais Instagram Web applique ensuite sa propre compression côté serveur.
- **Environnement de test** : les tests unitaires et UI sont exécutés sur **Simulateur iOS** dans GitHub Actions (`macos-latest`). La validation sur iPhone physique (clavier réel, gestes tactiles, enregistrement micro, `iloader`) doit être confirmée après installation de l’`.ipa`.

---

## Compiler & Mettre à jour via `iloader` sans perdre sa session

1. Récupère **`InstaFree-unsigned.ipa`** dans les *Artifacts* (ou *Releases*) du workflow GitHub Actions [`build-ipa.yml`](.github/workflows/build-ipa.yml).
2. Installe-la sur ton iPhone avec `iloader` / `SideStore` en utilisant ton Apple ID habituel (**ne change pas le Bundle ID `org.instafree.app`**).
3. Lors des futures mises à jour, **installe la nouvelle `.ipa` directement par-dessus l’application existante** avec le **même Apple ID** (sans la désinstaller avant) : iOS conserve le conteneur `WKWebsiteDataStore.default()`, donc ta connexion Instagram reste intacte.

---

## Contribuer

Les contributions (correctifs de filtres DOM, améliorations UI, tests) sont les bienvenues. Consulte [CONTRIBUTING.md](CONTRIBUTING.md) pour les règles du projet (zéro scraping, zéro dépendance tierce, respect de `ThemeTokens.swift` et compatibilité `iloader`).

### Contributeurs & Crédits

- **pololbrico-alt** — Direction produit, conception et maintenance
- **Gemini** — Architecture, développement SwiftUI/WebKit, tests et CI
- **Claude** — Contributions et accompagnement au projet
