# Flux de mise a jour du modele

```mermaid
flowchart TD
    A[Demarrage de l'application] --> B[UpdateService.verifierMAJ]
    B --> C[Lire version.json sur Hugging Face]
    C --> D[Lire la version et le nom du modele local]
    D --> E{Nouvelle version ou nouveau fichier ?}
    E -- Non --> F[Continuer avec le modele local]
    E -- Oui --> G[Afficher l'ecran de mise a jour]
    G --> H[Telecharger le modele depuis l'URL distante]
    H --> I{Fichier temporaire existant ?}
    I -- Oui --> J[Reprendre avec une requete Range]
    I -- Non --> K[Commencer le telechargement]
    J --> L[Ecrire dans le fichier modele.tmp]
    K --> L
    L --> M{Telechargement termine ?}
    M -- Non --> N[Conserver modele.tmp et afficher une erreur]
    N --> H
    M -- Oui --> O[Renommer modele.tmp en fichier modele final]
    O --> P[Supprimer l'ancien modele si necessaire]
    P --> Q[Sauvegarder le nom et la version locale]
    Q --> R[Charger le nouveau modele avec IAService]
    R --> S[Utiliser le modele mis a jour]
```