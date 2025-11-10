//
//  ContentView.swift
//  Log Analyzer
//
//  Created by Aneeka Patel on 11/9/25.
//

import SwiftUI

struct ContentView: View {
    @StateObject private var viewModel = LogAnalyzerViewModel()
    
    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 24) {
                
                // Header
                Text("OpenAI Log Analyzer")
                    .font(.largeTitle)
                    .bold()
                    .padding(.top, 16)
                
                // Input section
                VStack(alignment: .leading, spacing: 12) {
                    Text("Input Logs")
                        .font(.headline)
                    
                    TextEditor(text: $viewModel.logText)
                        .frame(minHeight: 150, maxHeight: 200)
                        .padding(10)
                        .background(Color(.systemGray6))
                        .cornerRadius(8)
                        .overlay(
                            RoundedRectangle(cornerRadius: 8)
                                .stroke(Color.gray.opacity(0.3), lineWidth: 1)
                        )
                    
                    Button(action: {
                        viewModel.streamAnalyze(logText: viewModel.logText)
                    }) {
                        if viewModel.isLoading {
                            HStack(spacing: 6) {
                                ProgressView()
                                    .progressViewStyle(CircularProgressViewStyle(tint: .white))
                                Text("Analyzing...")
                            }
                        } else {
                            Text("Analyze")
                                .tint(viewModel.isLoading ? .gray : .blue)
                                .disabled(viewModel.isLoading || viewModel.logText.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
                        }
                    }
                    
                    .buttonStyle(.borderedProminent)
                    .cornerRadius(8)
                    
                    Button(action: {
                        let fullText = viewModel.streamingSummary + "\n\n" +
                            """
                            Info: \(viewModel.analysis?.infoCount ?? 0)
                            Warn: \(viewModel.analysis?.warnCount ?? 0)
                            Error: \(viewModel.analysis?.errorCount ?? 0)
                            Top Errors: \(viewModel.analysis?.topErrors.joined(separator: ", ") ?? "None")
                            """

                        UIPasteboard.general.string = fullText
                        viewModel.copySuccess = true

                        // Automatically hide confirmation after 2 seconds
                        DispatchQueue.main.asyncAfter(deadline: .now() + 2) {
                            viewModel.copySuccess = false
                        }
                    }) {
                        Label("Copy Summary", systemImage: "doc.on.doc")
                            .fontWeight(.medium)
                    }
                    .buttonStyle(.bordered)
                    .tint(.gray)
                    .disabled(viewModel.streamingSummary.isEmpty)
                    
                    if viewModel.copySuccess {
                        Text("✅ Copied to clipboard")
                            .font(.footnote)
                            .foregroundColor(.green)
                            .transition(.opacity)
                            .animation(.easeInOut, value: viewModel.copySuccess)
                    }
                    
                }
                
                // Output section
                VStack(alignment: .leading, spacing: 12) {
                    Text("Analysis Results")
                        .font(.headline)

                    ScrollViewReader { proxy in
                        ScrollView {
                            VStack(alignment: .leading, spacing: 8) {
                                // Streamed content
                                if !viewModel.streamingSummary.isEmpty {
                                    Text(viewModel.streamingSummary)
                                        .font(.body)
                                        .padding(.bottom, 12)
                                        .animation(.easeInOut, value: viewModel.streamingSummary)
                                }

                                // Structured output appended below the stream
                                if let analysis = viewModel.analysis {
                                    Divider().padding(.vertical, 4)

                                    Text("Summary Statistics")
                                        .font(.headline)
                                        .padding(.bottom, 4)

                                    HStack {
                                        Text("✅ Info: \(analysis.infoCount)")
                                        Text("⚠️ Warn: \(analysis.warnCount)")
                                        Text("❌ Error: \(analysis.errorCount)")
                                    }
                                    .font(.subheadline)
                                    .padding(.bottom, 6)

                                    if !analysis.topErrors.isEmpty {
                                        Text("Top Errors:")
                                            .font(.subheadline)
                                            .bold()
                                        ForEach(analysis.topErrors, id: \.self) { error in
                                            Text("• \(error)")
                                                .font(.subheadline)
                                        }
                                    }
                                }
                            }
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .padding()
                        }
                        .frame(maxHeight: 1000)
                        .background(Color(.systemGray6))
                        .cornerRadius(8)
                        .overlay(
                            RoundedRectangle(cornerRadius: 8)
                                .stroke(Color.gray.opacity(0.3), lineWidth: 1)
                        )
                    }
                }
            }
            .padding(.horizontal, 24)
            .padding(.bottom, 40)
        }
    }
}
