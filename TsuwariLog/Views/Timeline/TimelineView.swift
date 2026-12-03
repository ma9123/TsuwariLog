import SwiftUI
import SwiftData

/// メイン画面：タイムライン
struct TimelineView: View {
    @Query(sort: \LogEntry.timestamp, order: .reverse) private var entries: [LogEntry]
    @Environment(\.modelContext) private var modelContext
    @Environment(\.isStorageUnavailable) private var isStorageUnavailable
    @State private var showCategorySheet = false
    @State private var selectedCategory: RecordCategory?
    @State private var entryToEdit: LogEntry?
    @State private var entryToDelete: LogEntry?
    @State private var showDeleteAlert = false
    @State private var showStatistics = false
    @State private var showSettings = false
    @State private var showCalendar = false
    @State private var scrollToDate: Date?

    /// 日付でグループ化した記録を取得
    private var entriesByDate: [(date: Date, entries: [LogEntry])] {
        let calendar = Calendar.current
        let grouped = Dictionary(grouping: entries) { entry in
            calendar.startOfDay(for: entry.timestamp)
        }
        return grouped
            .map { (date: $0.key, entries: $0.value.sorted { $0.timestamp > $1.timestamp }) }
            .sorted { $0.date > $1.date }
    }

    var body: some View {
        ZStack {
            Color.appBackground
                .ignoresSafeArea()
            
            VStack(spacing: 0) {
                // ヘッダー
                TimelineHeader(showStatistics: $showStatistics, showSettings: $showSettings, showCalendar: $showCalendar)

                // データを保存できない状態の警告
                if isStorageUnavailable {
                    StorageWarningBanner()
                }

                // 妊娠週数バナー
                PregnancyWeekBanner()

                // タイムラインコンテンツ
                if entries.isEmpty {
                    TimelineEmptyState()
                } else {
                    ScrollViewReader { proxy in
                        ScrollView {
                            LazyVStack(spacing: 0, pinnedViews: [.sectionHeaders]) {
                                ForEach(entriesByDate, id: \.date) { dateGroup in
                                    Section {
                                        TimelineDateSection(
                                            entries: dateGroup.entries,
                                            onEdit: { entry in entryToEdit = entry },
                                            onDelete: { entry in
                                                entryToDelete = entry
                                                showDeleteAlert = true
                                            }
                                        )
                                    } header: {
                                        DateSectionHeader(date: dateGroup.date)
                                    }
                                    .id(dateGroup.date)
                                }
                            }
                            .padding(.bottom, 100) // FAB用の余白
                        }
                        .onChange(of: scrollToDate) { _, newDate in
                            if let targetDate = newDate {
                                // 該当日付または最も近い日付にスクロール
                                let calendar = Calendar.current
                                let targetDay = calendar.startOfDay(for: targetDate)

                                // 完全一致を探す
                                if let exactMatch = entriesByDate.first(where: { calendar.isDate($0.date, inSameDayAs: targetDay) }) {
                                    withAnimation {
                                        proxy.scrollTo(exactMatch.date, anchor: .top)
                                    }
                                } else {
                                    // 一番近い過去の日付を探す
                                    if let closestDate = entriesByDate.first(where: { $0.date <= targetDay })?.date {
                                        withAnimation {
                                            proxy.scrollTo(closestDate, anchor: .top)
                                        }
                                    }
                                }
                                scrollToDate = nil
                            }
                        }
                    }
                }
            }

            // フローティング追加ボタン
            VStack {
                Spacer()
                HStack {
                    Spacer()
                    FloatingAddButton {
                        showCategorySheet = true
                    }
                    .padding(.trailing, Design.paddingL)
                    .padding(.bottom, Design.paddingL)
                }
            }
        }
        .sheet(isPresented: $showCategorySheet) {
            CategorySelectionSheet(selectedCategory: $selectedCategory)
                .presentationDetents([.medium])
                .presentationDragIndicator(.visible)
        }
        .fullScreenCover(item: $selectedCategory) { category in
            EntryRouter(category: category, modelContext: modelContext) {
                selectedCategory = nil
            }
        }
        .fullScreenCover(item: $entryToEdit) { entry in
            EntryEditRouter(entry: entry, modelContext: modelContext) {
                entryToEdit = nil
            }
        }
        .alert("この記録を削除しますか？", isPresented: $showDeleteAlert) {
            Button("キャンセル", role: .cancel) {
                entryToDelete = nil
            }
            Button("削除", role: .destructive) {
                if let entry = entryToDelete {
                    modelContext.delete(entry)
                    entryToDelete = nil
                }
            }
        } message: {
            Text("この操作は取り消せません")
        }
        .fullScreenCover(isPresented: $showStatistics) {
            StatisticsView()
        }
        .fullScreenCover(isPresented: $showSettings) {
            SettingsView()
        }
        .sheet(isPresented: $showCalendar) {
            CalendarView { selectedDate in
                scrollToDate = selectedDate
            }
            // 6週分のカレンダーが収まる高さ。引っ張れば全画面にも広げられる
            .presentationDetents([.height(550), .large])
            .presentationDragIndicator(.visible)
        }
    }
}

