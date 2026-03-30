//
//  StockfishEngine.swift
//  StockfishServer
// 
//  Created by: tomieq on 30/03/2026
//
import Foundation

struct EvaluationRequest: Codable {
    let fen: String
    let depth: Int
}

struct EvaluationResult: Codable {
    let bestMove: String
    let evaluation: Double?
    let mateIn: Int?
    let principalVariation: [String]
}

final class StockfishEngine {
    private let process = Process()
    private let inputPipe = Pipe()
    private let outputPipe = Pipe()
    
    private let outputQueue = DispatchQueue(label: "stockfish.output")

    init(path: String = "/usr/games/stockfish") throws {
        process.executableURL = URL(fileURLWithPath: path)
        process.standardInput = inputPipe
        process.standardOutput = outputPipe
        process.standardError = Pipe()
        
        try process.run()
        
        try send("uci")
        try waitFor("uciok")
        
        try send("isready")
        try waitFor("readyok")
    }
    
    deinit {
        process.terminate()
    }
    
    // MARK: - Public API
    
    func evaluate(_ request: EvaluationRequest) throws -> EvaluationResult {
        try send("ucinewgame")
        try send("isready")
        try waitFor("readyok")
        
        try send("position fen \(request.fen)")
        try send("go depth \(request.depth)")
        
        return try parseEvaluation()
    }
    
    // MARK: - Low level
    
    private func send(_ command: String) throws {
        guard let data = (command + "\n").data(using: .utf8) else { return }
        inputPipe.fileHandleForWriting.write(data)
    }
    
    private func readLine() -> String? {
        let handle = outputPipe.fileHandleForReading
        var data = Data()
        
        while true {
            let chunk = handle.readData(ofLength: 1)
            
            if chunk.isEmpty {
                return nil // EOF
            }
            
            if chunk[0] == 10 { // '\n'
                break
            }
            
            data.append(chunk)
        }
        
        return String(data: data, encoding: .utf8)
    }
    
    private func waitFor(_ token: String) throws {
        while let line = readLine() {
            if line.contains(token) {
                return
            }
        }
        throw NSError(domain: "Stockfish", code: 1, userInfo: [NSLocalizedDescriptionKey: "Timeout waiting for \(token)"])
    }
    
    // MARK: - Parsing
    
    private func parseEvaluation() throws -> EvaluationResult {
        var bestMove: String?
        var eval: Double?
        var mate: Int?
        var pv: [String] = []
        
        while let line = readLine() {
            // DEBUG:
            // print("SF:", line)
            
            if line.starts(with: "info") {
                // score
                if let scoreRange = line.range(of: "score") {
                    let rest = line[scoreRange.upperBound...]
                    let parts = rest.split(separator: " ")
                    
                    if parts.count >= 2 {
                        if parts[1] == "cp", parts.count >= 3 {
                            if let cp = Int(parts[2]) {
                                eval = Double(cp) / 100.0
                                mate = nil
                            }
                        } else if parts[1] == "mate", parts.count >= 3 {
                            mate = Int(parts[2])
                            eval = nil
                        }
                    }
                }
                
                // pv
                if let pvRange = line.range(of: " pv ") {
                    let moves = line[pvRange.upperBound...]
                        .split(separator: " ")
                        .map { String($0) }
                    pv = moves
                }
            }
            
            if line.starts(with: "bestmove") {
                let parts = line.split(separator: " ")
                if parts.count >= 2 {
                    bestMove = String(parts[1])
                }
                break
            }
        }
        
        guard let bestMove else {
            throw NSError(domain: "Stockfish", code: 2, userInfo: [NSLocalizedDescriptionKey: "No bestmove"])
        }
        
        return EvaluationResult(
            bestMove: bestMove,
            evaluation: eval,
            mateIn: mate,
            principalVariation: pv
        )
    }
}

