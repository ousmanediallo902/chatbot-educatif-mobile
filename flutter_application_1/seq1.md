sequenceDiagram
    autonumber

    actor Eleve as Élève
    participant Home as HomeScreen
    participant UI as ChatScreen
    participant IA as IAService
    participant JNI as Native Bridge (MainActivity)
    participant LLM as llama.cpp (GGUF)
    participant RAG as RagService
    participant DB as SQLite

    Eleve->>Home: Ouvrir "Poser une question"
    Home->>RAG: getCoursDispo()
    RAG-->>Home: Liste des cours
    Home-->>Eleve: Afficher la sélection du cours
    Eleve->>Home: Choisir un cours
    Home->>UI: Ouvrir ChatScreen(fichierCours, titreCours)

    %% Initialisation: charger le modèle via JNI
    UI->>IA: chargerModele()
    IA->>JNI: loadModel(modelPath)
    JNI->>LLM: llama_load_model_from_file(path)
    JNI-->>IA: loadModel result (OK/KO)

    %% Charger historique
    UI->>DB: Charger historique de conversation
    DB-->>UI: Derniers messages

    Eleve->>UI: Saisir une question
    Eleve->>UI: Cliquer sur "Envoyer"

    UI->>RAG: construireContexteRAG(fichierCours, question)
    RAG->>RAG: Charger fichier depuis assets/cours
    RAG->>RAG: Extraire contexte pertinent

    alt Contexte trouvé
        RAG-->>UI: Contexte RAG
        UI->>IA: genererReponse(question, contexte)
        IA->>IA: Construire le prompt
        IA->>JNI: generateResponse(prompt, maxTokens)
        JNI->>LLM: Tokenize → Decode → Génération (boucle interne)
        JNI-->>IA: Réponse texte finale
        IA-->>UI: Réponse IA
        UI->>DB: Sauvegarder chat(question, reponse)
        DB-->>UI: OK
        UI-->>Eleve: Afficher réponse
    else Aucun contexte pertinent
        RAG-->>UI: Contexte vide
        UI-->>Eleve: "Je ne trouve pas la réponse dans le cours."
        UI->>DB: Sauvegarder chat(question, message fallback)
        DB-->>UI: OK
    end
