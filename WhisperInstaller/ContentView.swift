import SwiftUI

struct ContentView: View {
    @StateObject private var installer = InstallationManager()
    @State private var showCompletionAlert = false
    
    var body: some View {
        VStack(spacing: 0) {
            // Header
            headerView
            
            // Main content
            HStack(spacing: 0) {
                // Steps sidebar
                stepsSidebar
                
                Divider()
                
                // Details panel
                detailsPanel
            }
            
            Divider()
            
            // Footer with controls
            footerView
        }
        .frame(minWidth: 800, minHeight: 600)
        .background(Color(nsColor: .windowBackgroundColor))
        .alert("Installation Complete!", isPresented: $showCompletionAlert) {
            Button("OK") {
                NSApplication.shared.terminate(nil)
            }
        } message: {
            Text("Whisper.cpp has been successfully installed and is ready to use!")
        }
        .onChange(of: installer.isComplete) { _, isComplete in
            if isComplete {
                showCompletionAlert = true
            }
        }
    }
    
    private var headerView: some View {
        HStack {
            Image(systemName: "waveform.circle.fill")
                .font(.system(size: 40))
                .foregroundStyle(.blue)
            
            VStack(alignment: .leading, spacing: 2) {
                Text("Whisper.cpp Installer")
                    .font(.title2)
                    .fontWeight(.semibold)
                Text("Automated installation for macOS")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
            }
            
            Spacer()
            
            if installer.isInstalling {
                ProgressView()
                    .scaleEffect(0.8)
            }
        }
        .padding(.horizontal, 20)
        .padding(.vertical, 16)
        .background(Color(nsColor: .controlBackgroundColor))
    }
    
    private var stepsSidebar: some View {
        VStack(alignment: .leading, spacing: 8) {
            ForEach(Array(installer.steps.enumerated()), id: \.element.id) { index, step in
                StepRowView(
                    step: step,
                    isCurrentStep: installer.currentStepIndex == index,
                    isCompleted: step.status == .completed
                )
                .onTapGesture {
                    if step.status == .completed || installer.currentStepIndex == index {
                        installer.selectStep(index)
                    }
                }
            }
            
            Spacer()
        }
        .padding(.vertical, 16)
        .frame(width: 280)
        .background(Color(nsColor: .controlBackgroundColor).opacity(0.5))
    }
    
    private var detailsPanel: some View {
        VStack(alignment: .leading, spacing: 16) {
            if let selectedStep = installer.selectedStep {
                Text(selectedStep.title)
                    .font(.title2)
                    .fontWeight(.semibold)
                
                Text(selectedStep.description)
                    .font(.body)
                    .foregroundStyle(.secondary)
                    .fixedSize(horizontal: false, vertical: true)
                
                if selectedStep.status == .inProgress {
                    VStack(alignment: .leading, spacing: 8) {
                        ProgressView()
                            .progressViewStyle(.linear)
                        
                        Text(selectedStep.output)
                            .font(.system(.caption, design: .monospaced))
                            .foregroundStyle(.secondary)
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .padding(8)
                            .background(Color(nsColor: .textBackgroundColor))
                            .cornerRadius(6)
                    }
                    .padding(.top, 16)
                } else if selectedStep.status == .failed {
                    VStack(alignment: .leading, spacing: 8) {
                        Label("Installation Failed", systemImage: "exclamationmark.triangle.fill")
                            .foregroundStyle(.red)
                            .fontWeight(.medium)
                        
                        Text(selectedStep.output)
                            .font(.system(.caption, design: .monospaced))
                            .foregroundStyle(.secondary)
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .padding(8)
                            .background(Color(nsColor: .textBackgroundColor))
                            .cornerRadius(6)
                    }
                    .padding(.top, 16)
                } else if selectedStep.status == .completed {
                    Label("Completed Successfully", systemImage: "checkmark.circle.fill")
                        .foregroundStyle(.green)
                        .fontWeight(.medium)
                        .padding(.top, 16)
                }
            } else {
                Text("Select a step to view details")
                    .foregroundStyle(.secondary)
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
            }
            
            Spacer()
        }
        .padding(20)
    }
    
    private var footerView: some View {
        HStack {
            Text("Total Progress: \(installer.overallProgress)%")
                .font(.subheadline)
                .foregroundStyle(.secondary)
            
            ProgressView(value: Double(installer.overallProgress), total: 100)
                .frame(width: 200)
            
            Spacer()
            
            if installer.isInstalling {
                Button("Cancel") {
                    installer.cancelInstallation()
                }
                .disabled(installer.currentStep?.isCancellable == false)
            } else if installer.isComplete {
                Button("Quit") {
                    NSApplication.shared.terminate(nil)
                }
                .keyboardShortcut(.defaultAction)
            } else {
                Button("Start Installation") {
                    installer.startInstallation()
                }
                .keyboardShortcut(.defaultAction)
                .disabled(installer.steps.contains { $0.status == .failed })
            }
        }
        .padding(.horizontal, 20)
        .padding(.vertical, 12)
        .background(Color(nsColor: .controlBackgroundColor))
    }
}

struct StepRowView: View {
    let step: InstallationStep
    let isCurrentStep: Bool
    let isCompleted: Bool
    
    var body: some View {
        HStack(spacing: 12) {
            // Status icon
            ZStack {
                Circle()
                    .fill(statusColor)
                    .frame(width: 24, height: 24)
                
                if isCompleted {
                    Image(systemName: "checkmark")
                        .font(.system(size: 12, weight: .bold))
                        .foregroundStyle(.white)
                } else if isCurrentStep {
                    ProgressView()
                        .scaleEffect(0.5)
                        .tint(.white)
                } else {
                    Text("\(step.order)")
                        .font(.system(size: 11, weight: .semibold))
                        .foregroundStyle(.white)
                }
            }
            
            // Step title
            Text(step.title)
                .font(.system(size: 13, weight: isCurrentStep ? .semibold : .regular))
                .foregroundStyle(isCurrentStep ? .primary : .secondary)
                .lineLimit(1)
            
            Spacer()
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 8)
        .background(
            RoundedRectangle(cornerRadius: 6)
                .fill(isCurrentStep ? Color.accentColor.opacity(0.15) : Color.clear)
        )
        .padding(.horizontal, 8)
    }
    
    private var statusColor: Color {
        if isCompleted {
            return .green
        } else if step.status == .failed {
            return .red
        } else if isCurrentStep {
            return .blue
        } else {
            return Color(nsColor: .separatorColor)
        }
    }
}

#Preview {
    ContentView()
}