/// タイムラインヘッダー
struct TimelineHeader: View {
    @Binding var showStatistics: Bool
    @Binding var showSettings: Bool
    @Binding var showCalendar: Bool

    var body: some View {
        HStack {
            Button(action: { showCalendar = true }) {
                Image(systemName: "calendar")
                    .font(.system(size: 20))
                    .foregroundStyle(Color.textPrimary)
            }

            Spacer()

            Text("つわり日記")
                .font(.appTitle(18))
                .foregroundStyle(Color.textPrimary)

            Spacer()

            HStack(spacing: 16) {
                Button(action: { showStatistics = true }) {
                    Image(systemName: "chart.line.uptrend.xyaxis")
                        .font(.system(size: 18))
                        .foregroundStyle(Color.textPrimary)
                }

                Button(action: { showSettings = true }) {
                    Image(systemName: "ellipsis")
                        .font(.system(size: 18))
                        .foregroundStyle(Color.textPrimary)
                }
            }
        }
        .padding(.horizontal, Design.paddingM)
        .padding(.vertical, Design.paddingS)
        .background(Color.cardBackground)
    }
}

/// 空の状態表示
struct TimelineEmptyState: View {
    var body: some View {
        VStack(spacing: Design.paddingL) {
            Spacer()

            // イラスト
            Image("MoodGood")
                .resizable()
                .scaledToFit()
                .frame(width: 80, height: 80)
                .opacity(0.8)

            VStack(spacing: Design.paddingS) {
                Text("まだ記録がありません")
                    .font(.appHeadline())
                    .foregroundStyle(Color.textPrimary)

                Text("右下の＋ボタンから\n今日の体調を記録してみましょう")
                    .font(.appBody())
                    .foregroundStyle(Color.textSecondary)
                    .multilineTextAlignment(.center)
            }

            Spacer()
            Spacer()
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .padding(.horizontal, Design.paddingL)
    }
}

/// 妊娠週数バナー
struct PregnancyWeekBanner: View {
    @StateObject private var settings = UserSettings.shared

    var body: some View {
        if let weekString = settings.pregnancyWeekString {
            HStack(spacing: Design.paddingS) {
                Image(systemName: "heart.fill")
                    .font(.system(size: 14))
                    .foregroundStyle(Color.symptomPastel)

                Text("現在 \(weekString)")
                    .font(.appBody())
                    .foregroundStyle(Color.textPrimary)

                Spacer()

                if let daysString = settings.daysUntilDueString {
                    Text(daysString)
                        .font(.appCaption())
                        .foregroundStyle(Color.textSecondary)
                }
            }
            .padding(.horizontal, Design.paddingM)
            .padding(.vertical, Design.paddingS)
            .background(Color.moodPastel.opacity(0.5))
        }
    }
}

/// 日付セクションヘッダー
struct DateSectionHeader: View {
    let date: Date

    var body: some View {
        HStack(spacing: 8) {
            HStack(spacing: 2) {
                Text("\(date.month)")
                    .font(.appTitle(20))
                    .foregroundStyle(Color.textPrimary)
                Text("月")
                    .font(.appTitle(15))
                    .foregroundStyle(Color.textPrimary)
                Text("\(date.day)")
                    .font(.appTitle(20))
                    .foregroundStyle(Color.textPrimary)
                Text("日")
                    .font(.appTitle(15))
                    .foregroundStyle(Color.textPrimary)
            }

            Text(date.weekdayString)
                .font(.appSubheadline())
                .foregroundStyle(Color.textSecondary)
                .frame(width: 22, height: 22)
                .background(
                    Circle()
                        .fill(Color.primaryBlue.opacity(0.1))
                )

            Spacer()
        }
        .padding(.horizontal, Design.paddingM)
        .padding(.vertical, Design.paddingS)
        .background(Color.appBackground)
    }
}

/// 日付セクション内のエントリーリスト
struct TimelineDateSection: View {
    let entries: [LogEntry]
    let onEdit: (LogEntry) -> Void
    let onDelete: (LogEntry) -> Void

    var body: some View {
        ZStack(alignment: .leading) {
            // 縦線（カードの下に描画）
            Rectangle()
                .fill(Color.timelineLine)
                .frame(width: Design.timelineLineWidth)
                .padding(.leading, Design.timelineLineLeading)

            // カードリスト
            VStack(spacing: Design.cardSpacing) {
                ForEach(entries) { entry in
                    TimelineCard(
                        entry: entry,
                        onEdit: { onEdit(entry) },
                        onDelete: { onDelete(entry) }
                    )
                }
            }
            .padding(.horizontal, Design.paddingXL)
        }
    }
}

/// タイムラインカード（アイコン内蔵）
struct TimelineCard: View {
    let entry: LogEntry
    let onEdit: () -> Void
    let onDelete: () -> Void

    // 気分の場合、具体的なレベルを取得
    private var moodLevel: MoodLevel? {
        if case .mood(let level) = entry.content {
            return level
        }
        return nil
    }

