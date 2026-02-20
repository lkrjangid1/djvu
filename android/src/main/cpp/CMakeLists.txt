# android/src/main/cpp/CMakeLists.txt
cmake_minimum_required(VERSION 3.4.1)

# Set path to DjVuLibre
set(DJVULIBRE_PATH ${CMAKE_CURRENT_SOURCE_DIR}/djvulibre)

# Include directories
include_directories(
        ${DJVULIBRE_PATH}/libdjvu
)

# Add DjVuLibre as a static library
add_library(djvulibre STATIC IMPORTED)
set_target_properties(djvulibre PROPERTIES IMPORTED_LOCATION ${DJVULIBRE_PATH}/android/${ANDROID_ABI}/libdjvulibre.a)

# Define our native library
add_library(djvunative SHARED
        djvunative.cpp
)

# Link libraries
target_link_libraries(djvunative
        djvulibre
        android
        jnigraphics
        log
)