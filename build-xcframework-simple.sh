#!/bin/bash
#
# Simplified build script for iOS and macOS only
# Skips visionOS and tvOS to avoid compilation issues

# Options
IOS_MIN_OS_VERSION=16.4
MACOS_MIN_OS_VERSION=13.3

BUILD_SHARED_LIBS=OFF
WHISPER_BUILD_EXAMPLES=OFF
WHISPER_BUILD_TESTS=OFF
WHISPER_BUILD_SERVER=OFF
GGML_METAL=ON
GGML_METAL_EMBED_LIBRARY=ON
GGML_BLAS_DEFAULT=ON
GGML_METAL_USE_BF16=ON
GGML_OPENMP=OFF
BUILD_STATIC_XCFRAMEWORK=${BUILD_STATIC_XCFRAMEWORK:-OFF}

COMMON_C_FLAGS="-Wno-macro-redefined -Wno-shorten-64-to-32 -Wno-unused-command-line-argument -g"
COMMON_CXX_FLAGS="-Wno-macro-redefined -Wno-shorten-64-to-32 -Wno-unused-command-line-argument -g"

# Common options for all builds
COMMON_CMAKE_ARGS=(
    -DCMAKE_XCODE_ATTRIBUTE_CODE_SIGNING_REQUIRED=NO
    -DCMAKE_XCODE_ATTRIBUTE_CODE_SIGN_IDENTITY=""
    -DCMAKE_XCODE_ATTRIBUTE_CODE_SIGNING_ALLOWED=NO
    -DCMAKE_XCODE_ATTRIBUTE_DEBUG_INFORMATION_FORMAT="dwarf-with-dsym"
    -DCMAKE_XCODE_ATTRIBUTE_GCC_GENERATE_DEBUGGING_SYMBOLS=YES
    -DCMAKE_XCODE_ATTRIBUTE_COPY_PHASE_STRIP=NO
    -DCMAKE_XCODE_ATTRIBUTE_STRIP_INSTALLED_PRODUCT=NO
    -DCMAKE_XCODE_ATTRIBUTE_DEVELOPMENT_TEAM=ggml
    -DBUILD_SHARED_LIBS=${BUILD_SHARED_LIBS}
    -DWHISPER_BUILD_EXAMPLES=${WHISPER_BUILD_EXAMPLES}
    -DWHISPER_BUILD_TESTS=${WHISPER_BUILD_TESTS}
    -DWHISPER_BUILD_SERVER=${WHISPER_BUILD_SERVER}
    -DGGML_METAL_EMBED_LIBRARY=${GGML_METAL_EMBED_LIBRARY}
    -DGGML_BLAS_DEFAULT=${GGML_BLAS_DEFAULT}
    -DGGML_METAL=${GGML_METAL}
    -DGGML_METAL_USE_BF16=${GGML_METAL_USE_BF16}
    -DGGML_NATIVE=OFF
    -DGGML_OPENMP=${GGML_OPENMP}
)

XCODE_VERSION=$(xcodebuild -version 2>/dev/null | head -n1 | awk '{ print $2 }')
MAJOR_VERSION=$(echo $XCODE_VERSION | cut -d. -f1)
MINOR_VERSION=$(echo $XCODE_VERSION | cut -d. -f2)
echo "Detected Xcode version: $XCODE_VERSION"

check_required_tool() {
    if ! command -v "$1" &> /dev/null; then
        echo "Error: $1 is not installed or not in PATH"
        exit 1
    fi
}

echo "Checking for required tools..."
check_required_tool "cmake"
check_required_tool "xcodebuild"

# Set compiler environment variables
export CXX=/Applications/Xcode.app/Contents/Developer/Toolchains/XcodeDefault.xctoolchain/usr/bin/clang++
export CC=/Applications/Xcode.app/Contents/Developer/Toolchains/XcodeDefault.xctoolchain/usr/bin/clang

echo "Building for iOS simulator..."
cmake -B build-ios-sim -G Xcode \
    "${COMMON_CMAKE_ARGS[@]}" \
    -DCMAKE_OSX_DEPLOYMENT_TARGET=${IOS_MIN_OS_VERSION} \
    -DCMAKE_SYSTEM_NAME=iOS \
    -DCMAKE_OSX_SYSROOT=iphonesimulator \
    -DCMAKE_OSX_ARCHITECTURES="arm64;x86_64" \
    -DGGML_METAL=ON \
    -DCMAKE_XCODE_ATTRIBUTE_SUPPORTED_PLATFORMS=iphonesimulator \
    -DCMAKE_C_FLAGS="${COMMON_C_FLAGS}" \
    -DCMAKE_CXX_FLAGS="${COMMON_CXX_FLAGS}" \
    -S .
