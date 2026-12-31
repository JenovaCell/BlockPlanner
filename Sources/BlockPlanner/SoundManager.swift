import Foundation
import AVFoundation

final class SoundManager {
    static let shared = SoundManager()
    private var players: [String: AVAudioPlayer] = [:]

    enum Effect: String {
        case click, pop, xp, levelUp = "levelup"
    }

    func play(_ effect: Effect, enabled: Bool) {
        guard enabled else { return }
        if let player = players[effect.rawValue] {
            player.currentTime = 0
            player.play()
            return
        }
        guard let url = find(effect.rawValue),
              let player = try? AVAudioPlayer(contentsOf: url) else { return }
        player.prepareToPlay()
        players[effect.rawValue] = player
        player.play()
    }

    private func find(_ name: String) -> URL? {
        if let url = Bundle.main.url(forResource: name, withExtension: "wav", subdirectory: "Sounds") { return url }
        if let url = Bundle.main.url(forResource: name, withExtension: "wav") { return url }
        #if SWIFT_PACKAGE
        if let url = Bundle.module.url(forResource: name, withExtension: "wav", subdirectory: "Sounds") { return url }
        if let url = Bundle.module.url(forResource: name, withExtension: "wav") { return url }
        #endif
        return nil
    }
}
