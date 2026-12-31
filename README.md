# 🎨 SketchChaos

A **100% free** online & local multiplayer drawing-and-guessing game for Android (Flutter APK + zero-cost Node.js WebSocket server + built-in phone Wi-Fi/Hotspot hosting).

## 📲 Download APK
- **[Download SketchChaos-v1.0-arm64.apk (17.9 MB)](https://github.com/kalaiarasan-art/sketch-chaos/raw/main/releases/SketchChaos-v1.0-arm64.apk)** *(recommended for all modern Android phones)*
- Tap the link on your Android phone to download, then open the APK and allow *Install unknown apps* if prompted.
- Pushing any `v*` tag also auto-builds universal + split APKs via GitHub Actions!

## ✨ Key Features
- **Multiple Game Modes**:
  - **Classic Blitz**: Live stroke streaming, speed bonuses, streak multipliers, close-guess *"burning hot!"* detection.
  - **Ink Sabotage**: Spend coins on *Mirror Flip*, *Fog Cloud*, *Quake Brush*, *Spin Cycle*, *Spotlight*, *Color Chaos*, or *Ink Shield*.
  - **Speed Duel**: Fast 45s rounds with high-pressure guessing.
  - **Telephone Relay (Pass & Play)**: Draw → Guess → Draw on one phone with hilarious reveal strip.
  - **Smart Bot Arena**: Instant offline play with AI bots sketching 28+ multi-stroke vector drawings live!
- **100% Free Multiplayer**:
  - **Phone Wi-Fi / Hotspot Host Mode**: Built-in `dart:io` HTTP + WebSocket server inside the APK. Friends can join via APK **or** directly in their mobile browser!
  - **Free Online Server** (`server/`): Ready to deploy free on Render.com or run locally/Termux (`npm install && npm start`).
- **Pro Drawing Studio**:
  - **12 Brushes & Core Tools**: Tapered Pen, Marker, Calligraphy, Neon Glow, Spray, Rainbow HSV, Pixel 8-bit, Dashed, Crayon, Eraser, Scanline Flood-Fill, Eyedropper.
  - **9 Shapes** (Line, Arrow, Rect, Rounded Rect, Circle, Triangle, Star, Heart, Speech Bubble) with Outline/Filled toggle.
  - **18 Scalable Stamps**, **6 Live Symmetry Modes** (up to 8x Radial Kaleidoscope), **Full HSV Color Studio**, **Zoom/Pan**, **8 Canvas Backdrops**, **Undo/Redo**, **Timelapse Replay**, **Gallery**, and **PNG Export/Share**.
- **Engagement & Progression**:
  - 10 Word Packs (320+ words incl. **Desi & India**!) + **Custom Word Pack Builder**
  - Daily Sketch Challenge + streak counter, 3 Daily Quests, 12 Achievements, 16 Avatars, XP/Levels, Titles, Live Emoji Reactions, Confetti Bursts, Synthesized Sound FX & Haptics!

## 🔨 Build From Source
```bash
flutter analyze --no-fatal-infos
flutter test
flutter build apk --release
```

## 🌐 Free Online Server
See [`server/README.md`](server/README.md) for 1-click free Render.com hosting instructions.
