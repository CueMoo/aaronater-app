import SwiftUI
import SpriteKit

@main
struct AaronaterApp: App {
    @State private var gameScene = GameScene()
    var body: some Scene {
        WindowGroup {
            SpriteView(scene: gameScene)
                .ignoresSafeArea()
                .statusBarHidden()
                .background(Color(red: 0.40, green: 0.76, blue: 0.95))
        }
    }
}

final class GameScene: SKScene, SKPhysicsContactDelegate {
    private let player = SKSpriteNode(imageNamed: "AaronaterIcon")
    private let scoreLabel = SKLabelNode(fontNamed: "AvenirNext-Heavy")
    private var score = 0
    private var best = UserDefaults.standard.integer(forKey: "aaronaterBest")
    private var started = false
    private var ended = false
    private var lastUpdate: TimeInterval = 0
    private var spawnTimer: TimeInterval = 0
    private let bird: UInt32 = 1
    private let wall: UInt32 = 2
    private let gate: UInt32 = 4

    override func didMove(to view: SKView) {
        scaleMode = .resizeFill
        backgroundColor = SKColor(red: 0.40, green: 0.76, blue: 0.95, alpha: 1)
        physicsWorld.gravity = CGVector(dx: 0, dy: -5)
        physicsWorld.contactDelegate = self
        addBackdrop()
        setupGame()
        showTitle("AARONATER", subtitle: "TAP TO START")
    }

    private func addBackdrop() {
        let bg = SKSpriteNode(imageNamed: "AaronaterBackground")
        if bg.texture != nil {
            bg.position = CGPoint(x: size.width / 2, y: size.height / 2)
            bg.size = size
            bg.alpha = 0.30
            bg.zPosition = -5
            addChild(bg)
        }
        let extra = SKSpriteNode(imageNamed: "AaronaterBonus")
        if extra.texture != nil {
            extra.size = CGSize(width: 48, height: 48)
            extra.position = CGPoint(x: size.width - 42, y: size.height - 72)
            extra.alpha = 0.8
            extra.zPosition = 2
            addChild(extra)
        }
    }

    private func setupGame() {
        let floorSize = CGSize(width: size.width + 30, height: 38)
        let floor = SKShapeNode(rectOf: floorSize)
        floor.fillColor = .systemGreen
        floor.strokeColor = .clear
        floor.position = CGPoint(x: size.width / 2, y: 19)
        floor.physicsBody = SKPhysicsBody(rectangleOf: floorSize)
        floor.physicsBody?.isDynamic = false
        floor.physicsBody?.categoryBitMask = wall
        addChild(floor)

        if player.parent == nil { addChild(player) }
        player.size = CGSize(width: 66, height: 66)
        player.position = CGPoint(x: size.width * 0.27, y: size.height * 0.52)
        player.zPosition = 10
        player.physicsBody = SKPhysicsBody(circleOfRadius: 25)
        player.physicsBody?.allowsRotation = false
        player.physicsBody?.categoryBitMask = bird
        player.physicsBody?.collisionBitMask = wall
        player.physicsBody?.contactTestBitMask = wall | gate

        scoreLabel.fontSize = 40
        scoreLabel.fontColor = .white
        scoreLabel.position = CGPoint(x: size.width / 2, y: size.height - 95)
        scoreLabel.text = "0"
        scoreLabel.zPosition = 20
        if scoreLabel.parent == nil { addChild(scoreLabel) }
    }

    private func showTitle(_ heading: String, subtitle: String) {
        childNode(withName: "heading")?.removeFromParent()
        childNode(withName: "hint")?.removeFromParent()
        let title = SKLabelNode(fontNamed: "AvenirNext-Heavy")
        title.text = heading
        title.fontSize = 32
        title.fontColor = .white
        title.position = CGPoint(x: size.width / 2, y: size.height * 0.67)
        title.name = "heading"
        title.zPosition = 30
        addChild(title)

        let hint = SKLabelNode(fontNamed: "AvenirNext-Bold")
        hint.text = subtitle
        hint.fontSize = 17
        hint.fontColor = .white
        hint.position = CGPoint(x: size.width / 2, y: size.height * 0.61)
        hint.name = "hint"
        hint.zPosition = 30
        addChild(hint)
    }

    private func flap() {
        player.physicsBody?.velocity = .zero
        player.physicsBody?.applyImpulse(CGVector(dx: 0, dy: 115))
        // A small tilt gives touch feedback without flashing the screen.
        player.run(.sequence([
            .rotate(toAngle: 0.18, duration: 0.08),
            .rotate(toAngle: -0.12, duration: 0.20)
        ]))
    }

