import Foundation

@main
struct StockfishServer {
    static func main() throws {
        let engine = try StockfishEngine()

        let request = EvaluationRequest(
            fen: "r1bqkbnr/pppppppp/2n5/8/8/2N5/PPPPPPPP/R1BQKBNR w KQkq - 0 1",
            depth: 3
        )

        let result = try engine.evaluate(request)

        print(result)
    }
}
