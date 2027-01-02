#!/bin/bash
set -euo pipefail
[[ $(uname -m) == x86_64 ]]
xcodebuild -version
df -h .
command -v ninja || brew install ninja
git lfs install --skip-repo
GIT_LFS_SKIP_SMUDGE=1 git clone --depth=1 --branch v5.3.1 https://projects.blender.org/blender/blender.git src
test "$(git -C src rev-parse HEAD)" = 6dba84d904e6d8ed72ba6c96396bd0417bf821b5
git -C src lfs pull --exclude='tests/**'
git -C src apply --check "$PWD/intel53/amd.patch"
git -C src apply "$PWD/intel53/amd.patch"
# Experimental compatibility build using lastowl's published 5.2 Intel stack.
tag=deps-x64-c17b7766d42d6499
curl --fail --location --retry 4 "https://github.com/lastowl/intel-blender-5/releases/download/$tag/$tag.tar.gz.part-aa" -o libs.tgz
echo '9a19a3ac2730b904059b1042c27c798432fa0411919cbb4cfaa2d228bff5af0b  libs.tgz' | shasum -a 256 -c -
mkdir lib-x64
tar -xzf libs.tgz -C lib-x64
git -C lib-x64 init -q
cmake -S src -B build -G Ninja -DCMAKE_BUILD_TYPE=Release \
  -DCMAKE_OSX_ARCHITECTURES=x86_64 -DCMAKE_OSX_DEPLOYMENT_TARGET=13.0 \
  -DCMAKE_INSTALL_PREFIX="$PWD/build/bin" -DLIBDIR="$PWD/lib-x64" \
  -DWITH_CYCLES=ON -DWITH_CYCLES_DEVICE_METAL=ON -DWITH_METAL_BACKEND=ON \
  -DWITH_JOLT=OFF -DWITH_KTX=OFF -DWITH_OPENTIMELINEIO=OFF -DWITH_USD=OFF \
  -DWITH_HYDRA=OFF -DWITH_CYCLES_OSL=OFF -DWITH_LLVM=OFF -DWITH_CLANG=OFF
for option in WITH_CYCLES WITH_CYCLES_DEVICE_METAL WITH_METAL_BACKEND; do
  grep -Fx "$option:BOOL=ON" build/CMakeCache.txt
done
cmake --build build --parallel 4 --target install
app="$PWD/build/bin/Blender.app"
exe="$app/Contents/MacOS/Blender"
lipo -archs "$exe" | grep -Fx x86_64
"$exe" --version | grep -F 'Blender 5.3.1'
"$exe" -b --factory-startup --python-exit-code 5 --python-expr 'import bpy,_cycles; assert bpy.app.version == (5,3,1); print(_cycles.get_device_types())'
mkdir stage out
ditto "$app" stage/Blender.app
ln -s /Applications stage/Applications
dmg=Blender-5.3.1-Intel-AMD-experimental.dmg
# DiskImages can transiently return Resource busy after a long build.
for attempt in 1 2 3; do
  if hdiutil create -ov -srcfolder stage -format UDZO -volname 'Blender Intel AMD' "out/$dmg"; then
    break
  fi
  [[ "$attempt" -lt 3 ]] || exit 1
  sleep 5
done
hdiutil verify "out/$dmg"
cp README.md intel53/{test.py,verify.command,amd.patch,GPL-license.txt,Apache2-license.txt} out/
(cd out && shasum -a 256 "$dmg" > SHA256.txt)
