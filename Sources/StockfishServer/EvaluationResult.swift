//
//  EvaluationResult.swift
//  StockfishServer
// 
//  Created by: tomieq on 30/03/2026
//
import Foundation

struct EvaluationResult: Codable {
    let bestMove: String
    let evaluation: Double?
    let mateIn: Int?
}


