//
//  LogAnalysis.swift
//  Log Analyzer
//
//  Created by Aneeka Patel on 11/9/25.
//

import Foundation

struct LogAnalysis: Codable {
    let infoCount: Int
    let warnCount: Int
    let errorCount: Int
    let summary: String
    let topErrors: [String]
}


