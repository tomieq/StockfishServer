//
//  StockfishEngineTests.swift
//  StockfishServer
// 
//  Created by: tomieq on 30/03/2026
//
import Testing
@testable import StockfishServer

@Test
func stockfishWorking() async throws {
    let engine = try StockfishProcess()

    let request = EvaluationRequest(
        fen: "r1bqkbnr/pppppppp/2n5/8/8/2N5/PPPPPPPP/R1BQKBNR w KQkq - 0 1",
        depth: 3
    )

    let result = try engine.evaluate(request)

    print(result)
}


