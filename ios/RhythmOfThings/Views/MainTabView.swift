import SwiftUI

struct MainTabView: View {
    @EnvironmentObject private var appState: AppState

    var body: some View {
        ZStack(alignment: .bottom) {
            Group {
                switch appState.selectedTab {
                case .capture: CaptureStudioView()
                case .library: RhythmCollectionView()
                case .mixer: LifeMixerView()
                case .export: ShareSaveView()
                }
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)

            CustomTabBar(selected: $appState.selectedTab)
        }
        .ignoresSafeArea(.keyboard)
        .preferredColorScheme(.dark)
        .id(appState.languageManager.currentLanguage.rawValue)
        .overlay(alignment: .top) {
            if let toast = appState.toastMessage {
                ToastView(message: toast)
                    .padding(.top, 56)
                    .transition(.move(edge: .top).combined(with: .opacity))
            }
        }
        .animation(.easeInOut, value: appState.toastMessage)
    }
}
