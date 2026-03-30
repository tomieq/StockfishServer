import Foundation

@main
struct StockfishServer {
    static func main() throws {
        
#if LINUX
        setbuf(stdout, nil)
#endif
        let engine = try StockfishProcess()
        let rest = try RestServer(stockfish: engine)
        
        RunLoop.main.run()

    }
}
