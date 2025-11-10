//
//  LogAnalyzerViewModel.swift
//  Log Analyzer
//
//  Created by Aneeka Patel on 11/9/25.
//
import Foundation
import Combine

@MainActor
final class LogAnalyzerViewModel: ObservableObject {
    @Published var logText: String = ""
    @Published var isLoading: Bool = false
    @Published var analysis: LogAnalysis?
    @Published var errorMessage: String?
    @Published var streamingSummary: String = ""
    @Published var copySuccess: Bool = false
    
    private let openAIService = OpenAIService()
    
    func streamAnalyze(logText: String) {
        streamingSummary = ""  // clear any old output
        analysis = nil          // clear old structured data
        errorMessage = nil
        isLoading = true

        Task {
            do {
                for await token in openAIService.streamAnalyzeLog(logText) {
                    await MainActor.run {
                        self.streamingSummary += token
                    }
                }

                let structured = try await openAIService.getStructuredLogAnalysis(logText)
                await MainActor.run {
                    self.analysis = structured
                }
            } catch {
                await MainActor.run {
                    self.errorMessage = error.localizedDescription
                }
            }

            // 3️⃣ Done
            await MainActor.run {
                self.isLoading = false
            }
        }
    }

    func clear() {
        logText = ""
        analysis = nil
        errorMessage = nil
    }
}

