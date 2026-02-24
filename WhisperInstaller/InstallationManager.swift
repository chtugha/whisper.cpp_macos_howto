import Foundation
import Combine
import AppKit

@MainActor
class InstallationManager: ObservableObject {
    @Published var steps: [InstallationStep] = []
    @Published var currentStepIndex: Int = 0
    @Published var selectedStepIndex: Int? = nil
    @Published var isInstalling: Bool = false
    @Published var isComplete: Bool = false
    
    private var currentProcess: Process?
    private var isCancelled: Bool = false
    
    var selectedStep: InstallationStep? {
        guard let index = selectedStepIndex else { return nil }
        return steps[safe: index]
    }
    
    var currentStep: InstallationStep? {
        return steps[safe: currentStepIndex]
    }
    
    var overallProgress: Int {
        let completedSteps = steps.filter { $0.status == .completed }.count
        return Int((Double(completedSteps) / Double(steps.count)) * 100)
    }
    
    init() {
        self.steps = InstallationStep.createAllSteps()
        self.selectedStepIndex = 0
    }
    
    func selectStep(_ index: Int) {
        selectedStepIndex = index
    }
    
    func startInstallation() {
        guard !isInstalling else { return }
        
        isCancelled = false
        isInstalling = true
        
        Task {
            await runInstallation()
        }
    }
    
    func cancelInstallation() {
        isCancelled = true
        currentProcess?.terminate()
        currentProcess = nil
    }
    
    private func runInstallation() async {
        // Start from beginning or continue from failed step
        var startIndex = 0
        for (index, step) in steps.enumerated() {
            if step.status == .failed {
                startIndex = index
                break
            } else if step.status == .pending && index > 0 && steps[index - 1].status == .completed {
                startIndex = index
            }
        }
        
        for i in startIndex..<steps.count {
            guard !isCancelled else {
                steps[currentStepIndex].status = .pending
                isInstalling = false
                return
            }
            
            currentStepIndex = i
            selectedStepIndex = i
            
            await executeStep(i)
            
            // Check if step failed
            if steps[i].status == .failed && !isCancelled {
                isInstalling = false
                return
            }
            
            // Small delay between steps
            try? await Task.sleep(nanoseconds: 500_000_000)
        }
        
        isComplete = true
        isInstalling = false
    }
    
    private func executeStep(_ index: Int) async {
        let step = steps[index]
        
        // Update status to in progress
        steps[index].status = .inProgress
        steps[index].output = ""
        
        // Execute the script
        let result = await runScript(step.script)
        
        // Update status based on result
        if isCancelled {
            steps[index].status = .pending
        } else if result.success {
            steps[index].status = .completed
            steps[index].output = result.output
        } else {
            steps[index].status = .failed
            steps[index].output = result.output
        }
    }
    
    private func runScript(_ script: String) async -> (success: Bool, output: String) {
        return await withCheckedContinuation { continuation in
            let process = Process()
            let pipe = Pipe()
            
            self.currentProcess = process
            
            process.executableURL = URL(fileURLWithPath: "/bin/zsh")
            process.arguments = ["-c", script]
            process.standardOutput = pipe
            process.standardError = pipe
            
            // Set up environment
            var environment = ProcessInfo.processInfo.environment
            if let home = environment["HOME"] {
                environment["HOME"] = home
            }
            process.environment = environment
            
            var outputData = Data()
            
            // Read output asynchronously
            pipe.fileHandleForReading.readabilityHandler = { handle in
                let data = handle.availableData
                if !data.isEmpty {
                    outputData.append(data)
                    
                    // Update UI with current output
                    let output = String(data: outputData, encoding: .utf8) ?? ""
                    Task { @MainActor in
                        self.steps[self.currentStepIndex].output = output
                    }
                }
            }
            
            process.terminationHandler = { [weak self] process in
                pipe.fileHandleForReading.readabilityHandler = nil
                
                // Get any remaining output
                let remainingData = pipe.fileHandleForReading.readDataToEndOfFile()
                if !remainingData.isEmpty {
                    outputData.append(remainingData)
                }
                
                let output = String(data: outputData, encoding: .utf8) ?? ""
                let success = process.terminationStatus == 0
                
                Task { @MainActor in
                    self?.currentProcess = nil
                    continuation.resume(returning: (success, output))
                }
            }
            
            do {
                try process.run()
            } catch {
                Task { @MainActor in
                    continuation.resume(returning: (false, "Failed to run script: \(error.localizedDescription)"))
                }
            }
        }
    }
}

// Safe array access
extension Array {
    subscript(safe index: Int) -> Element? {
        return indices.contains(index) ? self[index] : nil
    }
}
