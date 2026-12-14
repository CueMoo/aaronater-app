import SwiftUI
import SpriteKit

@main
struct AaronaterApp: App {
    var body: some Scene {
        WindowGroup {
            GeometryReader { geometry in
                SpriteView(scene: GameScene(size: geometry.size))
                    .ignoresSafeArea()
            }
            .ignoresSafeArea()
        }
    }
}

final class GameScene: SKScene, SKPhysicsContactDelegate {
    private let bird = SKNode()
    private let scoreLabel = SKLabelNode(fontNamed: "AvenirNext-Heavy")
    private var score = 0
    private var best = UserDefaults.standard.integer(forKey: "aaronaterBest")
    private var started = false
    private var ended = false
    private var lastUpdate: TimeInterval = 0
    private var spawnTimer: TimeInterval = 0
    private let birdMask: UInt32 = 1
    private let obstacleMask: UInt32 = 2
    private let scoreMask: UInt32 = 4
    private let groundHeight: CGFloat = 78

    override func didMove(to view: SKView) {
        scaleMode = .resizeFill
        backgroundColor = SKColor(red: 0.42, green: 0.78, blue: 0.96, alpha: 1)
        physicsWorld.gravity = CGVector(dx: 0, dy: -900)
        physicsWorld.contactDelegate = self
        buildScenery()
        buildBird()
        buildScore()
        showTitle("AARONATER", subtitle: "TAP TO FLY")
    }

    private func buildScenery() {
        // Soft clouds against a clear sky.
        for i in 0..<5 {
            let cloud = SKNode()
            let x = CGFloat(i) * size.width / 3.5 + 25
            let y = size.height * (0.70 + CGFloat(i % 2) * 0.13)
            for part in 0..<3 {
                let puff = SKShapeNode(ellipseOf: CGSize(width: 54, height: 25))
                puff.fillColor = .white
                puff.strokeColor = .clear
                puff.position = CGPoint(x: CGFloat(part) * 22, y: part == 1 ? 9 : 0)
                cloud.addChild(puff)
            }
            cloud.position = CGPoint(x: x, y: y)
            cloud.alpha = 0.88
            cloud.zPosition = -5
            cloud.name = "scenery"
            addChild(cloud)
        }

        let farHill = SKShapeNode()
        let hillPath = CGMutablePath()
        hillPath.move(to: CGPoint(x: 0, y: groundHeight))
        hillPath.addQuadCurve(to: CGPoint(x: size.width * 0.55, y: groundHeight + 75),
                              control: CGPoint(x: size.width * 0.25, y: groundHeight + 120))
        hillPath.addQuadCurve(to: CGPoint(x: size.width, y: groundHeight + 30),
                              control: CGPoint(x: size.width * 0.78, y: groundHeight + 115))
        hillPath.addLine(to: CGPoint(x: size.width, y: 0))
        hillPath.addLine(to: CGPoint(x: 0, y: 0))
        hillPath.closeSubpath()
        farHill.path = hillPath
        farHill.fillColor = SKColor(red: 0.48, green: 0.78, blue: 0.43, alpha: 1)
        farHill.strokeColor = .clear
        farHill.zPosition = -2
        farHill.name = "scenery"
        addChild(farHill)

        let ground = SKShapeNode(rectOf: CGSize(width: size.width + 20, height: groundHeight))
        ground.fillColor = SKColor(red: 0.78, green: 0.62, blue: 0.32, alpha: 1)
        ground.strokeColor = .clear
        ground.position = CGPoint(x: size.width / 2, y: groundHeight / 2)
        ground.zPosition = 8
        ground.name = "ground"
        ground.physicsBody = SKPhysicsBody(rectangleOf: CGSize(width: size.width + 20, height: groundHeight))
        ground.physicsBody?.isDynamic = false
        ground.physicsBody?.categoryBitMask = obstacleMask
        addChild(ground)

        let grass = SKShapeNode(rectOf: CGSize(width: size.width + 20, height: 16))
        grass.fillColor = SKColor(red: 0.28, green: 0.72, blue: 0.24, alpha: 1)
        grass.strokeColor = .clear
        grass.position = CGPoint(x: size.width / 2, y: groundHeight - 8)
        grass.zPosition = 9
        grass.name = "ground"
        addChild(grass)
    }

