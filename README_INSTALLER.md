# whisper.cpp macOS How-To

## Quick Install (Recommended) ✅

For an automated installation experience, use the **WhisperInstaller** macOS app:

1. Install XcodeGen: `brew install xcodegen`
2. Navigate to `WhisperInstaller/` directory
3. Run `./build.sh` to build the app
4. Open `build/Debug/WhisperInstaller.app`
5. Click "Start Installation" and wait for completion

The installer app handles all 12 steps automatically with a user-friendly interface:
- Step-by-step progress tracking
- Real-time output display
- Error handling with retry capability

---

## Manual Installation

For manual installation, please see the original [README.md](README.md) file.

### Installation Overview

The manual process involves these steps:

1. Install Xcode Command Line Tools
2. Install Homebrew
3. Install dependencies (git, cmake, ninja, miniconda, ffmpeg, llvm, lld)
4. Configure LLVM environment
5. Initialize Miniconda
6. Clone whisper.cpp from GitHub
7. Compile whisper.cpp with CMake
8. Setup Python environment
9. Download AI model (large-v3)
10. Generate CoreML model
11. Test installation
12. Quantize model for better performance

### Using whisper.cpp

After installation (manual or automatic), you can run:

```bash
cd ~/Whisper/whisper.cpp

# Test with sample audio
./build/bin/whisper-cli -m models/ggml-large-v3.bin -f samples/jfk.wav -l auto

# Or with quantized model (faster)
./build/bin/whisper-cli -m models/ggml-large-v3-q5_0.bin -f samples/jfk.wav -l auto
```
