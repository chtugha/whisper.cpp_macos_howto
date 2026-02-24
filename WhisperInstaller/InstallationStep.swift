import Foundation

enum StepStatus: Equatable {
    case pending
    case inProgress
    case completed
    case failed
    case skipped
}

struct InstallationStep: Identifiable, Equatable {
    let id = UUID()
    let order: Int
    let title: String
    let description: String
    let script: String
    var status: StepStatus = .pending
    var output: String = ""
    var isCancellable: Bool = true
    
    static func == (lhs: InstallationStep, rhs: InstallationStep) -> Bool {
        lhs.id == rhs.id
    }
}

extension InstallationStep {
    static func createAllSteps() -> [InstallationStep] {
        return [
            InstallationStep(
                order: 1,
                title: "Check Prerequisites",
                description: "Check if Xcode Command Line Tools are installed. If not, prompt the user to install them.",
                script: """
                # Check if xcode-select has been run
                if ! command -v clang &> /dev/null; then
                    echo "ERROR: Xcode Command Line Tools not found. Please run: xcode-select --install"
                    exit 1
                fi
                echo "Xcode Command Line Tools are installed."
                exit 0
                """,
                isCancellable: false
            ),
            InstallationStep(
                order: 2,
                title: "Install Homebrew",
                description: "Install Homebrew package manager if not already installed. Homebrew is required to install dependencies.",
                script: """
                # Check if Homebrew is installed
                if command -v brew &> /dev/null; then
                    echo "Homebrew is already installed."
                    exit 0
                fi
                
                # Install Homebrew
                /bin/bash -c "$(curl -fsSL https://raw.githubusercontent.com/Homebrew/install/HEAD/install.sh)"
                
                # Add to PATH
                echo 'eval $(/opt/homebrew/bin/brew shellenv)' >> $HOME/.zprofile
                eval $(/opt/homebrew/bin/brew shellenv)
                
                echo "Homebrew installed successfully."
                """
            ),
            InstallationStep(
                order: 3,
                title: "Install Dependencies",
                description: "Install required dependencies using Homebrew: git, cmake, wget, ninja, miniconda, ffmpeg, libomp, llvm, and lld.",
                script: """
                # Source brew shellenv if needed
                if [ -f /opt/homebrew/bin/brew ]; then
                    eval $(/opt/homebrew/bin/brew shellenv)
                fi
                
                # Update Homebrew
                brew update
                
                # Install all dependencies
                brew install git cmake wget ninja miniconda ffmpeg libomp llvm lld
                
                echo "All dependencies installed successfully."
                """
            ),
            InstallationStep(
                order: 4,
                title: "Configure LLVM Environment",
                description: "Set up LLVM environment variables for the compiler. This step detects your LLVM version and configures the appropriate paths.",
                script: """
                # Source brew shellenv if needed
                if [ -f /opt/homebrew/bin/brew ]; then
                    eval $(/opt/homebrew/bin/brew shellenv)
                fi
                
                # Get LLVM version
                LLVM_VERSION=$(ls /opt/homebrew/Cellar/llvm 2>/dev/null | sort -V | tail -n 1)
                
                if [ -z "$LLVM_VERSION" ]; then
                    echo "ERROR: LLVM not found in /opt/homebrew/Cellar/llvm"
                    exit 1
                fi
                
                echo "Detected LLVM version: $LLVM_VERSION"
                
                # Create environment setup script
                cat > $HOME/.whisper_llvm_env << EOF
                # LLVM Environment for whisper.cpp
                export CC=/opt/homebrew/Cellar/llvm/$LLVM_VERSION/bin/clang
                export CXX=/opt/homebrew/Cellar/llvm/$LLVM_VERSION/bin/clang++
                export LDFLAGS="-L/opt/homebrew/Cellar/llvm/$LLVM_VERSION/lib"
                export CPPFLAGS="-I/opt/homebrew/Cellar/llvm/$LLVM_VERSION/include"
                export SDKROOT=/Applications/Xcode.app/Contents/Developer/Platforms/MacOSX.platform/Developer/SDKs/MacOSX.sdk
                export PATH="/opt/homebrew/Cellar/llvm/$LLVM_VERSION/bin:$PATH"
                EOF
                
                # Source the environment
                source $HOME/.whisper_llvm_env
                
                # Add to zprofile
                if ! grep -q ".whisper_llvm_env" $HOME/.zprofile 2>/dev/null; then
                    echo 'if [ -f "$HOME/.whisper_llvm_env" ]; then source "$HOME/.whisper_llvm_env"; fi' >> $HOME/.zprofile
                fi
                
                echo "LLVM environment configured for version $LLVM_VERSION"
                """
            ),
            InstallationStep(
                order: 5,
                title: "Initialize Miniconda",
                description: "Initialize Miniconda for Python environment management.",
                script: """
                # Source brew shellenv if needed
                if [ -f /opt/homebrew/bin/brew ]; then
                    eval $(/opt/homebrew/bin/brew shellenv)
                fi
                
                # Initialize conda
                if [ -f /opt/homebrew/etc/profile.d/conda.sh ]; then
                    source /opt/homebrew/etc/profile.d/conda.sh
                elif [ -f ~/miniconda3/etc/profile.d/conda.sh ]; then
                    source ~/miniconda3/etc/profile.d/conda.sh
                fi
                
                # Initialize for all shells
                conda init --all
                
                echo "Miniconda initialized successfully."
                """
            ),
            InstallationStep(
                order: 6,
                title: "Clone whisper.cpp",
                description: "Download whisper.cpp from GitHub and prepare the build directory.",
                script: """
                # Source environment
                if [ -f "$HOME/.whisper_llvm_env" ]; then
                    source "$HOME/.whisper_llvm_env"
                fi
                
                # Create Whisper directory
                mkdir -p $HOME/Whisper
                cd $HOME/Whisper
                
                # Clone whisper.cpp if not already present
                if [ ! -d "whisper.cpp" ]; then
                    git clone https://github.com/ggml-org/whisper.cpp.git
                else
                    echo "whisper.cpp already exists, pulling latest..."
                    cd whisper.cpp
                    git pull
                fi
                
                echo "whisper.cpp cloned successfully."
                """
            ),
            InstallationStep(
                order: 7,
                title: "Compile whisper.cpp",
                description: "Build whisper.cpp with CoreML support using CMake and Ninja.",
                script: """
                # Source environment
                if [ -f "$HOME/.whisper_llvm_env" ]; then
                    source "$HOME/.whisper_llvm_env"
                fi
                
                cd $HOME/Whisper/whisper.cpp
                
                # Configure with CMake
                cmake -G Ninja -B build -DCMAKE_BUILD_TYPE=Release -DWHISPER_COREML=1 -DWHISPER_CCACHE=OFF
                
                # Build
                cmake --build build -j --config Release
                
                echo "whisper.cpp compiled successfully."
                """
            ),
            InstallationStep(
                order: 8,
                title: "Setup Python Environment",
                description: "Create a conda environment with Python 3.12 and install required Python packages.",
                script: """
                # Source conda
                if [ -f /opt/homebrew/etc/profile.d/conda.sh ]; then
                    source /opt/homebrew/etc/profile.d/conda.sh
                elif [ -f ~/miniconda3/etc/profile.d/conda.sh ]; then
                    source ~/miniconda3/etc/profile.d/conda.sh
                fi
                
                # Create environment if it doesn't exist
                conda create -n py312-whisper python=3.12 -y
                
                # Activate environment
                conda activate py312-whisper
                
                # Install Python packages
                pip install ane_transformers
                pip install openai-whisper
                pip install coremltools
                
                echo "Python environment setup complete."
                """
            ),
            InstallationStep(
                order: 9,
                title: "Download AI Model",
                description: "Download the GGML large-v3 model for whisper.cpp.",
                script: """
                # Source conda and LLVM environment
                if [ -f /opt/homebrew/etc/profile.d/conda.sh ]; then
                    source /opt/homebrew/etc/profile.d/conda.sh
                elif [ -f ~/miniconda3/etc/profile.d/conda.sh ]; then
                    source ~/miniconda3/etc/profile.d/conda.sh
                fi
                
                if [ -f "$HOME/.whisper_llvm_env" ]; then
                    source "$HOME/.whisper_llvm_env"
                fi
                
                cd $HOME/Whisper/whisper.cpp
                
                # Download model
                ./models/download-ggml-model.sh large-v3
                
                echo "Model downloaded successfully."
                """
            ),
            InstallationStep(
                order: 10,
                title: "Generate CoreML Model",
                description: "Generate CoreML acceleration model for improved performance on Apple Silicon.",
                script: """
                # Source conda and LLVM environment
                if [ -f /opt/homebrew/etc/profile.d/conda.sh ]; then
                    source /opt/homebrew/etc/profile.d/conda.sh
                elif [ -f ~/miniconda3/etc/profile.d/conda.sh ]; then
                    source ~/miniconda3/etc/profile.d/conda.sh
                fi
                
                if [ -f "$HOME/.whisper_llvm_env" ]; then
                    source "$HOME/.whisper_llvm_env"
                fi
                
                cd $HOME/Whisper/whisper.cpp
                
                # Generate CoreML model
                ./models/generate-coreml-model.sh large-v3
                
                echo "CoreML model generated successfully."
                """
            ),
            InstallationStep(
                order: 11,
                title: "Test Installation",
                description: "Run a test transcription to verify whisper.cpp is working correctly.",
                script: """
                # Source conda and LLVM environment
                if [ -f /opt/homebrew/etc/profile.d/conda.sh ]; then
                    source /opt/homebrew/etc/profile.d/conda.sh
                elif [ -f ~/miniconda3/etc/profile.d/conda.sh ]; then
                    source ~/miniconda3/etc/profile.d/conda.sh
                fi
                
                if [ -f "$HOME/.whisper_llvm_env" ]; then
                    source "$HOME/.whisper_llvm_env"
                fi
                
                cd $HOME/Whisper/whisper.cpp
                
                # Test with sample audio
                ./build/bin/whisper-cli -m models/ggml-large-v3.bin -f samples/jfk.wav -l auto
                
                echo "Installation test completed."
                """
            ),
            InstallationStep(
                order: 12,
                title: "Quantize Model",
                description: "Quantize the model using Q5 method for faster performance.",
                script: """
                # Source conda and LLVM environment
                if [ -f /opt/homebrew/etc/profile.d/conda.sh ]; then
                    source /opt/homebrew/etc/profile.d/conda.sh
                elif [ -f ~/miniconda3/etc/profile.d/conda.sh ]; then
                    source ~/miniconda3/etc/profile.d/conda.sh
                fi
                
                if [ -f "$HOME/.whisper_llvm_env" ]; then
                    source "$HOME/.whisper_llvm_env"
                fi
                
                cd $HOME/Whisper/whisper.cpp
                
                # Quantize model
                ./build/bin/quantize models/ggml-large-v3.bin models/ggml-large-v3-q5_0.bin q5_0
                
                # Run final test with quantized model
                ./build/bin/whisper-cli -m models/ggml-large-v3-q5_0.bin -f samples/jfk.wav -l auto
                
                echo "Model quantization complete. Installation finished!"
                """
            )
        ]
    }
}
