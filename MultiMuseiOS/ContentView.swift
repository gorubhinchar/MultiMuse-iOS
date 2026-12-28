import SwiftUI
import WebKit

struct Account: Identifiable, Codable {
    var id = UUID()
    var name: String
    var note: String = ""          // gmail yahan save hoti hai
    var category: String = ""
    var windowTitle: String = ""
    var favorite: Bool = false
    var service: String = "muse"   // muse / chatgpt / gemini
    var colorHex: String = ""
    var title: String {
        // Recent apps / window par sirf gmail dikhegi
        if !note.isEmpty { return note }
        if !windowTitle.isEmpty { return windowTitle }
        return name
    }
    var url: String {
        switch service {
        case "chatgpt": return "https://chatgpt.com"
        case "gemini": return "https://gemini.google.com"
        default: return "https://muse.ai"
        }
    }
}

struct ServiceInfo: Identifiable {
    let id: String; let name: String; let icon: String
    let colors: [Color]; let sub: String
}
let SERVICES: [ServiceInfo] = [
    .init(id: "muse", name: "Muse", icon: "M",
          colors: [.purple, .blue], sub: "Category andar — History, Story, Video khud banao"),
    .init(id: "chatgpt", name: "ChatGPT", icon: "C",
          colors: [Color(red: 0.06, green: 0.64, blue: 0.50), Color(red: 0.02, green: 0.47, blue: 0.35)],
          sub: "Seedhi account list, category nahi"),
    .init(id: "gemini", name: "Gemini", icon: "G",
          colors: [.blue, .purple], sub: "Seedhi account list, category nahi"),
]

final class Store: ObservableObject {
    @Published var accounts: [Account] = []
    @Published var categories: [String] = []
    init() { load() }
    func load() {
        let d = UserDefaults.standard
        if let data = d.data(forKey: "accounts"),
           let list = try? JSONDecoder().decode([Account].self, from: data), !list.isEmpty {
            accounts = list
            // purane account Muse section me, ChatGPT/Gemini slot jodo
            if !accounts.contains(where: { $0.service == "chatgpt" }) {
                accounts += (1...5).map { Account(name: "ChatGPT 0\($0)", service: "chatgpt") }
            }
            if !accounts.contains(where: { $0.service == "gemini" }) {
                accounts += (1...5).map { Account(name: "Gemini 0\($0)", service: "gemini") }
            }
        } else {
            accounts = (1...20).map { Account(name: "Account \($0)", service: "muse") }
                + (1...5).map { Account(name: "ChatGPT 0\($0)", service: "chatgpt") }
                + (1...5).map { Account(name: "Gemini 0\($0)", service: "gemini") }
        }
        categories = d.stringArray(forKey: "categories") ?? []
        save()
    }
    func save() {
        let d = UserDefaults.standard
        if let data = try? JSONEncoder().encode(accounts) { d.set(data, forKey: "accounts") }
        d.set(categories, forKey: "categories")
    }
}

struct ContentView: View {
    @StateObject var store = Store()
    @AppStorage("pinHash") var pinHash = ""
    @State var unlocked = false
    var body: some View {
        if !pinHash.isEmpty && !unlocked {
            PINView(pinHash: pinHash) { unlocked = true }
        } else {
            HomeView(store: store, pinHash: $pinHash)
        }
    }
}

struct PINView: View {
    let pinHash: String
    var onUnlock: () -> Void
    @State var pin = ""
    @State var wrong = false
    var body: some View {
        VStack(spacing: 20) {
            Text("🔒").font(.system(size: 54))
            Text("PIN Daalo").font(.title.bold())
            SecureField("••••", text: $pin)
                .keyboardType(.numberPad)
                .multilineTextAlignment(.center)
                .font(.title)
                .padding()
                .background(Color.gray.opacity(0.15))
                .clipShape(Capsule())
                .padding(.horizontal, 60)
            if wrong { Text("Galat PIN").foregroundColor(.red) }
            Button("Khol Do") {
                if pin == pinHash { onUnlock() } else { wrong = true; pin = "" }
            }
            .buttonStyle(.borderedProminent).clipShape(Capsule())
        }
    }
}

