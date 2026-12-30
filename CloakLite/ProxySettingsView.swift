import SwiftUI

/// Small sheet for the proxy address.
struct ProxySettingsView: View {
    var onSave: (_ isEnabled: Bool, _ address: String) -> Void

    @Environment(\.dismiss) private var dismiss
    @State private var useProxy: Bool
    @State private var address: String

    init(isEnabled: Bool, address: String, onSave: @escaping (_ isEnabled: Bool, _ address: String) -> Void) {
        self.onSave = onSave
        _useProxy = State(initialValue: isEnabled)
        _address = State(initialValue: address)
    }

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    Toggle("Use proxy", isOn: $useProxy)

                    TextField("Proxy address", text: $address)
                        .keyboardType(.URL)
                        .textInputAutocapitalization(.never)
                        .autocorrectionDisabled()
                        .disabled(!useProxy)
                } header: {
                    Text("Proxy")
                } footer: {
                    Text(footerText)
                        .foregroundStyle(showsInvalidHint ? Color.red : Color.secondary)
                }
            }
            .navigationTitle("Proxy Settings")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Button("Cancel") {
                        dismiss()
                    }
                }
                ToolbarItem(placement: .topBarTrailing) {
                    Button("Save") {
                        onSave(useProxy, trimmedAddress)
                        dismiss()
                    }
                    .disabled(!canSave)
                }
            }
        }
    }

    private var trimmedAddress: String {
        address.trimmingCharacters(in: .whitespacesAndNewlines)
    }

    private var isValid: Bool {
        ProxySettings.makeConfiguration(from: trimmedAddress) != nil
    }

    private var canSave: Bool {
        !useProxy || isValid
    }

    private var showsInvalidHint: Bool {
        useProxy && !trimmedAddress.isEmpty && !isValid
    }

    private var footerText: String {
        if useProxy {
            if trimmedAddress.isEmpty {
                return "Enter a proxy address, for example proxy.example.com:8080."
            }
            if !isValid {
                return "This address is not valid. Use host:port, http://host:port, or socks5://host:port. Login and password are not supported."
            }
        }
        return "host:port or http://host:port uses an HTTP proxy. socks5://host:port uses a SOCKS5 proxy. Open pages reload when you save."
    }
}

#Preview {
    ProxySettingsView(isEnabled: true, address: "proxy.example.com:8080") { _, _ in }
}
