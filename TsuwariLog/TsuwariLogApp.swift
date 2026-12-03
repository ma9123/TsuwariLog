//
//  TsuwariLogApp.swift
//  TsuwariLog
//
//  Created by 伊藤真依 on 2026/09/01.
//

import SwiftUI
import SwiftData
import os

@main
struct TsuwariLogApp: App {
    private let modelContainer: ModelContainer
    /// 通常の保存先を使えず、メモリ内ストアで起動しているか
    private let isStorageUnavailable: Bool

    init() {
        (modelContainer, isStorageUnavailable) = Self.makeModelContainer()

        // アプリ起動時にリマインダーを再スケジュール
        UserSettings.shared.setupRemindersOnLaunch()
    }

    var body: some Scene {
        WindowGroup {
            ContentView()
                .environment(\.isStorageUnavailable, isStorageUnavailable)
        }
        .modelContainer(modelContainer)
    }

    /// SwiftDataのコンテナを作成する
    /// `.modelContainer(for:)` は作成に失敗するとその場でクラッシュするため、自前で作成して失敗時に備える
    /// - Returns: コンテナと、メモリ内ストアで代用しているかどうか
    private static func makeModelContainer() -> (ModelContainer, isFallback: Bool) {
        let logger = Logger(subsystem: "com.mito.tsuwarilog", category: "ModelContainer")

        // 初回起動時は Application Support フォルダが存在しないため、先に作成しておく
        if let supportURL = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask).first {
            do {
                try FileManager.default.createDirectory(at: supportURL, withIntermediateDirectories: true)
            } catch {
                logger.error("Application Supportフォルダの作成に失敗: \(error.localizedDescription)")
            }
        }

        do {
            return (try ModelContainer(for: LogEntry.self), false)
        } catch {
            logger.error("ModelContainerの作成に失敗、メモリ内ストアで起動: \(error.localizedDescription)")
        }

        // 最終手段：保存はされないが、クラッシュせずに起動できるようにする
        do {
            let config = ModelConfiguration(isStoredInMemoryOnly: true)
            return (try ModelContainer(for: LogEntry.self, configurations: config), true)
        } catch {
            fatalError("ModelContainerを作成できませんでした: \(error)")
        }
    }
}
