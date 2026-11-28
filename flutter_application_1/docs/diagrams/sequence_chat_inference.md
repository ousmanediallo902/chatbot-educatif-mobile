```mermaid
sequenceDiagram
    autonumber

    participant User as Élève
    participant UI as ChatScreen (Flutter)
    participant DB as SQLite Database
    participant IA as IAService
    participant Bridge as MethodChannel (Native Bridge)
    participant LLM as Llama.cpp (GGUF Model)

    User->>UI: Saisit une question et clique sur Envoyer

    UI->>DB: Charger historique (optionnel)

    UI->>IA: genererReponse(question, contexteRAG)

    IA->>Bridge: invokeMethod("generateResponse")

    Bridge->>LLM: Exécuter l'inférence locale
    LLM-->>Bridge: Réponse générée

    Bridge-->>IA: Retour de la réponse
    IA-->>UI: Réponse IA

    UI->>DB: Sauvegarder(question, reponseIA)

    UI-->>User: Afficher la réponse IA
```