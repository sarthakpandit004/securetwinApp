import SwiftUI

struct ContentView: View {
    @EnvironmentObject var appState: AppState
    // Single RegisterViewModel shared across all 3 register steps
    @StateObject private var registerVM = RegisterViewModel()

    var body: some View {
        Group {
            switch appState.authStep {
            case .login:
                LoginView()
            case .otp:
                OTPView()
            case .register1:
                Register1View()
                    .environmentObject(registerVM)
            case .register2:
                Register2View()
                    .environmentObject(registerVM)
            case .register3:
                Register3View()
                    .environmentObject(registerVM)
            case .app:
                MainTabView()
            }
        }
        .animation(.easeInOut(duration: 0.3), value: appState.authStep)
        .onAppear { registerVM.attach(appState) }
    }
}
