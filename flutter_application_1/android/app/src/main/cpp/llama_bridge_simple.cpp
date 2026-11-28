#include <jni.h>
#include <string>
#include <vector>
#include <chrono>
#include <android/log.h>
#include "llama.h"

#define LOGI(...) __android_log_print(ANDROID_LOG_INFO,  "LLAMA", __VA_ARGS__)
#define LOGE(...) __android_log_print(ANDROID_LOG_ERROR, "LLAMA", __VA_ARGS__)

static llama_model   * g_model = nullptr;
static llama_context * g_ctx   = nullptr;

static const int N_CTX     = 256;
static const int N_THREADS = 6;
static const int N_BATCH   = 128;
static const int MAX_NEW   = 120;

extern "C" {

// ===== LOAD MODEL =====
JNIEXPORT jboolean JNICALL
Java_com_example_flutter_1application_11_MainActivity_loadModel(
        JNIEnv* env, jobject,
        jstring path_) {

    if (g_ctx)   { llama_free(g_ctx);        g_ctx   = nullptr; }
    if (g_model) { llama_model_free(g_model); g_model = nullptr; }

    const char* path = env->GetStringUTFChars(path_, nullptr);
    LOGI("Loading model: %s", path);

    llama_backend_init();

    llama_model_params mparams = llama_model_default_params();
    mparams.n_gpu_layers = 0;
    mparams.use_mmap     = true;
    mparams.use_mlock    = false;

    g_model = llama_model_load_from_file(path, mparams);
    env->ReleaseStringUTFChars(path_, path);

    if (!g_model) {
        LOGE("Failed to load model");
        return JNI_FALSE;
    }

    llama_context_params cparams = llama_context_default_params();
    cparams.n_ctx           = N_CTX;
    cparams.n_batch         = N_BATCH;
    cparams.n_threads       = N_THREADS;
    cparams.n_threads_batch = N_THREADS;

    g_ctx = llama_init_from_model(g_model, cparams);
    if (!g_ctx) {
        LOGE("Failed to create context");
        llama_model_free(g_model);
        g_model = nullptr;
        return JNI_FALSE;
    }

    // Warmup : force le chargement mmap en RAM avant la première requête
    LOGI("Warmup start...");
    {
        const llama_vocab* vocab = llama_model_get_vocab(g_model);
        llama_token bos = llama_vocab_bos(vocab);
        if (bos < 0) bos = 1;
        std::vector<llama_token> warm = { bos };
        llama_decode(g_ctx, llama_batch_get_one(warm.data(), 1));
        llama_memory_t mem = llama_get_memory(g_ctx);
        if (mem) llama_memory_clear(mem, false);
    }
    LOGI("Warmup done. Model loaded OK.");
    return JNI_TRUE;
}

// ===== GENERATE RESPONSE =====
JNIEXPORT jstring JNICALL
Java_com_example_flutter_1application_11_MainActivity_generateResponse(
        JNIEnv* env, jobject,
        jstring prompt_,
        jint    maxTokens) {

    if (!g_model || !g_ctx) {
        LOGE("Model not loaded");
        return env->NewStringUTF("Modele non charge.");
    }

    const char* p = env->GetStringUTFChars(prompt_, nullptr);
    std::string prompt(p);
    env->ReleaseStringUTFChars(prompt_, p);

    const llama_vocab* vocab = llama_model_get_vocab(g_model);

    // Vider le KV cache entre chaque requête
    llama_memory_t mem = llama_get_memory(g_ctx);
    if (mem) llama_memory_clear(mem, false);

    // Tokeniser le prompt (parse_special=true pour tokens ChatML)
    std::vector<llama_token> tokens(N_CTX);
    int n_tokens = llama_tokenize(
        vocab,
        prompt.c_str(), (int32_t)prompt.size(),
        tokens.data(), N_CTX,
        true,  // add BOS
        true   // parse_special : reconnait <|im_start|> etc.
    );

    if (n_tokens < 0) {
        LOGE("Tokenize failed: %d", n_tokens);
        return env->NewStringUTF("Erreur tokenisation.");
    }
    tokens.resize(n_tokens);
    LOGI("Prompt: %d tokens", n_tokens);

    auto t_start = std::chrono::steady_clock::now();

    // Prefill en chunks
    LOGI("Prefill start: %d tokens", n_tokens);
    {
        int pos = 0;
        while (pos < n_tokens) {
            int chunk_sz = std::min(N_BATCH, n_tokens - pos);
            llama_batch batch = llama_batch_get_one(tokens.data() + pos, chunk_sz);
            if (llama_decode(g_ctx, batch) != 0) {
                LOGE("Prefill failed at pos=%d", pos);
                return env->NewStringUTF("Erreur inference.");
            }
            pos += chunk_sz;
        }
    }
    {
        auto t_pf = std::chrono::steady_clock::now();
        long ms = std::chrono::duration_cast<std::chrono::milliseconds>(t_pf - t_start).count();
        LOGI("Prefill done in %ld ms. Generation start...", ms);
    }

    // Greedy pur = identique au do_sample=False du notebook de fine-tuning.
    // Le modèle fine-tuné a appris à copier le cours : greedy maximise ce comportement.
    llama_sampler_chain_params sparams = llama_sampler_chain_default_params();
    llama_sampler* smpl = llama_sampler_chain_init(sparams);
    llama_sampler_chain_add(smpl, llama_sampler_init_greedy());

    std::string output;
    const int limit = (maxTokens > 0 && maxTokens < MAX_NEW) ? maxTokens : MAX_NEW;
    char piece[256];

    for (int i = 0; i < limit; i++) {
        llama_token tok = llama_sampler_sample(smpl, g_ctx, -1);

        if (i % 10 == 0) LOGI("Token %d/%d out=%zu", i, limit, output.size());

        // Stop sur token fin de génération
        if (llama_vocab_is_eog(vocab, tok)) {
            LOGI("EOG at token %d", i);
            break;
        }

        int n = llama_token_to_piece(vocab, tok, piece, sizeof(piece), 0, false);
        if (n > 0) output.append(piece, n);

        // Stop sur tokens spéciaux ChatML — on cherche seulement dans la queue récente
        // pour éviter un scan O(n) complet à chaque token.
        {
            const size_t tail_len = 15;
            const size_t start = output.size() > tail_len ? output.size() - tail_len : 0;
            const std::string tail = output.substr(start);

            auto stop_at = [&](const std::string& marker, const char* label) -> bool {
                size_t pos = output.find(marker);
                if (pos != std::string::npos) {
                    output = output.substr(0, pos);
                    LOGI("Stop: %s apres %d tokens", label, i);
                    return true;
                }
                return false;
            };

            if (tail.find("<|im_end|>")   != std::string::npos && stop_at("<|im_end|>",   "im_end"))   break;
            if (tail.find("<|im_start|>") != std::string::npos && stop_at("<|im_start|>", "im_start")) break;
            if (tail.find("\n\n")         != std::string::npos && stop_at("\n\n",          "double-saut")) break;
        }

        if (output.size() > 600) break;

        llama_batch next = llama_batch_get_one(&tok, 1);
        if (llama_decode(g_ctx, next) != 0) {
            LOGE("Decode error at step %d", i);
            break;
        }
    }

    {
        auto t_end = std::chrono::steady_clock::now();
        long ms = std::chrono::duration_cast<std::chrono::milliseconds>(t_end - t_start).count();
        LOGI("Generation done: %zu chars in %ld ms", output.size(), ms);
    }

    llama_sampler_free(smpl);

    // Trim
    while (!output.empty() && (output.front() == ' ' || output.front() == '\n' || output.front() == '\r'))
        output.erase(output.begin());
    while (!output.empty() && (output.back() == ' ' || output.back() == '\n' || output.back() == '\r'))
        output.pop_back();

    if (output.empty()) output = "Je ne trouve pas dans le cours.";

    LOGI("Response (%zu chars): %s", output.size(), output.c_str());
    return env->NewStringUTF(output.c_str());
}

// ===== FREE MODEL =====
JNIEXPORT void JNICALL
Java_com_example_flutter_1application_11_MainActivity_freeModel(
        JNIEnv* env, jobject) {
    if (g_ctx)   { llama_free(g_ctx);        g_ctx   = nullptr; }
    if (g_model) { llama_model_free(g_model); g_model = nullptr; }
    LOGI("Model freed");
}

} // extern "C"
