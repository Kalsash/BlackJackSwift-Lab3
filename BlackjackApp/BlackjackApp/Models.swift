import Foundation

// MARK: - Protocols
protocol CardGame {
    var deck: Deck { get }
    var players: [Player] { get }
    var dealer: Dealer { get }
    func startGame()
}

protocol CardGameDelegate: AnyObject {
    func gameDidStart(_ game: CardGame)
    func playerDidJoin(_ player: Player)
    func playerDidStand(_ player: Player)
    func playerDidHit(_ player: Player, card: Card)
    func playerDidBust(_ player: Player)
    func playerDidWin(_ player: Player)
    func dealerDidRevealCard(_ card: Card)
    func gameDidEnd(withWinner winner: Player?)
    func dealingInitialCards()
    func playerGotBlackjack(_ player: Player)
    func dealerGetsCard(_ card: Card, hasHiddenCard: Bool)
    func playerTurnStart(_ player: Player)
    func playerMustHit(_ player: Player)
    func playerEndsTurn(_ player: Player)
    func dealerTurnStart()
    func dealerMustHit()
    func determiningWinner()
    func finalResults(dealer: Dealer, players: [Player])
    func gameTie()
    func printSeparator()
}

protocol PlayerAction: AnyObject {
    func hit()
    func stand()
    func calculateScore() -> Int
    func addCard(_ card: Card, silent: Bool)
    func clearHand()
}

// MARK: - Card
struct Card: CustomStringConvertible, Identifiable {
    let id = UUID()
    let suit: String
    let rank: String
    let value: Int
    
    var description: String {
        return "\(rank) of \(suit)"
    }
    
    var symbol: String {
        switch suit {
        case "Hearts": return "♥"
        case "Diamonds": return "♦"
        case "Clubs": return "♣"
        case "Spades": return "♠"
        default: return suit
        }
    }
    
    var displayValue: String {
        return rank
    }
    
    init(suit: String, rank: String, value: Int) {
        self.suit = suit
        self.rank = rank
        self.value = value
    }
}

// MARK: - Deck
class Deck {
    private var cards: [Card] = []
    
    init() {
        createDeck()
        shuffle()
    }
    
    private func createDeck() {
        let suits = ["Hearts", "Diamonds", "Clubs", "Spades"]
        let ranks = [
            ("2", 2), ("3", 3), ("4", 4), ("5", 5), ("6", 6), ("7", 7),
            ("8", 8), ("9", 9), ("10", 10), ("Jack", 10), ("Queen", 10),
            ("King", 10), ("Ace", 11)
        ]
        
        for suit in suits {
            for (rank, value) in ranks {
                cards.append(Card(suit: suit, rank: rank, value: value))
            }
        }
    }
    
    func shuffle() {
        cards.shuffle()
    }
    
    func draw() -> Card? {
        return cards.isEmpty ? nil : cards.removeFirst()
    }
}

// MARK: - Player
class Player: PlayerAction, Identifiable, ObservableObject {
    let id = UUID()
    let name: String
    @Published var hand: [Card] = []
    weak var delegate: CardGameDelegate?
    
    init(name: String) {
        self.name = name
    }
    
    func addCard(_ card: Card, silent: Bool = false) {
        hand.append(card)
        if !silent {
            delegate?.playerDidHit(self, card: card)
        }
        objectWillChange.send()
    }
    
    func calculateScore() -> Int {
        var score = hand.reduce(0) { $0 + $1.value }
        let acesCount = hand.filter { $0.rank == "Ace" }.count
        
        var adjustedAces = acesCount
        while score > 21 && adjustedAces > 0 {
            score -= 10
            adjustedAces -= 1
        }
        
        return score
    }
    
    func getHandDescription() -> String {
        return hand.map { $0.description }.joined(separator: ", ")
    }
    
    func hit() {
        // Implementation will be handled by the game controller
    }
    
    func stand() {
        delegate?.playerDidStand(self)
    }
    
    func clearHand() {
        hand.removeAll()
        objectWillChange.send()
    }
    
    var hasBlackjack: Bool {
        return hand.count == 2 && calculateScore() == 21
    }
    
    var isBusted: Bool {
        return calculateScore() > 21
    }
}

// MARK: - Dealer
class Dealer: Player {
    private var hiddenCard: Card?
    
    override init(name: String = "Dealer") {
        super.init(name: name)
    }
    
    func addHiddenCard(_ card: Card) {
        hiddenCard = card
        objectWillChange.send()
    }
    
    func revealHiddenCard() -> Card? {
        guard let card = hiddenCard else { return nil }
        hiddenCard = nil
        objectWillChange.send()
        return card
    }
    
    func shouldHit() -> Bool {
        return calculateScore() < 17
    }
    
    func calculateVisibleScore() -> Int {
        return super.calculateScore()
    }
    
    override func calculateScore() -> Int {
        var allCards = hand
        if let hiddenCard = hiddenCard {
            allCards.append(hiddenCard)
        }
        
        var score = allCards.reduce(0) { $0 + $1.value }
        let acesCount = allCards.filter { $0.rank == "Ace" }.count
        
        var adjustedAces = acesCount
        while score > 21 && adjustedAces > 0 {
            score -= 10
            adjustedAces -= 1
        }
        
        return score
    }
    
    var visibleHand: [Card] {
        return hand
    }
    
    var fullHand: [Card] {
        var allCards = hand
        if let hiddenCard = hiddenCard {
            allCards.append(hiddenCard)
        }
        return allCards
    }
    
    var hasHiddenCard: Bool {
        return hiddenCard != nil
    }
}