import Foundation
import Combine

class GameController: ObservableObject {
    @Published var currentGame: BlackJackGame?
    @Published var currentPlayerIndex: Int = 0
    @Published var gameState: GameState = .notStarted
    @Published var gameLog: [String] = []
    @Published var winner: Player?
    
    enum GameState {
        case notStarted
        case dealing
        case playerTurn(Player)
        case dealerTurn
        case gameOver
    }
    
    init() {
        // Initial setup
    }
    
    func startNewGame(playerNames: [String]) {
        gameLog.removeAll()
        winner = nil
        currentPlayerIndex = 0
        
        let gameDelegate = UIGameDelegate() // Исправлено на UIGameDelegate
        gameDelegate.onLogMessage = { [weak self] message in
            DispatchQueue.main.async {
                self?.gameLog.append(message)
            }
        }
        
        currentGame = BlackJackGame(playerNames: playerNames, delegate: gameDelegate)
        gameState = .dealing
        
        // Start game on background thread to avoid blocking UI
        DispatchQueue.global(qos: .userInitiated).async { [weak self] in
            self?.currentGame?.startGame()
            DispatchQueue.main.async {
                self?.gameState = .gameOver
                self?.determineWinner()
            }
        }
    }
    
    func hit() {
        guard case .playerTurn(let currentPlayer) = gameState,
              let game = currentGame,
              let card = game.deck.draw() else { return }
        
        currentPlayer.addCard(card)
        
        if currentPlayer.isBusted {
            proceedToNextPlayer()
        }
    }
    
    func stand() {
        guard case .playerTurn = gameState else { return }
        proceedToNextPlayer()
    }
    
    private func proceedToNextPlayer() {
        guard let game = currentGame else { return }
        
        currentPlayerIndex += 1
        
        if currentPlayerIndex < game.players.count {
            let nextPlayer = game.players[currentPlayerIndex]
            if !nextPlayer.isBusted && !nextPlayer.hasBlackjack {
                gameState = .playerTurn(nextPlayer)
            } else {
                proceedToNextPlayer()
            }
        } else {
            gameState = .dealerTurn
            playDealerTurn()
        }
    }
    
    private func playDealerTurn() {
        guard let game = currentGame else { return }
        
        // Simulate dealer's turn
        if let revealedCard = game.dealer.revealHiddenCard() {
            game.dealer.addCard(revealedCard, silent: true)
        }
        
        while game.dealer.shouldHit() && !game.dealer.isBusted {
            if let card = game.deck.draw() {
                game.dealer.addCard(card, silent: true)
            }
        }
        
        determineWinner()
    }
    
    private func determineWinner() {
        guard let game = currentGame else { return }
        
        let dealerScore = game.dealer.calculateScore()
        var highestScore = -1
        var potentialWinner: Player? = nil
        
        for player in game.players {
            let playerScore = player.calculateScore()
            
            if playerScore <= 21 && playerScore > highestScore {
                highestScore = playerScore
                potentialWinner = player
            } else if playerScore == highestScore {
                potentialWinner = nil
            }
        }
        
        if dealerScore <= 21 {
            if dealerScore > highestScore {
                winner = game.dealer
            } else if dealerScore == highestScore {
                winner = nil
            } else {
                winner = potentialWinner
            }
        } else {
            winner = potentialWinner
        }
        
        gameState = .gameOver
    }
    
    func restartGame() {
        gameState = .notStarted
        currentGame = nil
        winner = nil
        gameLog.removeAll()
    }
    
    // Helper method to get current player
    var currentPlayer: Player? {
        if case .playerTurn(let player) = gameState {
            return player
        }
        return nil
    }
}

// MARK: - UI Game Delegate (Исправлено название)
class UIGameDelegate: CardGameDelegate {
    var onLogMessage: ((String) -> Void)?
    
    private func log(_ message: String) {
        onLogMessage?(message)
        print(message)
    }
    
    func gameDidStart(_ game: CardGame) {
        log("Started a new game of Blackjack")
        log("==================================")
    }
    
    func playerDidJoin(_ player: Player) {
        log("\(player.name) joined the game")
    }
    
    func playerDidStand(_ player: Player) {
        log("\(player.name) stands with score: \(player.calculateScore())")
    }
    
    func playerDidHit(_ player: Player, card: Card) {
        log("\(player.name) draws: \(card)")
        log("\(player.name)'s hand: \(player.getHandDescription())")
        log("\(player.name)'s score: \(player.calculateScore())")
        log("---")
    }
    
    func playerDidBust(_ player: Player) {
        log("\(player.name) busts! Score: \(player.calculateScore())")
        log("---")
    }
    
    func playerDidWin(_ player: Player) {
        log("\(player.name) WINS WITH SCORE: \(player.calculateScore())!")
    }
    
    func dealerDidRevealCard(_ card: Card) {
        log("Dealer reveals hidden card: \(card)")
        log("---")
    }
    
    func gameDidEnd(withWinner winner: Player?) {
        log("==================================")
        if let winner = winner {
            log("GAME OVER! WINNER: \(winner.name)")
        } else {
            log("GAME OVER! IT'S A TIE!")
        }
        log("")
    }
    
    func dealingInitialCards() {
        log("Dealing initial cards...")
        log("---")
    }
    
    func playerGotBlackjack(_ player: Player) {
        log("\(player.name) got Blackjack!")
    }
    
    func dealerGetsCard(_ card: Card, hasHiddenCard: Bool) {
        if hasHiddenCard {
            log("Dealer gets: \(card) and [Hidden Card]")
        } else {
            log("Dealer gets: \(card)")
        }
    }
    
    func playerTurnStart(_ player: Player) {
        log("\(player.name)'s turn:")
        log("Current hand: \(player.getHandDescription())")
        log("Current score: \(player.calculateScore())")
        log("---")
    }
    
    func playerMustHit(_ player: Player) {
        log("\(player.name) must hit (score \(player.calculateScore()) < 17)...")
    }
    
    func playerEndsTurn(_ player: Player) {
        log("\(player.name) ends turn with score: \(player.calculateScore())")
        log("---")
    }
    
    func dealerTurnStart() {
        log("Dealer's turn:")
    }
    
    func dealerMustHit() {
        log("Dealer must hit (score < 17)...")
    }
    
    func determiningWinner() {
        log("\n" + "="*50)
        log("DETERMINING WINNER...")
    }
    
    func finalResults(dealer: Dealer, players: [Player]) {
        log("\n=== FINAL RESULTS ===")
        log("Dealer: \(dealer.calculateScore()) - Hand: \(dealer.fullHand.map { $0.description }.joined(separator: ", "))")
        
        for player in players {
            log("\(player.name): \(player.calculateScore()) - Hand: \(player.getHandDescription())")
        }
        
        log("\n" + "="*30)
    }
    
    func gameTie() {
        log("IT'S A TIE! No winner.")
    }
    
    func printSeparator() {
        log("="*30)
    }
}

// MARK: - Helper Extension
extension String {
    static func * (string: String, count: Int) -> String {
        return String(repeating: string, count: count)
    }
}