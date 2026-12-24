import SwiftUI

struct AyarlarView: View {
    @AppStorage("isDarkMode") var isDarkMode: Bool = true
    @AppStorage(NewsCountry.preferenceKey) private var selectedCountry: NewsCountry = .turkey

    var body: some View {
        NavigationStack {
            Form {
                Section(header: Text("Tema")) {
                    Toggle("Karanlık Mod", isOn: $isDarkMode)
                        .accessibilityIdentifier("darkMode")
                }

                Section("Haber kaynağı") {
                    Picker("Ülke", selection: $selectedCountry) {
                        ForEach(NewsCountry.allCases, id: \.self) { country in
                            Text(LocalizedStringKey(country.label)).tag(country)
                        }
                    }
                    .accessibilityIdentifier("countryPicker")
                }

                NotificationSettings()
            }
            .navigationTitle("Ayarlar")
        }
    }
}
