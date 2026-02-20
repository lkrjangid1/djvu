// android/src/main/cpp/djvunative.cpp
#include <jni.h>
#include <string>
#include <libdjvu/ddjvuapi.h>
#include <libdjvu/miniexp.h>
#include <android/bitmap.h>
#include <cstring>
#include <vector>

extern "C" {

// Helper function to convert JNI String to std::string
std::string jstring2string(JNIEnv* env, jstring jStr) {
    if (!jStr) {
        return "";
    }
    const char* cstr = env->GetStringUTFChars(jStr, nullptr);
    std::string str(cstr);
    env->ReleaseStringUTFChars(jStr, cstr);
    return str;
}

JNIEXPORT jint JNICALL
Java_com_example_djvu_DjvuJni_getPageCount(JNIEnv* env, jobject thiz, jstring jfilePath) {
    const char* filePath = env->GetStringUTFChars(jfilePath, nullptr);

    // Initialize DjVuDocument context
    ddjvu_context_t* ctx = ddjvu_context_create("djvu-plugin");
    ddjvu_document_t* doc = ddjvu_document_create_by_filename(ctx, filePath, TRUE);
    if (!doc) {
        ddjvu_context_release(ctx);
        env->ReleaseStringUTFChars(jfilePath, filePath);
        return 0;
    }

    // Wait for document to be ready
    while (!ddjvu_document_decoding_done(doc)) {
        ddjvu_message_wait(ctx);
    }

    // Get page count
    int pageCount = ddjvu_document_get_pagenum(doc);

    // Cleanup
    ddjvu_document_release(doc);
    ddjvu_context_release(ctx);
    env->ReleaseStringUTFChars(jfilePath, filePath);

    return pageCount;
}

JNIEXPORT jstring JNICALL
Java_com_example_djvu_DjvuJni_extractText(JNIEnv* env, jobject thiz, jstring jfilePath, jint pageNumber) {
    std::string filePath = jstring2string(env, jfilePath);

    // Initialize DjVu context and document
    ddjvu_context_t* ctx = ddjvu_context_create("djvu-plugin");
    ddjvu_document_t* doc = ddjvu_document_create_by_filename(ctx, filePath.c_str(), TRUE);

    if (!doc) {
        ddjvu_context_release(ctx);
        return env->NewStringUTF("");
    }

    // Wait for document decoding
    while (!ddjvu_document_decoding_done(doc)) {
        ddjvu_message_wait(ctx);
    }

    // Get page text
    miniexp_t pagetext = ddjvu_document_get_pagetext(doc, pageNumber, "word");
    std::string text = "";

    // Extract and concatenate text from miniexp
    if (pagetext && pagetext != miniexp_dummy) {
        // Recursively extract text from the miniexp structure
        // This is simplified - a real implementation would parse
        // the complete DjVu text structure
        if (miniexp_stringp(pagetext)) {
            text = miniexp_to_str(pagetext);
        }
    }

    // Cleanup
    ddjvu_miniexp_release(doc, pagetext);
    ddjvu_document_release(doc);
    ddjvu_context_release(ctx);

    return env->NewStringUTF(text.c_str());
}

JNIEXPORT jbyteArray JNICALL
Java_com_example_djvu_DjvuJni_renderPage(JNIEnv* env, jobject thiz, jstring jfilePath,
                                         jint pageNumber, jobject jwidth, jobject jheight) {
    std::string filePath = jstring2string(env, jfilePath);
    int requestedWidth = 0;
    int requestedHeight = 0;

    // Extract width/height if not null
    if (jwidth != nullptr) {
        jclass integerClass = env->FindClass("java/lang/Integer");
        jmethodID intValue = env->GetMethodID(integerClass, "intValue", "()I");
        requestedWidth = env->CallIntMethod(jwidth, intValue);
    }

    if (jheight != nullptr) {
        jclass integerClass = env->FindClass("java/lang/Integer");
        jmethodID intValue = env->GetMethodID(integerClass, "intValue", "()I");
        requestedHeight = env->CallIntMethod(jheight, intValue);
    }

    // Initialize DjVu context
    ddjvu_context_t* ctx = ddjvu_context_create("djvu-plugin");
    ddjvu_document_t* doc = ddjvu_document_create_by_filename(ctx, filePath.c_str(), TRUE);

    if (!doc) {
        ddjvu_context_release(ctx);
        return nullptr;
    }

    // Wait for document to be decoded
    while (!ddjvu_document_decoding_done(doc)) {
        ddjvu_message_wait(ctx);
    }

    // Get page
    ddjvu_page_t* page = ddjvu_page_create_by_pageno(doc, pageNumber);
    if (!page) {
        ddjvu_document_release(doc);
        ddjvu_context_release(ctx);
        return nullptr;
    }

    // Wait for page decoding
    while (!ddjvu_page_decoding_done(page)) {
        ddjvu_message_wait(ctx);
    }

    // Get page dimensions
    ddjvu_page_rotation_t rotation = DDJVU_ROTATE_0;
    int width = ddjvu_page_get_width(page);
    int height = ddjvu_page_get_height(page);

    // Determine render dimensions
    int renderWidth = requestedWidth > 0 ? requestedWidth : width;
    int renderHeight = requestedHeight > 0 ? requestedHeight : height;

    if (requestedWidth > 0 && requestedHeight == 0) {
        // Maintain aspect ratio
        renderHeight = (int)((double)height * renderWidth / width);
    }

    // Create render buffer
    int rowSize = renderWidth * 4; // RGBA format
    std::vector<char> buffer(rowSize * renderHeight);

    // Render page
    ddjvu_format_t* format = ddjvu_format_create(DDJVU_FORMAT_RGBMASK32, 0, NULL);
    ddjvu_format_set_row_order(format, 1);
    ddjvu_format_set_y_direction(format, 1);
    ddjvu_format_set_ditherbits(format, 32);

    ddjvu_page_render(page, DDJVU_RENDER_COLOR,
                      &ddjvu_rect_create(0, 0, width, height),
                      &ddjvu_rect_create(0, 0, renderWidth, renderHeight),
                      format, rowSize, buffer.data());

    // Convert to PNG or JPEG (simplified - in practice you'd use a library)
    // For simplicity, we'll just return the raw RGBA data
    jbyteArray result = env->NewByteArray(buffer.size());
    env->SetByteArrayRegion(result, 0, buffer.size(), (jbyte*)buffer.data());

    // Cleanup
    ddjvu_format_release(format);
    ddjvu_page_release(page);
    ddjvu_document_release(doc);
    ddjvu_context_release(ctx);

    return result;
}

JNIEXPORT jobject JNICALL
Java_com_example_djvu_DjvuJni_getMetadata(JNIEnv* env, jobject thiz, jstring jfilePath) {
    std::string filePath = jstring2string(env, jfilePath);

    // Create a HashMap to store metadata
    jclass mapClass = env->FindClass("java/util/HashMap");
    jmethodID init = env->GetMethodID(mapClass, "<init>", "()V");
    jmethodID put = env->GetMethodID(mapClass, "put",
                                     "(Ljava/lang/Object;Ljava/lang/Object;)Ljava/lang/Object;");

    jobject map = env->NewObject(mapClass, init);

    // Initialize DjVu context
    ddjvu_context_t* ctx = ddjvu_context_create("djvu-plugin");
    ddjvu_document_t* doc = ddjvu_document_create_by_filename(ctx, filePath.c_str(), TRUE);

    if (!doc) {
        ddjvu_context_release(ctx);
        return map; // Return empty map
    }

    // Wait for document to be decoded
    while (!ddjvu_document_decoding_done(doc)) {
        ddjvu_message_wait(ctx);
    }

    // Try to get document annotations
    miniexp_t annotations = ddjvu_document_get_anno(doc, 0);

    if (annotations && annotations != miniexp_dummy) {
        // Parse annotations to find metadata
        // This is simplified - you'd need a proper miniexp parser

        // Add some dummy metadata for demonstration
        jstring key = env->NewStringUTF("title");
        jstring value = env->NewStringUTF("DjVu Document");
        env->CallObjectMethod(map, put, key, value);

        // Add more metadata elements as needed
    }

    // Cleanup
    ddjvu_document_release(doc);
    ddjvu_context_release(ctx);

    return map;
}

JNIEXPORT jboolean JNICALL
Java_com_example_djvu_DjvuJni_isValidDjvu(JNIEnv* env, jobject thiz, jstring jfilePath) {
    std::string filePath = jstring2string(env, jfilePath);

    // Initialize DjVu context
    ddjvu_context_t* ctx = ddjvu_context_create("djvu-plugin");
    ddjvu_document_t* doc = ddjvu_document_create_by_filename(ctx, filePath.c_str(), TRUE);

    if (!doc) {
        ddjvu_context_release(ctx);
        return JNI_FALSE;
    }

    // Wait for document to be decoded
    while (!ddjvu_document_decoding_done(doc)) {
        ddjvu_message_wait(ctx);
    }

    // Check if the document has at least one page
    int pageCount = ddjvu_document_get_pagenum(doc);

    // Cleanup
    ddjvu_document_release(doc);
    ddjvu_context_release(ctx);

    return pageCount > 0 ? JNI_TRUE : JNI_FALSE;
}

} // extern "C"