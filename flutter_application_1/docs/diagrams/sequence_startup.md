<!-- Sequence diagram: Application startup, permissions, model check and optional download -->
sequenceDiagram
    autonumber
    participant User
    participant App as Application (Splash)
    participant Permissions as PermissionHandler
    participant Storage as FileSystem
    participant Downloader as DownloadService

    User->>App: Lancer l'application
    App->>Permissions: Demander permissions (storage)
    Permissions-->>App: Permissions accordées
    App->>Storage: Vérifier présence du modèle GGUF
    alt Modèle présent
        Storage-->>App: Modèle trouvé
        App->>App: Naviguer vers StudentSelectionScreen
    else Modèle absent
        Storage-->>App: Modèle non trouvé
        App->>Downloader: Demander téléchargement du modèle
        Downloader->>Storage: Télécharger et enregistrer modèle
        Storage-->>Downloader: Fichier sauvegardé
        Downloader-->>App: Téléchargement terminé
        App->>App: Naviguer vers DownloadScreen puis StudentSelectionScreen
    end
