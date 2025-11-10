//
//  OpenAIService.swift
//  Log Analyzer
//
//  Created by Aneeka Patel on 11/9/25.
//

import Foundation

struct OpenAIService {
    private let apiKey = "OPENAI_API_KEY_HERE"
    
    func streamAnalyzeLog(_ logText: String) -> AsyncStream<String> {
        AsyncStream { continuation in
            guard let url = URL(string: "https://api.openai.com/v1/chat/completions") else {
                continuation.finish()
                return
            }

            var request = URLRequest(url: url)
            request.httpMethod = "POST"
            request.addValue("Bearer \(apiKey)", forHTTPHeaderField: "Authorization")
            request.addValue("application/json", forHTTPHeaderField: "Content-Type")

            let body: [String: Any] = [
                "model": "gpt-4o-mini",
                "stream": true,
                "messages": [
                    ["role": "system", "content": "You are a helpful log analyzer. Give a high-level overview of the log. Highlight timestamp, cause, and location of ERROR messages. Give brief reccomendations to resolve error. Give a brief summary at the end of WARN messages and reccomendations, do not list each one. Give a brief summary of the INFO messages at the end, do not list each one."],
                    ["role": "user", "content": logText]
                ]
            ]

            request.httpBody = try? JSONSerialization.data(withJSONObject: body)

            let session = URLSession(configuration: .default, delegate: StreamDelegate(continuation: continuation), delegateQueue: nil)
            let task = session.dataTask(with: request)
            task.resume()
        }
    }
    
    func getStructuredLogAnalysis(_ logText: String) async throws -> LogAnalysis {
        guard let url = URL(string: "https://api.openai.com/v1/chat/completions") else {
            throw URLError(.badURL)
        }

        var request = URLRequest(url: url)
        request.httpMethod = "POST"
        request.addValue("Bearer \(apiKey)", forHTTPHeaderField: "Authorization")
        request.addValue("application/json", forHTTPHeaderField: "Content-Type")

        let body: [String: Any] = [
            "model": "gpt-4o-mini",
            "response_format": ["type": "json_object"],
            "messages": [
                [
                    "role": "system",
                    "content": """
                    You are a structured log analysis assistant. Analyze the following log file and return a JSON object with:
                    - infoCount: number of INFO entries
                    - warnCount: number of WARN entries
                    - errorCount: number of ERROR entries
                    - topErrors: an array of the most common or critical error messages (strings).
                    """
                ],
                ["role": "user", "content": logText]
            ]
        ]

        request.httpBody = try JSONSerialization.data(withJSONObject: body)

        let (data, _) = try await URLSession.shared.data(for: request)

        // Decode wrapper first
        struct ChatResponse: Decodable {
            struct Choice: Decodable {
                struct Message: Decodable {
                    let content: String
                }
                let message: Message
            }
            let choices: [Choice]
        }

        let decodedWrapper = try JSONDecoder().decode(ChatResponse.self, from: data)

        // Extract content string (the JSON payload)
        let content = decodedWrapper.choices.first?.message.content ?? ""

        // Convert that content string into JSON data
        guard let jsonData = content.data(using: .utf8) else {
            throw URLError(.cannotParseResponse)
        }

        // Decode your structured LogAnalysis
        let analysis = try JSONDecoder().decode(LogAnalysis.self, from: jsonData)
        return analysis
    }

    private class StreamDelegate: NSObject, URLSessionDataDelegate {
        let continuation: AsyncStream<String>.Continuation

        init(continuation: AsyncStream<String>.Continuation) {
            self.continuation = continuation
        }

        func urlSession(_ session: URLSession, dataTask: URLSessionDataTask, didReceive data: Data) {
            guard let chunk = String(data: data, encoding: .utf8) else { return }

            for line in chunk.split(separator: "\n") where line.starts(with: "data:") {
                let content = line.dropFirst(5)
                if content == "[DONE]" {
                    continuation.finish()
                } else if let json = try? JSONSerialization.jsonObject(with: Data(content.utf8)) as? [String: Any],
                          let choices = json["choices"] as? [[String: Any]],
                          let delta = choices.first?["delta"] as? [String: Any],
                          let token = delta["content"] as? String {
                    continuation.yield(token)
                }
            }
        }

        func urlSession(_ session: URLSession, task: URLSessionTask, didCompleteWithError error: Error?) {
            continuation.finish()
        }
    }
}


