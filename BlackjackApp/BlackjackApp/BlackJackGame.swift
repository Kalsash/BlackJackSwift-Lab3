import Foundation

class BlackJackGame: CardGame {
    let deck: Deck
    let players: [Player]
    let dealer: Dealer
    weak var delegate: CardGameDelegate?
    
    init(playerNames: [String], delegate: CardGameDelegate? = nil) {
        self.deck = Deck()
        self.players = playerNames.map { Player(name: $0) }
        self.dealer = Dealer()
        self.delegate = delegate
        
        players.forEach { $0.delegate = delegate }
        dealer.delegate = delegate
        
        players.forEach { delegate?.playerDidJoin($0) }
    }
    
    func startGame() {
        delegate?.gameDidStart(self)
        
        players.forEach { $0.clearHand() }
        dealer.clearHand()
        
        dealInitialCards()
        
        for player in players {
            if player.calculateScore() <= 21 {
                playPlayerTurn(player)
            }
        }
        
        if players.contains(where: { $0.calculateScore() <= 21 }) {
            playDealerTurn()
        }
        
        delegate?.determiningWinner()
        determineWinner()
    }
    
    private func dealInitialCards() {
        delegate?.dealingInitialCards()
        
        for player in players {
            if let card1 = deck.draw(), let card2 = deck.draw() {
                player.addCard(card1, silent: true)
                player.addCard(card2, silent: true)
                
                let score = player.calculateScore()
                if score == 21 {
                    delegate?.playerGotBlackjack(player)
                } else if score > 21 {
                    delegate?.playerDidBust(player)
                }
            }
        }
        
        if let card1 = deck.draw(), let card2 = deck.draw() {
            dealer.addCard(card1, silent: true)
            dealer.addHiddenCard(card2)
            
            delegate?.dealerGetsCard(card1, hasHiddenCard: true)
        }
    }
    
    private func playPlayerTurn(_ player: Player) {
        delegate?.playerTurnStart(player)
        
        var shouldContinue = true
        
        while shouldContinue && player.calculateScore() < 21 {
            if player.calculateScore() < 17 {
                delegate?.playerMustHit(player)
                if let card = deck.draw() {
                    player.addCard(card)
                    
                    if player.calculateScore() > 21 {
                        delegate?.playerDidBust(player)
                        shouldContinue = false
                    }
                }
            } else {
                player.stand()
                shouldContinue = false
            }
        }
        
        if player.calculateScore() <= 21 {
            delegate?.playerEndsTurn(player)
        }
    }
    
    private func playDealerTurn() {
        delegate?.dealerTurnStart()
        
        if let revealedCard = dealer.revealHiddenCard() {
            delegate?.dealerDidRevealCard(revealedCard)
            dealer.hand.append(revealedCard)
        }
        
        while dealer.shouldHit() && dealer.calculateScore() < 21 {
            delegate?.dealerMustHit()
            if let card = deck.draw() {
                dealer.addCard(card)
                
                if dealer.calculateScore() > 21 {
                    delegate?.playerDidBust(dealer)
                    break
                }
            }
        }
        
        if dealer.calculateScore() <= 21 {
            delegate?.playerDidStand(dealer)
        }
    }
    
    private func determineWinner() {
        let dealerScore = dealer.calculateScore()
        var winner: Player? = nil
        var highestScore = -1
        
        delegate?.finalResults(dealer: dealer, players: players)
        
        for player in players {
            let playerScore = player.calculateScore()
            
            if playerScore <= 21 {
                if playerScore > highestScore {
                    highestScore = playerScore
                    winner = player
                } else if playerScore == highestScore {
                    winner = nil
                }
            }
        }
        
        if dealerScore <= 21 {
            if dealerScore > highestScore {
                winner = dealer
                highestScore = dealerScore
            } else if dealerScore == highestScore {
                winner = nil
            }
        }
        
        if let winner = winner {
            delegate?.playerDidWin(winner)
        } else {
            delegate?.gameTie()
        }
        delegate?.printSeparator()
        
        delegate?.gameDidEnd(withWinner: winner)
    }
}