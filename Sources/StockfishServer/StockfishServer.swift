import Foundation

@main
struct StockfishServer {
    static func main() throws {
        
#if LINUX
        setbuf(stdout, nil)
#endif
        let engine = try StockfishProcess()

        

        for depth in [10, 20, 30, 3] {
            let request = EvaluationRequest(
                fen: "r1bqkbnr/pppppppp/2n5/8/8/2N5/PPPPPPPP/R1BQKBNR w KQkq - 0 1",
                depth: depth,
                maxSeconds: 1
            )
            do {
                let result = try engine.evaluate(request)
                print(result)
            } catch {
                print("error: \(error)")
            }
        }
        

    }
}
