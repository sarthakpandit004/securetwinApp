import SwiftUI

struct ContentView: View {
    @EnvironmentObject var appState: AppState

    var body: some View {
        Group {
            switch appState.authStep {
            case .login:
                LoginView()
            case .otp:
                OTPView()
            case .register1:
                Register1View()
            case .register2:
                Register2View()
            case .register3:
                Register3View()
            case .app:
                MainTabView()
            }
        }
        .animation(.easeInOut(duration: 0.3), value: appState.authStep)
    }
}