    var body: some View {
        HStack(spacing: Design.paddingM) {
            // カテゴリアイコン
            CategoryIcon(
                category: entry.category,
                size: .small,
                moodLevel: moodLevel
            )

            // コンテンツ
            VStack(alignment: .leading, spacing: 4) {
                Text(entry.timeString)
                    .font(.appCaption())
                    .foregroundStyle(Color.textSecondary)

                // 通院・健診の場合は病院名をグレーで表示
                if case .clinic(let type, let hospitalName, let note, let prescription) = entry.content {
                    VStack(alignment: .leading, spacing: 2) {
                        Text(type.rawValue)
                            .font(.appHeadline(16))
                            .foregroundStyle(Color.textPrimary)

                        if let name = hospitalName, !name.isEmpty {
                            Text(name)
                                .font(.appCaption())
                                .foregroundStyle(Color.textSecondary)
                                .lineLimit(1)
                        }

                        // 処方された薬
                        if let medicine = prescription, !medicine.isEmpty {
                            Text("処方：\(medicine)")
                                .font(.appCaption())
                                .foregroundStyle(Color.textSecondary)
                                .lineLimit(2)
                        }

                        // メモ
                        if let noteText = note, !noteText.isEmpty {
                            Text(noteText)
                                .font(.appCaption())
                                .foregroundStyle(Color.textSecondary)
                                .lineLimit(2)
                        }
                    }
                } else if case .memo = entry.content {
                    // メモは普通の太さで表示
                    Text(entry.summaryText)
                        .font(.appBody(16))
                        .foregroundStyle(Color.textPrimary)
                        .lineLimit(2)
                } else {
                    Text(entry.summaryText)
                        .font(.appHeadline(16))
                        .foregroundStyle(Color.textPrimary)
                        .lineLimit(2)
                }
            }

            Spacer()

            // メニューボタン
            Menu {
                Button(action: onEdit) {
                    Label("編集", systemImage: "pencil")
                }
                Button(role: .destructive, action: onDelete) {
                    Label("削除", systemImage: "trash")
                }
            } label: {
                Image(systemName: "ellipsis")
                    .font(.system(size: 14))
                    .foregroundStyle(Color.textSecondary)
                    .frame(width: 32, height: 32)
            }
        }
        .padding(.horizontal, Design.cardPadding)
        .padding(.vertical, Design.cardPadding - 6)
        .background(
            ZStack {
                // 白背景（縦線を隠す）
                RoundedRectangle(cornerRadius: Design.cardRadius)
                    .fill(Color.cardBackground)

                // カテゴリ別のパステルカラーオーバーレイ（気分以外）
                if entry.category != .mood {
                    RoundedRectangle(cornerRadius: Design.cardRadius)
                        .fill(entry.category.pastelColor.opacity(0.2))
                }
            }
        )
        .shadow(color: Color.black.opacity(0.05), radius: 4, x: 0, y: 2)
    }
}

/// 入力画面ルーター（新規作成用）
struct EntryRouter: View {
    let category: RecordCategory
    let modelContext: ModelContext
    let onDismiss: () -> Void

    var body: some View {
        switch category {
        case .mood:
            MoodEntryView(modelContext: modelContext, onDismiss: onDismiss)
        case .symptom:
            SymptomEntryView(modelContext: modelContext, onDismiss: onDismiss)
        case .food:
            FoodEntryView(modelContext: modelContext, onDismiss: onDismiss)
        case .weight:
            WeightEntryView(modelContext: modelContext, onDismiss: onDismiss)
        case .hydration:
            HydrationEntryView(modelContext: modelContext, onDismiss: onDismiss)
        case .clinic:
            ClinicEntryView(modelContext: modelContext, onDismiss: onDismiss)
        case .memo:
            MemoEntryView(modelContext: modelContext, onDismiss: onDismiss)
        }
    }
}

/// 編集画面ルーター（既存エントリー編集用）
struct EntryEditRouter: View {
    let entry: LogEntry
    let modelContext: ModelContext
    let onDismiss: () -> Void

    var body: some View {
        switch entry.category {
        case .mood:
            MoodEntryView(modelContext: modelContext, existingEntry: entry, onDismiss: onDismiss)
        case .symptom:
            SymptomEntryView(modelContext: modelContext, existingEntry: entry, onDismiss: onDismiss)
        case .food:
            FoodEntryView(modelContext: modelContext, existingEntry: entry, onDismiss: onDismiss)
        case .weight:
            WeightEntryView(modelContext: modelContext, existingEntry: entry, onDismiss: onDismiss)
        case .hydration:
            HydrationEntryView(modelContext: modelContext, existingEntry: entry, onDismiss: onDismiss)
        case .clinic:
            ClinicEntryView(modelContext: modelContext, existingEntry: entry, onDismiss: onDismiss)
        case .memo:
            MemoEntryView(modelContext: modelContext, existingEntry: entry, onDismiss: onDismiss)
        }
    }
}

#Preview {
    TimelineView()
}
