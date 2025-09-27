import SwiftUI

struct ContentView: View {
    @StateObject private var gameController = GameController()
    @State private var showingSettings = false
    
    var body: some View {
        NavigationView {
            ZStack {
                // Background
                LinearGradient(
                    gradient: Gradient(colors: [Color.green.opacity(0.3), Color.green.opacity(0.1)]),
                    startPoint: .topLeading,
                    endPoint: .bottomTrailing
                )
                .ignoresSafeArea()
                
                MainGameView(gameController: gameController)
            }
            .navigationBarItems(
                leading: Button("Settings") {
                    showingSettings = true
                },
                trailing: Button("New Game") {
                    gameController.startNewGame(playerNames: ["Alice", "Bob", "Charlie"])
                }
            )
            .sheet(isPresented: $showingSettings) {
                SettingsView(gameController: gameController)
            }
            .onAppear {
                gameController.startNewGame(playerNames: ["Alice", "Bob", "Charlie"])
            }
        }
    }
}

struct MainGameView: View {
    @ObservedObject var gameController: GameController
    
    var body: some View {
        VStack(spacing: 20) {
            // Title
            Text("Blackjack")
                .font(.largeTitle)
                .fontWeight(.bold)
                .foregroundColor(.green)
            
            // Game Area
            VStack(spacing: 30) {
                // Dealer Section
                DealerView(dealer: gameController.currentGame?.dealer)
                
                // Players Section
                PlayersView(gameController: gameController)
                
                // Controls
                GameControlsView(gameController: gameController)
            }
            
            // Game Log
            GameLogView(log: gameController.gameLog)
            
            Spacer()
        }
        .padding()
    }
}

struct PlayersView: View {
    @ObservedObject var gameController: GameController
    
    var body: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 20) {
                ForEach(gameController.currentGame?.players ?? []) { player in
                    PlayerView(
                        player: player,
                        isCurrentPlayer: isCurrentPlayer(player),
                        isGameActive: !isGameOver
                    )
                }
            }
            .padding(.horizontal)
        }
    }
    
    private var isGameOver: Bool {
        if case .gameOver = gameController.gameState {
            return true
        }
        return false
    }
    
    private func isCurrentPlayer(_ player: Player) -> Bool {
        if let currentPlayer = gameController.currentPlayer {
            return player.id == currentPlayer.id
        }
        return false
    }
}

// MARK: - Dealer View
struct DealerView: View {
    let dealer: Dealer?
    
    var body: some View {
        VStack(spacing: 10) {
            Text("Dealer")
                .font(.title2)
                .fontWeight(.semibold)
            
            if let dealer = dealer {
                HStack(spacing: 5) {
                    ForEach(dealer.visibleHand) { card in
                        CardView(card: card)
                    }
                    
                    if dealer.hasHiddenCard {
                        CardView(card: nil, isHidden: true)
                    }
                }
                
                Text("Score: \(dealer.calculateVisibleScore())")
                    .font(.headline)
                    .foregroundColor(.secondary)
            } else {
                Text("No game active")
                    .foregroundColor(.secondary)
            }
        }
        .padding()
        .background(Color.white.opacity(0.9))
        .cornerRadius(15)
        .shadow(radius: 5)
    }
}

// MARK: - Player View
struct PlayerView: View {
    @ObservedObject var player: Player
    let isCurrentPlayer: Bool
    let isGameActive: Bool
    
    var body: some View {
        VStack(spacing: 10) {
            Text(player.name)
                .font(.title3)
                .fontWeight(.semibold)
                .foregroundColor(isCurrentPlayer ? .green : .primary)
            
            HStack(spacing: 5) {
                ForEach(player.hand) { card in
                    CardView(card: card)
                }
            }
            
            HStack {
                Text("Score: \(player.calculateScore())")
                    .font(.headline)
                
                if player.hasBlackjack {
                    Text("BLACKJACK!")
                        .font(.caption)
                        .fontWeight(.bold)
                        .foregroundColor(.green)
                } else if player.isBusted {
                    Text("BUST!")
                        .font(.caption)
                        .fontWeight(.bold)
                        .foregroundColor(.red)
                }
            }
        }
        .padding()
        .background(isCurrentPlayer ? Color.green.opacity(0.2) : Color.white.opacity(0.9))
        .cornerRadius(15)
        .shadow(radius: 5)
        .scaleEffect(isCurrentPlayer ? 1.05 : 1.0)
        .animation(.spring(), value: isCurrentPlayer)
    }
}

// MARK: - Card View
struct CardView: View {
    let card: Card?
    let isHidden: Bool
    
    init(card: Card?, isHidden: Bool = false) {
        self.card = card
        self.isHidden = isHidden
    }
    
