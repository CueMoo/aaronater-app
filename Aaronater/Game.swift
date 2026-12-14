import SwiftUI
import SpriteKit

@main struct AaronaterApp: App {
    var body: some Scene { WindowGroup { SpriteView(scene: GameScene()).ignoresSafeArea().statusBarHidden() } }
}

final class GameScene: SKScene, SKPhysicsContactDelegate {
    let player = SKSpriteNode(imageNamed: "AaronaterIcon")
    let scoreLabel = SKLabelNode(fontNamed: "AvenirNext-Heavy")
    var score = 0
    var best = UserDefaults.standard.integer(forKey: "aaronaterBest")
    var started = false
    var ended = false
    var last: TimeInterval = 0
    var spawn: TimeInterval = 0
    let bird: UInt32 = 1, wall: UInt32 = 2, gate: UInt32 = 4

    override func didMove(to view: SKView) {
        backgroundColor = SKColor(red: 0.40, green: 0.76, blue: 0.95, alpha: 1)
        let bg = SKSpriteNode(imageNamed: "AaronaterBackground")
        bg.position = CGPoint(x: size.width/2, y: size.height/2); bg.size = size; bg.alpha = 0.42; bg.zPosition = -5; addChild(bg)
        let extraFace = SKSpriteNode(imageNamed: "AaronaterBonus")
        extraFace.size = CGSize(width: 48, height: 48); extraFace.position = CGPoint(x: size.width-42, y: size.height-72); extraFace.alpha = 0.8; extraFace.zPosition = 2; addChild(extraFace)
        physicsWorld.gravity = CGVector(dx: 0, dy: -5)
        physicsWorld.contactDelegate = self
        setup()
        title("AARONATER", subtitle: "TAP TO START")
    }
    func setup() {
        let floor = SKShapeNode(rectOf: CGSize(width: size.width + 30, height: 38))
        floor.fillColor = .systemGreen; floor.strokeColor = .clear
        floor.position = CGPoint(x: size.width/2, y: 19)
        floor.physicsBody = SKPhysicsBody(rectangleOf: CGSize(width: size.width+30, height: 38))
        floor.physicsBody?.isDynamic = false; floor.physicsBody?.categoryBitMask = wall
        addChild(floor)
        player.size = CGSize(width: 66, height: 66); player.zPosition = 10
        player.position = CGPoint(x: size.width*0.27, y: size.height*0.52)
        player.physicsBody = SKPhysicsBody(circleOfRadius: 25)
        player.physicsBody?.allowsRotation = false
        player.physicsBody?.categoryBitMask = bird
        player.physicsBody?.collisionBitMask = wall
        player.physicsBody?.contactTestBitMask = wall | gate
        addChild(player)
        scoreLabel.fontSize = 40; scoreLabel.fontColor = .white
        scoreLabel.position = CGPoint(x: size.width/2, y: size.height-95)
        scoreLabel.text = "0"; scoreLabel.zPosition = 20; addChild(scoreLabel)
    }
    func title(_ heading: String, subtitle: String) {
        let a = SKLabelNode(fontNamed: "AvenirNext-Heavy")
        a.text = heading; a.fontSize = 32; a.fontColor = .white
        a.position = CGPoint(x: size.width/2, y: size.height*0.67); a.name = "heading"; a.zPosition = 30; addChild(a)
        let b = SKLabelNode(fontNamed: "AvenirNext-Bold")
        b.text = subtitle; b.fontSize = 19; b.fontColor = .white
        b.position = CGPoint(x: size.width/2, y: size.height*0.61); b.name = "hint"; b.zPosition = 30; addChild(b)
    }
    func flap() { player.physicsBody?.velocity = .zero; player.physicsBody?.applyImpulse(CGVector(dx: 0, dy: 115)) }
    override func touchesBegan(_ touches: Set<UITouch>, with event: UIEvent?) {
        if ended { restart() }
        else if !started { started = true; childNode(withName:"heading")?.removeFromParent(); childNode(withName:"hint")?.removeFromParent(); flap() }
        else { flap() }
    }
    func pipe(_ x: CGFloat, _ y: CGFloat, _ h: CGFloat) {
        let p = SKShapeNode(rectOf: CGSize(width: 62, height: max(12,h)), cornerRadius: 6)
        p.zPosition = 5
        p.position = CGPoint(x:x,y:y); p.physicsBody = SKPhysicsBody(rectangleOf: CGSize(width:62,height:max(12,h)))
        p.physicsBody?.isDynamic = false; p.physicsBody?.categoryBitMask = wall
        p.physicsBody?.contactTestBitMask = bird; addChild(p)
        p.run(.sequence([.moveBy(x: -size.width-100, y: 0, duration: 2.5), .removeFromParent()]))
    }
    func spawnPipes() {
        let gap: CGFloat = 190, center = CGFloat.random(in: 150...(size.height-170)), x = size.width+40
        let top = size.height-center-gap/2, bottom = center-gap/2-40
        pipe(x, size.height-top/2, top); pipe(x, 40+bottom/2, bottom)
        let n = SKNode(); n.position = CGPoint(x:x+45,y:center)
        n.physicsBody = SKPhysicsBody(rectangleOf: CGSize(width:8,height:gap-10))
        n.physicsBody?.isDynamic = false; n.physicsBody?.categoryBitMask = gate
        n.physicsBody?.contactTestBitMask = bird; n.physicsBody?.collisionBitMask = 0; n.name = "gate"
        addChild(n); n.run(.sequence([.moveBy(x:-size.width-100,y:0,duration:2.5),.removeFromParent()]))
    }
    func didBegin(_ c: SKPhysicsContact) {
        let a=c.bodyA.categoryBitMask, b=c.bodyB.categoryBitMask
        if (a == bird && b == gate) || (b == bird && a == gate) {
            let n = c.bodyA.node?.name == "gate" ? c.bodyA.node : c.bodyB.node
            if n?.userData?["scored"] as? Bool != true { n?.userData=["scored":true]; score += 1; scoreLabel.text="\(score)" }
        } else if (a == bird && b == wall) || (b == bird && a == wall) { gameOver() }
    }
    func gameOver() {
        guard !ended else { return }; ended=true
        best=max(best,score); UserDefaults.standard.set(best,forKey:"aaronaterBest")
        title("GAME OVER", subtitle:"SCORE \(score)  •  BEST \(best)  •  TAP TO RETRY")
    }
    func restart() {
        removeAllChildren(); score=0; started=false; ended=false; last=0; spawn=0
        setup(); title("AARONATER",subtitle:"TAP TO START")
    }
    override func update(_ t: TimeInterval) {
        guard started && !ended else { return }
        if last == 0 { last=t }; spawn += t-last; last=t
        if spawn > 1.55 { spawn=0; spawnPipes() }
        if player.position.y < 45 || player.position.y > size.height+30 { gameOver() }
    }
}
