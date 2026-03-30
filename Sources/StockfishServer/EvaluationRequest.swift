//
//  EvaluationRequest.swift
//  StockfishServer
// 
//  Created by: tomieq on 30/03/2026
//

import Foundation

struct EvaluationRequest: Codable {
    let fen: String
    let depth: Int
    let maxSeconds: Int
}

