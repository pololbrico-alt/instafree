## Résumé

<!-- Décris brièvement ce que cette Pull Request ajoute ou corrige. -->

## Type de changement

- [ ] Correction de bug / filtre DOM
- [ ] Nouvelle fonctionnalité ou amélioration UI/UX
- [ ] Refactoring / performance / tests
- [ ] Documentation / CI

## Checklist obligatoire

- [ ] Le workflow CI (`Build, Test & Package InstaFree IPA`) passe au vert (tests unitaires + UI + build `.ipa`)
- [ ] Aucun scraping, aucune API privée, aucune collecte d’identifiants/cookies
- [ ] Aucune dépendance externe ajoutée
- [ ] Les couleurs/espacements proviennent exclusivement de `ThemeTokens.swift`
- [ ] Tout nouveau filtre est désactivable individuellement et respecte le **Mode Brut**
- [ ] Le Bundle ID (`org.instafree.app`) et la cible unique App (`iloader`) restent inchangés