struct HomeView: View {
    @ObservedObject var store: Store
    @Binding var pinHash: String
    @State var showPIN = false
    @State var newPIN = ""
    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 18) {
                    Text("Version 2 — Muse · ChatGPT · Gemini")
                        .font(.subheadline.bold()).foregroundColor(.cyan)
                    Text("Konsa section kholna hai?").font(.title.bold())
                    ForEach(SERVICES) { sv in
                        NavigationLink {
                            SectionView(store: store, service: sv)
                        } label: {
                            VStack(alignment: .leading, spacing: 12) {
                                HStack(spacing: 16) {
                                    Text(sv.icon).font(.system(size: 40, weight: .bold))
                                        .foregroundColor(sv.colors[0])
                                        .frame(width: 72, height: 72)
                                        .background(Color.white)
                                        .clipShape(RoundedRectangle(cornerRadius: 20))
                                    VStack(alignment: .leading, spacing: 6) {
                                        Text(sv.name).font(.system(size: 34, weight: .bold))
                                        let list = store.accounts.filter { $0.service == sv.id }
                                        Text("\(list.count) account · \(sv.sub)")
                                            .font(.subheadline).opacity(0.92)
                                    }
                                }
                                Text("Section Kholo  >").font(.headline)
                                    .foregroundColor(sv.colors[0])
                                    .frame(maxWidth: .infinity).padding(.vertical, 13)
                                    .background(Color.white).clipShape(Capsule())
                            }
                            .foregroundColor(.white).padding(24)
                            .background(LinearGradient(colors: sv.colors,
                                                       startPoint: .leading, endPoint: .trailing))
                            .clipShape(RoundedRectangle(cornerRadius: 30))
                        }
                    }
                    Text("🔒 PIN Lock · Login permanent saved · 200-300 account bana sakte ho · Recent apps me gmail dikhegi")
                        .font(.footnote).foregroundColor(.secondary)
                }
                .padding()
            }
            .navigationTitle("Multi Muse")
            .toolbar {
                Menu("🧰 Menu") {
                    Button(pinHash.isEmpty ? "🔒 PIN Lagao" : "🔒 PIN Badlo/Hatao") { showPIN = true }
                }
            }
            .alert("PIN Lock", isPresented: $showPIN) {
                TextField("Naya PIN 4-8 digit (khali = PIN hatao)", text: $newPIN)
                    .keyboardType(.numberPad)
                Button("Save") { pinHash = newPIN; newPIN = "" }
                Button("Cancel", role: .cancel) { newPIN = "" }
            }
        }
    }
}

struct SectionView: View {
    @ObservedObject var store: Store
    let service: ServiceInfo
    @State var selectedCategory = "All"
    @State var search = ""
    @State var editing: Account?
    @State var showAddCategory = false
    @State var newCategory = ""

    var filtered: [Account] {
        store.accounts.filter { a in
            a.service == service.id &&
            (service.id != "muse" || selectedCategory == "All" || a.category == selectedCategory) &&
            (search.isEmpty || a.name.localizedCaseInsensitiveContains(search)
             || a.note.localizedCaseInsensitiveContains(search)
             || a.category.localizedCaseInsensitiveContains(search))
        }.sorted { ($0.favorite ? 0 : 1) < ($1.favorite ? 0 : 1) }
    }