    override func touchesBegan(_ touches: Set<UITouch>, with event: UIEvent?) {
        guard let touch = touches.first else { return }
        if ended {
            restart()
            return
        }
        if !started {
            started = true
            childNode(withName: "heading")?.removeFromParent()
            childNode(withName: "hint")?.removeFromParent()
        }
        flap()
    }

    private func makePipe(x: CGFloat, y: CGFloat, height: CGFloat) {
        let pipeSize = CGSize(width: 62, height: max(12, height))
        let pipe = SKShapeNode(rectOf: pipeSize, cornerRadius: 6)
        pipe.fillColor = .systemGreen
        pipe.strokeColor = SKColor(red: 0.10, green: 0.48, blue: 0.18, alpha: 1)
        pipe.lineWidth = 3
        pipe.zPosition = 5
        pipe.position = CGPoint(x: x, y: y)
        pipe.physicsBody = SKPhysicsBody(rectangleOf: pipeSize)
        pipe.physicsBody?.isDynamic = false
        pipe.physicsBody?.categoryBitMask = wall
        pipe.physicsBody?.contactTestBitMask = bird
        addChild(pipe)
        pipe.run(.sequence([
            .moveBy(x: -size.width - 100, y: 0, duration: 2.5),
            .removeFromParent()
        ]))
    }

    private func spawnPipes() {
        let gap: CGFloat = 190
        let center = CGFloat.random(in: 150...(size.height - 170))
        let x = size.width + 40
        let topHeight = size.height - center - gap / 2
        let bottomHeight = center - gap / 2 - 40
        makePipe(x: x, y: size.height - topHeight / 2, height: topHeight)
        makePipe(x: x, y: 40 + bottomHeight / 2, height: bottomHeight)

        let scorer = SKNode()
        scorer.position = CGPoint(x: x + 45, y: center)
        scorer.physicsBody = SKPhysicsBody(rectangleOf: CGSize(width: 8, height: gap - 10))
        scorer.physicsBody?.isDynamic = false
        scorer.physicsBody?.categoryBitMask = gate
        scorer.physicsBody?.contactTestBitMask = bird
        scorer.physicsBody?.collisionBitMask = 0
        scorer.name = "gate"
        addChild(scorer)
        scorer.run(.sequence([
            .moveBy(x: -size.width - 100, y: 0, duration: 2.5),
            .removeFromParent()
        ]))
    }

    func didBegin(_ contact: SKPhysicsContact) {
        let a = contact.bodyA.categoryBitMask
        let b = contact.bodyB.categoryBitMask
        if (a == bird && b == gate) || (b == bird && a == gate) {
            let node = contact.bodyA.node?.name == "gate" ? contact.bodyA.node : contact.bodyB.node
            if node?.userData?["scored"] as? Bool != true {
                node?.userData = ["scored": true]
                score += 1
                scoreLabel.text = "\\(score)"
            }
        } else if (a == bird && b == wall) || (b == bird && a == wall) {
            gameOver()
        }
    }

    private func gameOver() {
        guard !ended else { return }
        ended = true
        best = max(best, score)
        UserDefaults.standard.set(best, forKey: "aaronaterBest")
        showTitle("GAME OVER", subtitle: "SCORE \\(score)  •  BEST \\(best)  •  TAP TO RETRY")
    }

    private func restart() {
        // Keep the backdrop and reusable player/score nodes; remove only gameplay objects.
        enumerateChildNodes(withName: "//*") { node, _ in
            if node !== self.player && node !== self.scoreLabel &&
                node.name != "backdrop" && node.name != "bonus" {
                node.removeFromParent()
            }
        }
        score = 0
        scoreLabel.text = "0"
        started = false
        ended = false
        lastUpdate = 0
        spawnTimer = 0
        player.removeAllActions()
        player.zRotation = 0
        player.position = CGPoint(x: size.width * 0.27, y: size.height * 0.52)
        player.physicsBody?.velocity = .zero
        setupGame()
        showTitle("AARONATER", subtitle: "TAP TO START")
    }

    override func update(_ currentTime: TimeInterval) {
        guard started && !ended else { return }
        if lastUpdate == 0 { lastUpdate = currentTime }
        spawnTimer += currentTime - lastUpdate
        lastUpdate = currentTime
        if spawnTimer > 1.55 {
            spawnTimer = 0
            spawnPipes()
        }
        if player.position.y < 45 || player.position.y > size.height + 30 {
            gameOver()
        }
    }
}