    var body: some View {
        ZStack {
            RoundedRectangle(cornerRadius: 8)
                .fill(isHidden ? Color.red : Color.white)
                .frame(width: 60, height: 90)
                .shadow(radius: 2)
            
            if isHidden {
                Text("?")
                    .font(.title2)
                    .fontWeight(.bold)
                    .foregroundColor(.white)
            } else if let card = card {
                VStack {
                    Text(card.symbol)
                        .font(.title3)
                        .foregroundColor(card.suit == "Hearts" || card.suit == "Diamonds" ? .red : .black)
                    
                    Text(card.displayValue)
                        .font(.headline)
                        .foregroundColor(card.suit == "Hearts" || card.suit == "Diamonds" ? .red : .black)
                }
            }
        }
    }
}

// MARK: - Game Controls
struct GameControlsView: View {
    @ObservedObject var gameController: GameController
    
    var body: some View {
        VStack(spacing: 15) {
            switch gameController.gameState {
            case .playerTurn:
                playerTurnView
            case .gameOver:
                gameOverView
            case .dealing:
                Text("Dealing cards...")
                    .font(.headline)
                    .foregroundColor(.secondary)
            case .dealerTurn:
                Text("Dealer's turn...")
                    .font(.headline)
                    .foregroundColor(.secondary)
            case .notStarted:
                Text("Waiting to start...")
                    .font(.headline)
                    .foregroundColor(.secondary)
            }
        }
    }
    
    private var playerTurnView: some View {
        HStack(spacing: 20) {
            Button("Hit") {
                gameController.hit()
            }
            .buttonStyle(GameButtonStyle(backgroundColor: .red))
            
            Button("Stand") {
                gameController.stand()
            }
            .buttonStyle(GameButtonStyle(backgroundColor: .blue))
        }
    }
    
    private var gameOverView: some View {
        VStack(spacing: 10) {
            if let winner = gameController.winner {
                Text("Winner: \(winner.name)")
                    .font(.title2)
                    .fontWeight(.bold)
                    .foregroundColor(.green)
            } else {
                Text("It's a tie!")
                    .font(.title2)
                    .fontWeight(.bold)
                    .foregroundColor(.orange)
            }
            
            Button("Play Again") {
                gameController.restartGame()
                gameController.startNewGame(playerNames: ["Alice", "Bob", "Charlie"])
            }
            .buttonStyle(GameButtonStyle(backgroundColor: .green))
        }
    }
}

// MARK: - Game Log
struct GameLogView: View {
    let log: [String]
    
    var body: some View {
        VStack(alignment: .leading, spacing: 5) {
            Text("Game Log")
                .font(.headline)
                .padding(.horizontal)
            
            ScrollView {
                LazyVStack(alignment: .leading, spacing: 3) {
                    ForEach(Array(log.enumerated()), id: \.offset) { _, message in
                        Text(message)
                            .font(.caption)
                            .foregroundColor(.secondary)
                            .padding(.horizontal)
                    }
                }
            }
            .frame(height: 100)
            .background(Color.black.opacity(0.05))
            .cornerRadius(8)
        }
    }
}

// MARK: - Settings View
struct SettingsView: View {
    @ObservedObject var gameController: GameController
    @State private var playerNames: [String] = ["Alice", "Bob", "Charlie"]
    @State private var newPlayerName = ""
    @Environment(\.presentationMode) var presentationMode
    
    var body: some View {
        NavigationView {
            Form {
                Section(header: Text("Players")) {
                    ForEach(playerNames, id: \.self) { name in
                        Text(name)
                    }
                    .onDelete(perform: deletePlayer)
                    
                    HStack {
                        TextField("New player name", text: $newPlayerName)
                        Button("Add") {
                            addPlayer()
                        }
                        .disabled(newPlayerName.isEmpty)
                    }
                }
            }
            .navigationTitle("Settings")
            .navigationBarItems(
                trailing: Button("Save") {
                    saveSettings()
                    presentationMode.wrappedValue.dismiss()
                }
            )
        }
    }
    
    private func addPlayer() {
        guard !newPlayerName.isEmpty else { return }
        playerNames.append(newPlayerName)
        newPlayerName = ""
    }
    
    private func deletePlayer(at offsets: IndexSet) {
        playerNames.remove(atOffsets: offsets)
    }
    
    private func saveSettings() {
        gameController.startNewGame(playerNames: playerNames)
    }
}

// MARK: - Button Style
struct GameButtonStyle: ButtonStyle {
    let backgroundColor: Color
    
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.headline)
            .foregroundColor(.white)
            .padding(.horizontal, 30)
            .padding(.vertical, 15)
            .background(backgroundColor)
            .cornerRadius(10)
            .scaleEffect(configuration.isPressed ? 0.95 : 1.0)
    }
}

// MARK: - Preview
struct ContentView_Previews: PreviewProvider {
    static var previews: some View {
        ContentView()
    }
}