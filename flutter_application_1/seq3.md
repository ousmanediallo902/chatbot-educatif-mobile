
sequenceDiagram
    autonumber

    actor Responsable
    participant UI as HomeScreen Flutter
    participant APK as ApkUpdateService
    participant HF as HuggingFace(version_apk.json)
    participant GH as GitHub Release
    participant Download as ApkDownloadService
    participant Install as ApkInstallService

    UI->>APK: verifierMAJ()

    alt Connexion Internet disponible

        APK->>HF: Télécharger version_apk.json
        HF-->>APK: Informations version APK

        APK->>APK: Lire version locale
        APK->>APK: Comparer versions

        alt Nouvelle version disponible

            APK-->>UI: Afficher bannière rouge

            Responsable->>UI: Cliquer sur MAJ APK

            UI->>Download: Télécharger APK

            Download->>GH: Télécharger app-release.apk

            alt Téléchargement réussi

                loop Progression téléchargement
                    Download-->>UI: progression %
                end

                Download-->>UI: APK prête

                UI->>Install: Installer APK

                Install-->>Responsable: Ouverture écran Android d’installation

            else Échec téléchargement

                Download-->>UI: Message erreur
                UI-->>Responsable: Réessayer

            end

        else Application déjà à jour

            APK-->>UI: Aucune bannière

        end

    else Pas de connexion

        APK-->>UI: Fonctionnement normal hors ligne

    end