    private func buildBird() {
        let body = SKShapeNode(ellipseOf: CGSize(width: 48, height: 39))
        body.fillColor = SKColor(red: 1.0, green: 0.82, blue: 0.18, alpha: 1)
        body.strokeColor = SKColor(red: 0.82, green: 0.48, blue: 0.05, alpha: 1)
        body.lineWidth = 2
        body.position = .zero
        bird.addChild(body)

        let wing = SKShapeNode(ellipseOf: CGSize(width: 23, height: 15))
        wing.fillColor = SKColor(red: 1.0, green: 0.94, blue: 0.55, alpha: 1)
        wing.strokeColor = SKColor(red: 0.82, green: 0.48, blue: 0.05, alpha: 1)
        wing.lineWidth = 1.5
        wing.position = CGPoint(x: -8, y: -5)
        wing.name = "wing"
        bird.addChild(wing)

        let eye = SKShapeNode(circleOfRadius: 5)
        eye.fillColor = .white
        eye.strokeColor = .clear
        eye.position = CGPoint(x: 12, y: 8)
        bird.addChild(eye)
        let pupil = SKShapeNode(circleOfRadius: 2.2)
        pupil.fillColor = .black
        pupil.strokeColor = .clear
        pupil.position = CGPoint(x: 13, y: 8)
        bird.addChild(pupil)

        let beak = SKShapeNode()
        let beakPath = CGMutablePath()
        beakPath.move(to: CGPoint(x: 19, y: -1))
        beakPath.addLine(to: CGPoint(x: 34, y: -5))
        beakPath.addLine(to: CGPoint(x: 19, y: -10))
        beakPath.closeSubpath()
        beak.path = beakPath
        beak.fillColor = .orange
        beak.strokeColor = .darkGray
        beak.lineWidth = 1
        bird.addChild(beak)

        bird.position = CGPoint(x: size.width * 0.28, y: size.height * 0.55)
        bird.zPosition = 20
        bird.physicsBody = SKPhysicsBody(circleOfRadius: 19)
        bird.physicsBody?.allowsRotation = false
        bird.physicsBody?.categoryBitMask = birdMask
        bird.physicsBody?.collisionBitMask = obstacleMask
        bird.physicsBody?.contactTestBitMask = obstacleMask | scoreMask
        addChild(bird)
    }

    private func buildScore() {
        scoreLabel.fontSize = 46
        scoreLabel.fontColor = SKColor(red: 0.06, green: 0.16, blue: 0.25, alpha: 1)
        scoreLabel.verticalAlignmentMode = .top
        scoreLabel.position = CGPoint(x: size.width / 2, y: size.height - 55)
        scoreLabel.text = "0"
        scoreLabel.zPosition = 50
        scoreLabel.name = "score"
        if scoreLabel.parent == nil { addChild(scoreLabel) }
    }

    private func showTitle(_ heading: String, subtitle: String) {
        childNode(withName: "heading")?.removeFromParent()
        childNode(withName: "hint")?.removeFromParent()
        let title = SKLabelNode(fontNamed: "AvenirNext-Heavy")
        title.text = heading
        title.fontSize = min(34, size.width / 10)
        title.fontColor = SKColor(red: 0.06, green: 0.16, blue: 0.25, alpha: 1)
        title.horizontalAlignmentMode = .center
        title.position = CGPoint(x: size.width / 2, y: size.height * 0.66)
        title.zPosition = 60
        title.name = "heading"
        addChild(title)

        // Put game-over details on separate lines and fit text to the actual screen width.
        let lines = subtitle.components(separatedBy: "\n")
        let maxCharacters = max(1, lines.map { $0.count }.max() ?? 1)
        let fittedSize = min(19, max(12, size.width / (CGFloat(maxCharacters) * 0.58)))
        for (index, line) in lines.enumerated() {
            let hint = SKLabelNode(fontNamed: "AvenirNext-Bold")
            hint.text = line
            hint.fontSize = fittedSize
            hint.fontColor = SKColor(red: 0.06, green: 0.16, blue: 0.25, alpha: 1)
            hint.horizontalAlignmentMode = .center
            hint.position = CGPoint(x: size.width / 2, y: size.height * 0.60 - CGFloat(index) * (fittedSize + 10))
            hint.zPosition = 60
            hint.name = index == 0 ? "hint" : "hint\(index)"
            addChild(hint)
        }
    }

    private func flap() {
        // Set a controlled upward speed instead of applying a huge physics impulse.
        bird.physicsBody?.velocity = CGVector(dx: 0, dy: 245)
        bird.run(.sequence([
            .rotate(toAngle: 0.22, duration: 0.08),
            .rotate(toAngle: -0.18, duration: 0.24)
        ]))
        if let wing = bird.childNode(withName: "wing") {
            wing.run(.sequence([
                .scaleY(to: 1.35, duration: 0.07),
                .scaleY(to: 1.0, duration: 0.12)
            ]))
        }
    }

    override func touchesBegan(_ touches: Set<UITouch>, with event: UIEvent?) {
        if ended {
            restart()
            return
        }
        if !started {
            started = true
            childNode(withName: "heading")?.removeFromParent()
            enumerateChildNodes(withName: "hint*") { node, _ in node.removeFromParent() }
        }
        flap()
    }

