# Contribuer à InstaFree

Merci de ton intérêt pour **InstaFree**. Ce projet est placé dans le domaine public sous licence [Unlicense](LICENSE) : toute amélioration utile, correction de filtre DOM ou optimisation d’ergonomie est la bienvenue.

---

## Règles fondamentales du projet

Toute Pull Request doit respecter ces principes non négociables :

1. **Aucune API privée, aucun scraping, aucune collecte**
   - L’utilisateur se connecte uniquement sur `https://www.instagram.com`.
   - Ne jamais lire, stocker ou transmettre de mots de passe, cookies ou jetons de session.
   - Ne jamais automatiser d’interactions sociales (likes, follows, messages).
2. **Zéro dépendance externe superflue**
   - 100 % frameworks natifs Apple (`SwiftUI`, `WebKit`, `Network`, `SafariServices`, `UIKit`, `XCTest`).
3. **Direction artistique & Design System**
   - Thème sombre exclusif centralisé dans [`Sources/DesignSystem/ThemeTokens.swift`](Sources/DesignSystem/ThemeTokens.swift) (`#080808`, `#121212`, `#1B1B1B`, `#F5F5F5`, `#A0A0A0`, `#707070`).
   - Aucune couleur hexadécimale codée en dur dans les vues.
   - Grille `4 pt`, SF Pro, SF Symbols uniquement (pas d’emojis comme icônes de navigation), respect de `accessibilityReduceMotion` et VoiceOver.
4. **Filtres modulaires & réversibles**
   - Toute adaptation CSS/JS ajoutée dans [`Sources/Core/WebEngine/FilterEngine.swift`](Sources/Core/WebEngine/FilterEngine.swift) doit pouvoir être désactivée individuellement et coupée par le **Mode Brut (Kill-switch)**.
   - Un filtre ne doit jamais casser les interactions sociales normales (likes, commentaires, partages, DM, notes vocales, import média).
5. **Compatibilité `iloader` / `SideStore` et persistance de session**
   - Ne pas modifier le `PRODUCT_BUNDLE_IDENTIFIER` (`org.instafree.app`) dans [`project.yml`](project.yml).
   - Rester sur **1 seule cible App** dans l’`.ipa` (pour n’utiliser qu’un seul slot sur les 3 gratuits d’un Apple ID).

---

## Workflow de contribution

1. **Fork** le dépôt puis crée une branche dédiée (`fix/...` ou `feat/...`).
2. Si tu travailles sur macOS, génère le projet avec [XcodeGen](https://github.com/yonaskolb/XcodeGen) :
   ```bash
   brew install xcodegen
   xcodegen generate
   open InstaFree.xcodeproj
   ```
3. Ajoute ou mets à jour les tests dans `Tests/InstaFreeTests/` et/ou `Tests/InstaFreeUITests/`.
4. Ouvre une **Pull Request** vers `main` : la CI GitHub Actions (`build-ipa.yml`) exécutera automatiquement les tests sur simulateur iOS et vérifiera le packaging `.ipa`.

---

## Signaler un filtre cassé après une mise à jour d’Instagram Web

Instagram Web modifie régulièrement son DOM. Si un élément n’est plus filtré ou si un bouton disparaît :

1. Active le **Mode Brut** dans *Réglages & Bidouille* (appui long sur l’onglet `Profil`) pour retrouver un fonctionnement immédiat.
2. Ouvre la **Console de diagnostic** dans *Réglages & Bidouille* puis clique sur **Copier le rapport**.
3. Ouvre une Issue via le modèle **Bug Report** en collant ce rapport (sans aucune donnée privée).

---

## Crédits & Contributions IA

Ce projet est développé et maintenu avec l’aide de **Gemini** et **Claude**. Les contributions humaines comme celles assistées par IA sont les bienvenues tant qu’elles respectent l’ensemble des règles ci-dessus et passent la CI.

Pour créditer les co-auteurs dans GitHub lors d’un commit assisté :
```text
Co-authored-by: Claude <noreply@anthropic.com>
Co-authored-by: gemini-code-assist[bot] <176961590+gemini-code-assist[bot]@users.noreply.github.com>
```

---

## Licence

En contribuant à ce dépôt, tu acceptes que tes contributions soient publiées sous la licence [Unlicense](LICENSE) (domaine public).
