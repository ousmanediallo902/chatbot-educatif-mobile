<!-- Sequence diagram: QCM session lifecycle (création session, réponses, calcul score) -->
sequenceDiagram
    autonumber
    participant User
    participant UI as Application (QCM Screen)
    participant DB as Database
    participant QCM as QcmEngine

    User->>UI: Démarrer une session QCM (sélection élève)
    UI->>DB: Créer nouvelle `session` (dateDebut)
    DB-->>UI: Retour idSession
    UI->>QCM: Charger questions depuis assets
    QCM-->>UI: Afficher première question

    loop Pour chaque question
        User->>UI: Soumettre réponse
        UI->>DB: Inserer `reponse_qcm` (eleveId, sessionId, questionId)
        DB-->>UI: OK
        UI->>QCM: Afficher question suivante
    end

    UI->>DB: Calculer score (calculerScoreSession(sessionId))
    DB-->>UI: Retour score
    UI->>DB: Terminer session (dateFin, scoreQCM)
    DB-->>UI: OK
    UI-->>User: Afficher résultat et feedback
