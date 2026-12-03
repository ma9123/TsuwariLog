import SwiftUI

/// データ保存ができない状態（メモリ内ストアで起動中）であることを知らせる環境値
extension EnvironmentValues {
    @Entry var isStorageUnavailable: Bool = false
}

/// データを保存できない状態のときにタイムライン上部に表示する警告
struct StorageWarningBanner: View {
    var body: some View {
        HStack(alignment: .top, spacing: Design.paddingS) {
            Image(systemName: "exclamationmark.triangle.fill")
                .font(.system(size: 16))
                .foregroundStyle(Color.selectionOrange)

            VStack(alignment: .leading, spacing: 4) {
                Text("データを保存できない状態です")
                    .font(.appHeadline(15))
                    .foregroundStyle(Color.textPrimary)

                Text("いま記録した内容は、アプリを閉じると消えてしまいます。アプリを終了して、もう一度開いてください。")
                    .font(.appSubheadline())
                    .foregroundStyle(Color.textSecondary)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
        .padding(Design.paddingM)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(
            RoundedRectangle(cornerRadius: Design.cardRadius)
                .fill(Color.symptomPastel)
        )
        .padding(.horizontal, Design.paddingM)
        .padding(.vertical, Design.paddingS)
    }
}

#Preview {
    VStack {
        StorageWarningBanner()
        Spacer()
    }
    .background(Color.appBackground)
}
