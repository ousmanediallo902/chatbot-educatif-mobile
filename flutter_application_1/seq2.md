sequenceDiagram
    autonumber

    actor Responsable
    participant UI as HomeScreen Flutter
    participant Update as UpdateService
    participant HF as Hugging Face
    participant Storage as Stockage local
    participant Pref as SharedPreferences

    UI->>Update: verifierMAJ()

    alt Connexion Internet disponible

        Update->>HF: Télécharger version.json
        HF-->>Update: Informations version

        Update->>Pref: Lire version locale
        Pref-->>Update: Version installée

        Update->>Update: Comparer versions

        alt Nouvelle version disponible

            Update-->>UI: Afficher bannière

            Responsable->>UI: Cliquer sur mise à jour

            UI->>Update: Télécharger modèle

            Update->>HF: Télécharger modèle GGUF

            alt Téléchargement réussi

                loop Progression téléchargement
                    Update-->>UI: progression %
                end

                Update->>Storage: Remplacer ancien modèle

                Update->>Pref: Sauvegarder nouvelle version

                Pref-->>Update: Confirmation

                Update-->>UI: Mise à jour réussie
                UI-->>Responsable: Notification succès

            else Échec téléchargement

                Update-->>UI: Message d’erreur
                UI-->>Responsable: Réessayer

            end

        else Modèle déjà à jour

            Update-->>UI: Aucune mise à jour

        end

    else Pas de connexion Internet

        Update-->>UI: Continuer en mode hors ligne

    end