    private func makePipePair() {
        let gap: CGFloat = 190
        let minCenter = groundHeight + gap / 2 + 35
        let maxCenter = size.height - gap / 2 - 85
        guard maxCenter > minCenter else { return }
        let center = CGFloat.random(in: minCenter...maxCenter)
        let x = size.width + 55
        let width: CGFloat = 68
        let topHeight = size.height - center - gap / 2
        let bottomHeight = center - gap / 2 - groundHeight

        let pair = SKNode()
        pair.position = CGPoint(x: x, y: 0)
        pair.zPosition = 5
        pair.name = "pipePair"

        addPipe(to: pair, x: 0, y: center + gap / 2 + topHeight / 2,
                width: width, height: topHeight, top: true)
        addPipe(to: pair, x: 0, y: groundHeight + bottomHeight / 2,
                width: width, height: bottomHeight, top: false)

        let scorer = SKNode()
        scorer.position = CGPoint(x: width / 2 + 18, y: center)
        scorer.physicsBody = SKPhysicsBody(rectangleOf: CGSize(width: 8, height: gap - 8))
        scorer.physicsBody?.isDynamic = false
        scorer.physicsBody?.categoryBitMask = scoreMask
        scorer.physicsBody?.contactTestBitMask = birdMask
        scorer.physicsBody?.collisionBitMask = 0
        scorer.name = "scoreGate"
        pair.addChild(scorer)
        addChild(pair)
        pair.run(.sequence([
            .moveBy(x: -size.width - 180, y: 0, duration: 3.2),
            .removeFromParent()
        ]))
    }

    private func addPipe(to parent: SKNode, x: CGFloat, y: CGFloat,
                         width: CGFloat, height: CGFloat, top: Bool) {
        let stem = SKShapeNode(rectOf: CGSize(width: width, height: height))
        stem.fillColor = SKColor(red: 0.22, green: 0.78, blue: 0.20, alpha: 1)
        stem.strokeColor = SKColor(red: 0.08, green: 0.48, blue: 0.12, alpha: 1)
        stem.lineWidth = 3
        stem.position = CGPoint(x: x, y: y)
        stem.physicsBody = SKPhysicsBody(rectangleOf: CGSize(width: width - 4, height: height))
        stem.physicsBody?.isDynamic = false
        stem.physicsBody?.categoryBitMask = obstacleMask
        stem.physicsBody?.contactTestBitMask = birdMask
        parent.addChild(stem)

        let capHeight: CGFloat = 22
        let cap = SKShapeNode(rectOf: CGSize(width: width + 14, height: capHeight), cornerRadius: 4)
        cap.fillColor = SKColor(red: 0.30, green: 0.86, blue: 0.25, alpha: 1)
        cap.strokeColor = SKColor(red: 0.08, green: 0.48, blue: 0.12, alpha: 1)
        cap.lineWidth = 3
        cap.position = CGPoint(x: x, y: top ? y - height / 2 + capHeight / 2 : y + height / 2 - capHeight / 2)
        parent.addChild(cap)
    }

    func didBegin(_ contact: SKPhysicsContact) {
        let a = contact.bodyA.categoryBitMask
        let b = contact.bodyB.categoryBitMask
        if (a == birdMask && b == scoreMask) || (b == birdMask && a == scoreMask) {
            let node = a == scoreMask ? contact.bodyA.node : contact.bodyB.node
            if node?.userData?["scored"] as? Bool != true {
                node?.userData = ["scored": true]
                score += 1
                scoreLabel.text = "\(score)"
            }
        } else if (a == birdMask && b == obstacleMask) || (b == birdMask && a == obstacleMask) {
            gameOver()
        }
    }

    private func gameOver() {
        guard !ended else { return }
        ended = true
        physicsWorld.speed = 0
        best = max(best, score)
        UserDefaults.standard.set(best, forKey: "aaronaterBest")
        showTitle("GAME OVER", subtitle: "SCORE: \(score)   BEST: \(best)\nTAP TO RETRY")
    }

    private func restart() {
        physicsWorld.speed = 1
        enumerateChildNodes(withName: "pipePair") { node, _ in node.removeFromParent() }
        childNode(withName: "heading")?.removeFromParent()
        enumerateChildNodes(withName: "hint*") { node, _ in node.removeFromParent() }
        score = 0
        scoreLabel.text = "0"
        started = false
        ended = false
        lastUpdate = 0
        spawnTimer = 0
        bird.removeAllActions()
        bird.zRotation = 0
        bird.position = CGPoint(x: size.width * 0.28, y: size.height * 0.55)
        bird.physicsBody?.velocity = .zero
        showTitle("AARONATER", subtitle: "TAP TO FLY")
    }

    override func update(_ currentTime: TimeInterval) {
        guard started && !ended else { return }
        if lastUpdate == 0 { lastUpdate = currentTime }
        spawnTimer += currentTime - lastUpdate
        lastUpdate = currentTime
        if spawnTimer >= 1.65 {
            spawnTimer = 0
            makePipePair()
        }
        if bird.position.y < groundHeight + 20 || bird.position.y > size.height + 25 {
            gameOver()
        }
        if let velocity = bird.physicsBody?.velocity.dy {
            bird.zRotation = max(-0.55, min(0.35, velocity / 650))
        }
    }
}
