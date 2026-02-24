# WhisperInstaller

A macOS installer app that automates the installation of [whisper.cpp](https://github.com/ggerganov/whisper.cpp) following the steps from the original README.

## Features

- **Automated Installation**: Installs all dependencies automatically
- **Step-by-Step Progress**: Visual progress tracking through 12 installation steps
- **User-Friendly UI**: Clean interface showing current status and output
- **Error Handling**: Clear error messages if any step fails
- **Resume Support**: Can resume from failed steps

## Installation Steps

The installer performs the following steps:

1. **Check Prerequisites** - Verify Xcode Command Line Tools
2. **Install Homebrew** - Package manager installation
3. **Install Dependencies** - git, cmake, wget, ninja, miniconda, ffmpeg, llvm, lld
4. **Configure LLVM Environment** - Set up compiler variables
5. **Initialize Miniconda** - Python environment setup
6. **Clone whisper.cpp** - Download from GitHub
7. **Compile whisper.cpp** - Build with CoreML support
8. **Setup Python Environment** - Install Python packages
9. **Download AI Model** - Get the large-v3 model
10. **Generate CoreML Model** - Apple Silicon acceleration
11. **Test Installation** - Run test transcription
12. **Quantize Model** - Optimize for performance

## Requirements

- macOS 13.0 or later
- Apple Silicon (M1/M2/M3) Mac
- Administrator privileges for installation

## Building the App

### Prerequisites

1. Install [XcodeGen](https://github.com/yonaskolb/XcodeGen):

```bash
brew install xcodegen
```

### Build Steps

1. Navigate to the WhisperInstaller directory:

```bash
cd WhisperInstaller
```

2. Run the build script:

```bash
chmod +x build.sh
./build.sh
```

3. The app will be built to `build/Debug/WhisperInstaller.app`

## Running the App

After building, run the installer:

```bash
open build/Debug/WhisperInstaller.app
```

Or simply double-click the app in Finder.

## Usage

1. Launch the WhisperInstaller app
2. Click **Start Installation** to begin
3. Watch the installation progress in the sidebar
4. View detailed output in the right panel
5. If prompted for passwords, enter your admin credentials
6. Wait for completion (this may take 10-30 minutes depending on network speed)
7. Once complete, whisper.cpp will be ready to use in `~/Whisper/whisper.cpp`

## Testing whisper.cpp

After installation, you can test whisper.cpp with:

```bash
cd ~/Whisper/whisper.cpp
./build/bin/whisper-cli -m models/ggml-large-v3.bin -f samples/jfk.wav -l auto
```

Or with the quantized model:

```bash
./build/bin/whisper-cli -m models/ggml-large-v3-q5_0.bin -f samples/jfk.wav -l auto
```

## Troubleshooting

- **Xcode Command Line Tools**: If Step 1 fails, run `xcode-select --install` manually
- **Homebrew Issues**: Ensure Homebrew is properly installed and in PATH
- **LLVM Version**: The script automatically detects your LLVM version
- **Model Download Fails**: Check your internet connection and try again

## Notes

- The installer requires an internet connection to download dependencies and models
- Total download size is approximately 3GB for the AI model
- Installation time varies based on your internet speed and Mac performance
- Some steps may require administrator password authentication