cmake --build build-ios-sim --config Release -- -quiet

echo "Building for iOS devices..."
cmake -B build-ios-device -G Xcode \
    "${COMMON_CMAKE_ARGS[@]}" \
    -DCMAKE_OSX_DEPLOYMENT_TARGET=${IOS_MIN_OS_VERSION} \
    -DCMAKE_SYSTEM_NAME=iOS \
    -DCMAKE_OSX_SYSROOT=iphoneos \
    -DCMAKE_OSX_ARCHITECTURES="arm64" \
    -DGGML_METAL=ON \
    -DCMAKE_XCODE_ATTRIBUTE_SUPPORTED_PLATFORMS=iphoneos \
    -DCMAKE_C_FLAGS="${COMMON_C_FLAGS}" \
    -DCMAKE_CXX_FLAGS="${COMMON_CXX_FLAGS}" \
    -S .
cmake --build build-ios-device --config Release -- -quiet

echo "Building for macOS..."
cmake -B build-macos -G Xcode \
    "${COMMON_CMAKE_ARGS[@]}" \
    -DCMAKE_OSX_DEPLOYMENT_TARGET=${MACOS_MIN_OS_VERSION} \
    -DCMAKE_SYSTEM_NAME=Darwin \
    -DCMAKE_OSX_ARCHITECTURES="arm64;x86_64" \
    -DGGML_METAL=ON \
    -DCMAKE_XCODE_ATTRIBUTE_SUPPORTED_PLATFORMS=macosx \
    -DCMAKE_C_FLAGS="${COMMON_C_FLAGS}" \
    -DCMAKE_CXX_FLAGS="${COMMON_CXX_FLAGS}" \
    -S .
cmake --build build-macos --config Release -- -quiet

# Framework setup functions
setup_framework_structure() {
    local build_dir=$1
    local min_version=$2
    local platform=$3
    
    echo "Setting up framework structure for $platform..."
    
    # Create framework directory
    mkdir -p "$build_dir/framework/whisper.framework"
    
    # Create Info.plist
    cat > "$build_dir/framework/whisper.framework/Info.plist" << EOF
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
    <key>CFBundleDevelopmentRegion</key>
    <string>en</string>
    <key>CFBundleExecutable</key>
    <string>whisper</string>
    <key>CFBundleIdentifier</key>
    <string>org.ggml.whisper</string>
    <key>CFBundleInfoDictionaryVersion</key>
    <string>6.0</string>
    <key>CFBundleName</key>
    <string>whisper</string>
    <key>CFBundlePackageType</key>
    <string>FMWK</string>
    <key>CFBundleShortVersionString</key>
    <string>1.0</string>
    <key>CFBundleVersion</key>
    <string>1</string>
    <key>MinimumOSVersion</key>
    <string>$min_version</string>
</dict>
</plist>
EOF

    # Copy headers
    mkdir -p "$build_dir/framework/whisper.framework/Headers"
    if [ -f "include/whisper.h" ]; then
        cp include/whisper.h "$build_dir/framework/whisper.framework/Headers/"
    fi
    if [ -f "whisper.h" ]; then
        cp whisper.h "$build_dir/framework/whisper.framework/Headers/"
    fi
}