    var body: some View {
        VStack(spacing: 10) {
            if service.id == "muse" {
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack {
                        tab("🏠 All", value: "All")
                        ForEach(store.categories, id: \.self) { tab($0, value: $0) }
                        Button("＋ Category") { showAddCategory = true }
                            .buttonStyle(.bordered).clipShape(Capsule())
                    }.padding(.horizontal)
                }
            }
            List(filtered) { a in
                NavigationLink {
                    AccountWebView(account: a).navigationTitle(a.title)
                } label: {
                    VStack(alignment: .leading, spacing: 3) {
                        HStack {
                            Text(a.name).font(.headline).lineLimit(1)
                            if a.favorite { Text("★").foregroundColor(.yellow) }
                            Spacer()
                            Button("✎") { editing = a }.buttonStyle(.borderless)
                        }
                        if !a.note.isEmpty {
                            Text(a.note).font(.subheadline)
                                .foregroundColor(.secondary).lineLimit(1)
                        }
                        if service.id == "muse" && !a.category.isEmpty {
                            Text(a.category).font(.caption).foregroundColor(.purple)
                        }
                    }
                }
            }
            .listStyle(.plain)
        }
        .navigationTitle("\(service.name) Accounts")
        .searchable(text: $search, prompt: "Naam ya gmail khojo")
        .toolbar {
            Menu("🧰 Menu") {
                Button("＋ Add Account") {
                    let n = store.accounts.filter { $0.service == service.id }.count + 1
                    let a = Account(name: "\(service.name) \(n)", service: service.id)
                    store.accounts.append(a); store.save(); editing = a
                }
                if service.id == "muse" {
                    Button("🏷️ Category Banao") { showAddCategory = true }
                }
            }
        }
        .sheet(item: $editing) { a in EditView(store: store, account: a) }
        .alert("Category Banao", isPresented: $showAddCategory) {
            TextField("Category ka naam", text: $newCategory)
            Button("Banao") {
                let c = newCategory.trimmingCharacters(in: .whitespaces)
                if !c.isEmpty && !store.categories.contains(c) {
                    store.categories.append(c); store.save()
                }
                newCategory = ""
            }
            Button("Cancel", role: .cancel) { newCategory = "" }
        }
    }

    func tab(_ label: String, value: String) -> some View {
        Button(label) { selectedCategory = value }
            .buttonStyle(.borderedProminent)
            .tint(selectedCategory == value ? .purple : .gray)
            .clipShape(Capsule())
    }
}

struct EditView: View {
    @ObservedObject var store: Store
    @State var account: Account
    @State var newCategory = ""
    @Environment(\.dismiss) var dismiss
    var body: some View {
        NavigationStack {
            Form {
                TextField("Account ka naam", text: $account.name)
                TextField("Gmail likho — dekhte hi pata chalega", text: $account.note)
                if account.service == "muse" {
                    Picker("Category", selection: $account.category) {
                        Text("Koi nahi").tag("")
                        ForEach(store.categories, id: \.self) { Text($0).tag($0) }
                    }
                    TextField("Ya nayi category likho", text: $newCategory)
                }
                Toggle("Favourite ★", isOn: $account.favorite)
                Button("Account Delete Karo", role: .destructive) {
                    store.accounts.removeAll { $0.id == account.id }
                    store.save(); dismiss()
                }
            }
            .navigationTitle("✎ \(account.name)")
            .toolbar {
                Button("Save") {
                    let c = newCategory.trimmingCharacters(in: .whitespaces)
                    if !c.isEmpty {
                        account.category = c
                        if !store.categories.contains(c) { store.categories.append(c) }
                    }
                    if let i = store.accounts.firstIndex(where: { $0.id == account.id }) {
                        store.accounts[i] = account
                    }
                    store.save(); dismiss()
                }
            }
        }
    }
}

struct AccountWebView: UIViewRepresentable {
    let account: Account
    func makeUIView(context: Context) -> WKWebView {
        let config = WKWebViewConfiguration()
        if #available(iOS 17.0, *) {
            config.websiteDataStore = WKWebsiteDataStore(forIdentifier: account.id)
        }
        let web = WKWebView(frame: .zero, configuration: config)
        web.allowsBackForwardNavigationGestures = true
        web.customUserAgent = "Mozilla/5.0 (iPhone; CPU iPhone OS 17_0 like Mac OS X) AppleWebKit/605.1.15 (KHTML, like Gecko) Version/17.0 Mobile/15E148 Safari/604.1"
        if let url = URL(string: account.url) {
            web.load(URLRequest(url: url))
        }
        return web
    }
    func updateUIView(_ uiView: WKWebView, context: Context) {}
}
