#!/bin/bash
set -eu
cd "$(dirname "$0")/.."
mkdir -p build
run() {
    swiftc -swift-version 6 "$@" "Tools/$name.swift" -o "build/$name"
    "build/$name"
}
name=screenshot-test
run Sources/Screenshot/Screenshot{WindowPicker,ElementPicker,Geometry,ColorSampler,ImageProcessor,Effects,Annotation,TextLayout,FileName}.swift
name=screenshot-interaction-test
run Sources/{Theme,AppLog}.swift Sources/Screenshot/Screenshot{Geometry,ElementPicker,Cursor,SelectionView}.swift
name=screenshot-ocr-test
run Sources/Screenshot/ScreenshotEffects.swift Sources/Screenshot/ScreenshotText{Layout,Recognizer}.swift
name=integration
run -D INTEGRATION_TEST Sources/*.swift Sources/Screenshot/*.swift