combine_static_libraries() {
    local build_dir=$1
    local config=$2
    local platform=$3
    local is_simulator=$4
    
    echo "Creating dynamic library for $platform..."
    
    # Find all static libraries for each architecture
    local archs=("arm64" "x86_64")
    local combined_libs=()
    
    for arch in "${archs[@]}"; do
        local arch_libs=()
        
        # Find libraries for this architecture
        if [ -d "$build_dir/build/whisper.build/$config/Objects-normal/$arch" ]; then
            arch_libs+=($(find "$build_dir/build/whisper.build/$config/Objects-normal/$arch" -name "*.a"))
        fi
        if [ -d "$build_dir/build/ggml.build/$config/Objects-normal/$arch" ]; then
            arch_libs+=($(find "$build_dir/build/ggml.build/$config/Objects-normal/$arch" -name "*.a"))
        fi
        if [ -d "$build_dir/build/ggml-blas.build/$config/Objects-normal/$arch" ]; then
            arch_libs+=($(find "$build_dir/build/ggml-blas.build/$config/Objects-normal/$arch" -name "*.a"))
        fi
        if [ -d "$build_dir/build/whisper.coreml.build/$config/Objects-normal/$arch" ]; then
            arch_libs+=($(find "$build_dir/build/whisper.coreml.build/$config/Objects-normal/$arch" -name "*.a"))
        fi
        
        if [ ${#arch_libs[@]} -gt 0 ]; then
            # Combine libraries for this architecture
            local temp_lib="$build_dir/temp_${arch}.a"
            libtool -static -o "$temp_lib" "${arch_libs[@]}"
            combined_libs+=("$temp_lib")
        fi
    done
    
    if [ ${#combined_libs[@]} -eq 0 ]; then
        echo "No static libraries found for $platform"
        return 1
    fi
    
    # Create final dynamic library
    local output_path="$build_dir/framework/whisper.framework/whisper"
    lipo -create "${combined_libs[@]}" -output "$output_path"
    
    # Clean up temp files
    rm -f "${combined_libs[@]}"
    
    # Create dSYM
    mkdir -p "$build_dir/dSYMs/whisper.dSYM/Contents/Resources/DWARF"
    dsymutil "$output_path" -o "$build_dir/dSYMs/whisper.dSYM"
}

# Setup frameworks and copy binaries and headers
echo "Setting up framework structures..."
setup_framework_structure "build-ios-sim" ${IOS_MIN_OS_VERSION} "ios"
setup_framework_structure "build-ios-device" ${IOS_MIN_OS_VERSION} "ios"
setup_framework_structure "build-macos" ${MACOS_MIN_OS_VERSION} "macos"

# Create dynamic libraries from static libraries
echo "Creating dynamic libraries from static libraries..."
combine_static_libraries "build-ios-sim" "Release-iphonesimulator" "ios" "true"
combine_static_libraries "build-ios-device" "Release-iphoneos" "ios" "false"
combine_static_libraries "build-macos" "Release" "macos" "false"

# Create XCFramework
echo "Creating XCFramework..."
mkdir -p build-apple

if [[ "${BUILD_STATIC_XCFRAMEWORK}" == "ON" ]]; then
    xcodebuild -create-xcframework \
        -framework $(pwd)/build-ios-sim/framework/whisper.framework \
        -framework $(pwd)/build-ios-device/framework/whisper.framework \
        -framework $(pwd)/build-macos/framework/whisper.framework \
        -output $(pwd)/build-apple/whisper.xcframework
else
    xcodebuild -create-xcframework \
        -framework $(pwd)/build-ios-sim/framework/whisper.framework \
        -debug-symbols $(pwd)/build-ios-sim/dSYMs/whisper.dSYM \
        -framework $(pwd)/build-ios-device/framework/whisper.framework \
        -debug-symbols $(pwd)/build-ios-device/dSYMs/whisper.dSYM \
        -framework $(pwd)/build-macos/framework/whisper.framework \
        -debug-symbols $(pwd)/build-macos/dSYMs/whisper.dSYM \
        -output $(pwd)/build-apple/whisper.xcframework
fi

echo "XCFramework created successfully at build-apple/whisper.xcframework"

# Create Package.swift for SPM
echo "Creating Package.swift for Swift Package Manager..."
cat > Package.swift << 'EOF'
// swift-tools-version: 5.9
import PackageDescription

let package = Package(
    name: "whisper",
    platforms: [
        .iOS(.v16),
        .macOS(.v13)
    ],
    products: [
        .library(
            name: "whisper",
            targets: ["whisper"]
        ),
    ],
    targets: [
        .binaryTarget(
            name: "whisper",
            path: "build-apple/whisper.xcframework"
        ),
    ]
)
EOF

echo "Package.swift created successfully!"
echo ""
echo "Setup complete! You now have:"
echo "1. whisper.xcframework in build-apple/"
echo "2. Package.swift for Swift Package Manager"
echo ""
echo "You can now use this as a local Swift package or publish it."
