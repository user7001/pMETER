import SwiftUI
import AVFoundation
import CoreText

@main struct PatientPetey: App {
    init() {
        if let url = Bundle.main.url(forResource: "IBMPlexMono-SemiBold", withExtension: "ttf") {
            CTFontManagerRegisterFontsForURL(url as CFURL, .process, nil)
        }
    }
    var body: some Scene { WindowGroup { Game() } }
}

final class Round: ObservableObject {
    @Published var count = 0
    @Published var shift: CGFloat = 0
    let audio = Effects()
}

struct Game: View {
    @Environment(\.accessibilityReduceMotion) var reduceMotion
    @StateObject private var round = Round()
    private var count: Int { round.count }
    @AppStorage("sound") private var sound = true
    private var audio: Effects { round.audio }
    private var shift: CGFloat { round.shift }
    private let aqua = Color(red: 9/255, green: 213/255, blue: 254/255)
    private let colors = [0x19e46d,0x19e46d,0x66e645,0xa5e330,0xdcec22,0xffcf14,0xff9510,0xff6012,0xff331a,0xe51110,0xb20009]
    private var full: Bool { count == 10 }
    private var tint: Color {
        let c = colors[count]
        return Color(red: Double(c >> 16)/255, green: Double((c >> 8)&255)/255, blue: Double(c&255)/255)
    }
    private func reset() { round.count = 0; audio.stop() }
    private func press() {
        guard !full else { reset(); return }
        round.count += 1
        if sound { audio.play(full) }
        if full { UINotificationFeedbackGenerator().notificationOccurred(.error) }
        else { UIImpactFeedbackGenerator(style: count < 5 ? .light : .heavy).impactOccurred(intensity: 0.2 + Double(count)*0.08) }
    }
    var body: some View {
        GeometryReader { geo in
            let w = min(geo.size.width * 0.91, (geo.size.height - 48) / 2.08)
            let h = w * 1.56
            VStack(spacing:w*0.028) {
                HStack {
                    Text("ISAAC'S PATIENCE METER")
                    Spacer()
                    Text("\(count*10)%")
                }.font(.custom("IBMPlexMono-SemiBold", size:w*0.061))
                HStack(spacing:w*0.05) {
                    Image("Petey").resizable().frame(width:w*2.34,height:h)
                        .offset(x: full ? -w*0.78 : count >= 5 ? 0 : w*0.78)
                        .frame(width:w*0.78,height:h).clipped()
                        .offset(x:full ? shift : 0,y:full ? 0 : shift)
                        .accessibilityLabel(full ? "Screaming Isaac" : count >= 5 ? "Annoyed Isaac" : "Patient Isaac")
                    ZStack(alignment:.bottom) {
                        tint.frame(height:h*max(0.02,Double(count)/10))
                        VStack(spacing:0) {
                            ForEach(0..<10) { _ in Color.clear.overlay(alignment:.top){Color.black.frame(height:2)} }
                        }
                    }.frame(width:w*0.17,height:h).overlay(Rectangle().strokeBorder(aqua,lineWidth:2))
                    .animation(.easeOut(duration:0.14),value:count)
                }
                Button(action:press) {
                    Text(full ? "PLAY AGAIN" : "TEST ISAAC'S PATIENCE (don't)")
                        .font(.custom("IBMPlexMono-SemiBold",size:w*(full ? 0.063 : 0.05)))
                        .lineLimit(1).minimumScaleFactor(0.85)
                        .frame(width:w,height:max(46,w*0.16))
                        .contentShape(Rectangle()).overlay(Rectangle().strokeBorder(aqua,lineWidth:2))
                }
                HStack {
                    Button(sound ? "SOUND ON" : "SOUND OFF") { sound.toggle(); if sound { audio.play(false) } else { audio.stop() } }.frame(height:44)
                    Spacer()
                    Button("RESET",action:reset).frame(height:44)
                }.font(.custom("IBMPlexMono-SemiBold",size:max(14,w*0.043)))
                Text("ISAAC'S MAX CAPACITY\nHAS BEEN REACHED")
                    .font(.custom("IBMPlexMono-SemiBold",size:w*0.054))
                    .multilineTextAlignment(.center).opacity(full ? 1 : 0)
            }
            .frame(width:w).frame(maxWidth:.infinity,maxHeight:.infinity)
            .foregroundStyle(aqua).buttonStyle(.plain)
            .task(id:count) {
                round.shift = 0
                guard count > 0, !reduceMotion else { return }
                for i in 0..<(full ? 8 : 1) {
                    if Task.isCancelled { return }
                    round.shift = i.isMultiple(of:2) ? -4 : 4
                    try? await Task.sleep(for:.milliseconds(65))
                }
                if !Task.isCancelled { round.shift = 0 }
            }
        }.background(Color.black.ignoresSafeArea())
    }
}

final class Effects {
    private lazy var players = ["tap","limit"].map { name -> AVAudioPlayer? in
        guard let url = Bundle.main.url(forResource:name,withExtension:"wav") else { return nil }
        let p = try? AVAudioPlayer(contentsOf:url)
        p?.prepareToPlay()
        return p
    }
    func stop() { players.forEach { $0?.stop(); $0?.currentTime = 0 } }
    func play(_ full: Bool) {
        let session = AVAudioSession.sharedInstance()
        do {
            if session.category != .playback || !session.categoryOptions.contains(.mixWithOthers) {
                try session.setCategory(.playback, mode: .default, options: [.mixWithOthers])
            }
            try session.setActive(true)
        } catch {
            print("Audio session unavailable", error)
        }
        stop()
        players[full ? 1 : 0]?.play()
    }
}
