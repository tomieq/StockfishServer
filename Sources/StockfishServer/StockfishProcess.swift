//
//  StockfishProcess.swift
//  StockfishServer
// 
//  Created by: tomieq on 30/03/2026
//
import Foundation
import Logger

final class StockfishProcess {
    private let process = Process()
    private let inputPipe = Pipe()
    private let outputPipe = Pipe()
    private let logger = Logger(StockfishProcess.self)
    
    private let queue = DispatchQueue(label: "stockfish.engine")
    private let timeout: TimeInterval = 5.0

    init(path: String = "/usr/games/stockfish") throws {
        try startProcess()
    }
    
    deinit {
        process.terminate()
        kill(process.processIdentifier, SIGKILL)
    }
    
    private func startProcess() throws {
        logger.i("Starting Stockfish...")
        process.executableURL = URL(fileURLWithPath: "/usr/games/stockfish")
        process.standardInput = inputPipe
        process.standardOutput = outputPipe
        process.standardError = Pipe()
        
        try process.run()
        
        try send("uci")
        try waitFor("uciok")
        
        try send("isready")
        try waitFor("readyok")
    }
    
    // MARK: - Public API
    
    func evaluate(_ request: EvaluationRequest) throws -> EvaluationResult {
        let semaphore = DispatchSemaphore(value: 0)
        logger.i("Start evaluation for position: \(request.fen)")

        try send("stop")
        var result: Result<EvaluationResult, Error> = .failure(StockfishError.timeout)
        
        queue.async { [unowned self] in
            do {
                let value = try self.evaluateInternal(request)
                result = .success(value)
            } catch {
                result = .failure(error)
            }
            semaphore.signal()
        }
        
        let waitResult = semaphore.wait(timeout: .now() + timeout)
        logger.i("waitResult: \(waitResult), outcome: \(result) ")
        if waitResult == .timedOut {
            throw StockfishError.timeout
        }
        
        return try result.get()
    }
    
    private func evaluateInternal(_ request: EvaluationRequest) throws -> EvaluationResult {
        try send("ucinewgame")
        try send("isready")
        try waitFor("readyok")
        
        let maxTime = max(min(Int(timeout), request.maxSeconds), 1)
        try send("position fen \(request.fen)")
        try send("go movetime \(Int(maxTime * 1000 - 500))")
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
        )
    }
}

