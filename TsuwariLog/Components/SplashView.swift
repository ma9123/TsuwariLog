import SwiftUI

/// 起動直後に表示するスプラッシュ画面
/// iOSの起動画面（LaunchBackground色のみ）と同じ背景色にして、自然につながるようにする
struct SplashView: View {
    var body: some View {
        ZStack {
            Color("LaunchBackground")
                .ignoresSafeArea()

            VStack(spacing: 20) {
                Image("SplashBaby")
                    .resizable()
                    .scaledToFit()
                    .frame(width: 110)
                    .accessibilityHidden(true)

                Text("つわり日記")
                    .font(.appTitle(28))
                    .foregroundStyle(Color(hex: "5C4B3F"))
            }
        }
    }
}

#Preview {
    SplashView()
}
