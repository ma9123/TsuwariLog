import SwiftUI
import SwiftData

struct ContentView: View {
    @State private var showSplash = true

    var body: some View {
        ZStack {
            TimelineView()

            if showSplash {
                SplashView()
                    .transition(.opacity)
                    .zIndex(1)
            }
        }
        .task {
            // スプラッシュを少し見せてから、ふわっとタイムラインに切り替える
            try? await Task.sleep(for: .seconds(1.0))
            withAnimation(.easeOut(duration: 0.4)) {
                showSplash = false
            }
        }
    }
}

#Preview {
    let config = ModelConfiguration(isStoredInMemoryOnly: true)
    let container = try! ModelContainer(for: LogEntry.self, configurations: config)
    return ContentView()
        .modelContainer(container)
}
