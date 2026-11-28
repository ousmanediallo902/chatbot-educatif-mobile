#include <jni.h>
#include <string>
#include <android/log.h>
#include <vector>
#include <cstring>

#define LOGI(...) __android_log_print(ANDROID_LOG_INFO, "LLAMA", __VA_ARGS__)
#define LOGE(...) __android_log_print(ANDROID_LOG_ERROR, "LLAMA", __VA_ARGS__)

// Global model state
static void* model_ptr = nullptr;
static void* ctx_ptr = nullptr;
static std::string model_path = "";

extern "C" {

// Forward declarations for llama.cpp functions
typedef void llama_model;
typedef void llama_context;
typedef int llama_token;

// Core llama functions (declared from llama.cpp library)
extern "C" {
    llama_model* llama_load_model_from_file(const char* fname, void* params);
    void llama_free_model(llama_model* model);
    
    llama_context* llama_new_context_with_model(llama_model* model, void* params);
    void llama_free(llama_context* ctx);
    
    int llama_tokenize(void* vocab, const char* text, int text_len, llama_token* tokens, int n_max_tokens, bool add_bos, bool special);
    std::string llama_token_to_piece(void* vocab, llama_token token, bool special);
    bool llama_token_is_eog(void* vocab, llama_token token);
    
    void* llama_get_model_vocab(llama_model* model);
    void* llama_context_default_params();
    
    int llama_decode(llama_context* ctx, void* batch);
    void* llama_batch_get_one(llama_token* tokens, int n_tokens, int pos, int seq_id);
    
    llama_token llama_sampler_sample(void* sampler, llama_context* ctx, int idx);
    void* llama_sampler_chain_init(void* params);
    void llama_sampler_chain_add(void* chain, void* sampler);
    void llama_sampler_free(void* sampler);
    void* llama_sampler_init_greedy();
    void* llama_sampler_chain_default_params();
}

// =========================
// LOAD MODEL
// =========================
JNIEXPORT jboolean JNICALL
Java_com_example_flutter_1application_11_MainActivity_loadModel(
        JNIEnv* env,
        jobject,
        jstring path_) {

    const char* path = env->GetStringUTFChars(path_, 0);

    LOGI("MODEL PATH: %s", path);

    // Store path
    model_path = path;
    
    // Try to load model
    try {
        // Params modèle (chargement fichier)
        auto model_params = llama_model_default_params();

        // Load model from file
        model_ptr = (void*)llama_load_model_from_file(path, &model_params);

        if (model_ptr == nullptr) {
            LOGE("Failed to load model from: %s", path);
            env->ReleaseStringUTFChars(path_, path);
            return JNI_FALSE;
        }

        // Params contexte — optimisés pour Android
        auto ctx_params = llama_context_default_params();
        ctx_params.n_ctx           = 512; // contexte réduit (CE1 : prompts courts)
        ctx_params.n_threads       = 4;   // 4 cœurs CPU pour l'inférence
        ctx_params.n_threads_batch = 4;   // 4 cœurs pour le prefill (batch)

        // Create context
        ctx_ptr = (void*)llama_new_context_with_model((llama_model*)model_ptr, &ctx_params);
        
        if (ctx_ptr == nullptr) {
            LOGE("Failed to create context");
            llama_free_model((llama_model*)model_ptr);
            model_ptr = nullptr;
            env->ReleaseStringUTFChars(path_, path);
            return JNI_FALSE;
        }
        
        LOGI("✓ Model loaded and context created successfully");
        
    } catch (const std::exception& e) {
        LOGE("Exception loading model: %s", e.what());
        env->ReleaseStringUTFChars(path_, path);
        return JNI_FALSE;
    }

    env->ReleaseStringUTFChars(path_, path);

    return JNI_TRUE;
}


// =========================
// GENERATE RESPONSE
// =========================
JNIEXPORT jstring JNICALL
Java_com_example_flutter_1application_11_MainActivity_generateResponse(
        JNIEnv* env,
        jobject,
        jstring prompt_,
        jint maxTokens) {

    if (model_ptr == nullptr || ctx_ptr == nullptr) {
        LOGE("Model not loaded!");
        return env->NewStringUTF("ERROR: Model not loaded");
    }

    const char* prompt = env->GetStringUTFChars(prompt_, 0);

    LOGI("PROMPT: %s", prompt);

    std::string response = "";
    
    try {
        llama_model* model = (llama_model*)model_ptr;
        llama_context* ctx = (llama_context*)ctx_ptr;
        
        // Get vocab
        void* vocab = llama_get_model_vocab(model);
        
        // Tokenize prompt
        std::vector<llama_token> tokens(512);  // Max tokens
        int n_tokens = llama_tokenize(
            vocab,
            prompt,
            std::strlen(prompt),
            tokens.data(),
            tokens.size(),
            true,   // add BOS
            true    // special
        );
        
        if (n_tokens < 0) {
            LOGE("Tokenization failed");
            env->ReleaseStringUTFChars(prompt_, prompt);
            return env->NewStringUTF("ERROR: Tokenization failed");
        }
        
        tokens.resize(n_tokens);
        LOGI("Tokenized %d tokens", n_tokens);
        
        // Create batch
        void* batch = llama_batch_get_one(tokens.data(), n_tokens, 0, 0);
        
        // Decode input
        int ret = llama_decode(ctx, batch);
        if (ret != 0) {
            LOGE("Decode failed: %d", ret);
            env->ReleaseStringUTFChars(prompt_, prompt);
            return env->NewStringUTF("ERROR: Decode failed");
        }
        
        // Setup sampler
        void* sampler = llama_sampler_chain_init(llama_sampler_chain_default_params());
        llama_sampler_chain_add(sampler, llama_sampler_init_greedy());
        
        // Generate tokens
        int max_gen = std::min((int)maxTokens, 100);
        for (int i = 0; i < max_gen; i++) {
            llama_token next_token = llama_sampler_sample(sampler, ctx, -1);
            
            // Check for end-of-generation
            if (llama_token_is_eog(vocab, next_token)) {
                LOGI("End of generation reached");
                break;
            }
            
            // Convert token to string
            std::string token_str = llama_token_to_piece(vocab, next_token, true);
            response += token_str;
            
            // Prepare for next token
            llama_token next_arr[] = {next_token};
            void* next_batch = llama_batch_get_one(next_arr, 1, n_tokens + i, 0);
            ret = llama_decode(ctx, next_batch);
            
            if (ret != 0) {
                LOGE("Decode failed at token %d", i);
                break;
            }
        }
        
        llama_sampler_free(sampler);
        
        LOGI("Generated response (%zu chars)", response.length());
        
    } catch (const std::exception& e) {
        LOGE("Exception during generation: %s", e.what());
        response = "ERROR: Exception during generation";
    }

    env->ReleaseStringUTFChars(prompt_, prompt);

    return env->NewStringUTF(response.c_str());
}


// =========================
// FREE MODEL
// =========================
JNIEXPORT void JNICALL
Java_com_example_flutter_1application_11_MainActivity_freeModel(
        JNIEnv* env,
        jobject) {

    try {
        if (ctx_ptr != nullptr) {
            llama_free((llama_context*)ctx_ptr);
            ctx_ptr = nullptr;
            LOGI("Context freed");
        }
        
        if (model_ptr != nullptr) {
            llama_free_model((llama_model*)model_ptr);
            model_ptr = nullptr;
            LOGI("Model freed");
        }
        
        model_path = "";
        LOGI("✓ All resources freed");
        
    } catch (const std::exception& e) {
        LOGE("Exception during cleanup: %s", e.what());
    }
}

} // extern "C"