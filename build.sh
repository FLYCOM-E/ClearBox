#!/bin/env sh
set -e

if [ ! -d "$ANDROID_NDK_HOME" ]; then
    printf "  Failed: \$ANDROID_NDK_HOME is space. \n"
    exit 1
fi
if [ "$TARGET_API" = "" ]; then
    printf "  Failed: \$TARGET_API is space. \n"
    exit 1
fi

export module_dir="ModuleFiles"
export app_dir="AppSource"
export tui_dir="TuiSource"
export file_config="FileConfigs"
export app_config="AppConfigs"
export white_lists="WhiteLists"
export storage_config="StorageConfigs"
export lang_config="LangConfigs"
TARGET_LIST="
aarch64-linux-android:arm64
armv7a-linux-androideabi:arm
x86_64-linux-android:x64
"
target_name="$(ls $ANDROID_NDK_HOME/toolchains/llvm/prebuilt/ | head -1)"

if [ "$1" = "-build-apk" ] || [ "$1" = "--build-apk" ]; then
    if [ "$2" = "" ]; then
        printf "  BUILD APK \t\t debug \n"
    else
        printf "  BUILD APK \t\t $2 \n"
    fi
    
    cd "$app_dir"
    chmod +x ./gradlew
    if [ "$2" = "release" ]; then
        ./gradlew assembleRelease --no-daemon
    else
        ./gradlew assembleDebug --no-daemon
    fi
    cd ..
fi

echo "$TARGET_LIST" | while IFS=':' read -r abi abi_name; do
    [ -z "$abi" ] && continue
    printf "  BUILD ELF \t $abi_name \n"
    
    export NDKTOOL="$ANDROID_NDK_HOME/toolchains/llvm/prebuilt/$target_name"
    export CC="$NDKTOOL/bin/${abi}${TARGET_API}-clang"
    export AR="$NDKTOOL/bin/llvm-ar"
    export STRIP="$NDKTOOL/bin/llvm-strip"
    export CFLAGS="-target ${abi}${TARGET_API} -fPIC -D__ANDROID_API__=$TARGET_API"
    export CXXFLAGS="$CFLAGS"
    export LDFLAGS="-target ${abi}${TARGET_API}"
    
    make -j$(nproc) # ERROR: top set -e
    
    mkdir -p "$module_dir/bin/$abi_name"
    cp "$module_dir/clearbox" "$module_dir/bin/$abi_name/clearbox"
    
    make clean
done

printf "  ZIP \t ClearBox_$TARGET_API.zip \n"

find "$app_dir" -name "*.apk" -exec cp {} "$module_dir/ClearBox.apk" \;
cp "$module_dir/system/bin/ClearBox" ./ClearBox.bak
cp "$tui_dir/Main.bash" "$module_dir/system/bin/ClearBox"
cp -r "$lang_config" "$module_dir/LANG"
cp -r "$app_config" "$module_dir/"
cp -r "$storage_config" "$module_dir/"
cp -r "$file_config" "$module_dir/"
cp -r "$white_lists" "$module_dir/"

cd "$module_dir"
zip -rq ../"ClearBox_$TARGET_API.zip" *
cd -

rm -f "$module_dir/ClearBox.apk"
mv ./ClearBox.bak "$module_dir/system/bin/ClearBox"
rm -r "$module_dir/LANG"
rm -r "$module_dir/$app_config"
rm -r "$module_dir/$storage_config"
rm -r "$module_dir/$file_config"
rm -r "$module_dir/$white_lists"
rm -r "$module_dir/bin"
