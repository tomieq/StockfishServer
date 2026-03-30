//
//  RestServer.swift
//  StockfishServer
// 
//  Created by: tomieq on 30/03/2026
//
import Foundation
import Logger
import Swifter

final class RestServer {
    private let logger = Logger(RestServer.self)
    let server = HttpServer()
    let stockfish: StockfishProcess
    
    init(stockfish: StockfishProcess) throws {
        self.stockfish = stockfish
        server.name = "StockfishServer"
        server.requestBodyLimit = .limit(.KB(100))
        
        server.post["/evaluate"] = { request, _ in
            guard let evalReq: EvaluationRequest = try? request.body.decode() else {
                return .badRequest(.text("Invalid request body"))
            }
            if let response = try? stockfish.evaluate(evalReq) {
                return .ok(.json(response))
            }
            return .internalServerError(.text("Failed to evaluate position"))
        }
        
        server.middleware.append { [weak self] request, header in
            self?.logger.i("Request \(request.id) \(request.method) \(request.path) from \(request.clientIP ?? "")")
            request.onFinished { [weak self] summary in
                self?.logger.i("Request \(summary.requestID) finished with \(summary.responseCode) [\(summary.responseSize)] in \(String(format: "%.3f", summary.durationInSeconds)) seconds")
            }
            return nil
        }
        
        try server.start(8080, forceIPv4: true)
        logger.i("Started server on port \(try server.port)")
        
        Process.watchSignals { [unowned self] signal in
            logger.i("Got signal \(signal)")
            server.stop()
            exit(0)
        }
    }
}
