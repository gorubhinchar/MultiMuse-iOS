import SwiftUI
import WebKit

struct Account: Identifiable, Codable {
    var id = UUID()
    var name: String
    var note: String = ""
    var category: String = ""
    var windowTitle: String = ""
    var favorite: Bool = false
    var title: String {
        if !windowTitle.isEmpty { return windowTitle }
        return note.isEmpty ? name : "\(name) — \(note)"
    }
}

final class Store: ObservableObject {
    @Published var accounts: [Account] = []
    @Published var categories: [String] = []
    init() { load() }
    func load() {
        let d = UserDefaults.standard
        if let data = d.data(forKey: "accounts"),
           let list = try? JSONDecoder().decode([Account].self, from: data) {
            accounts = list
        } else {
            accounts = (1...20).map { Account(name: "Account \($0)") }
        }
        categories = d.stringArray(forKey: "categories") ?? []
    }
    func save() {
        let d = UserDefaults.standard
        if let data = try? JSONEncoder().encode(accounts) { d.set(data, forKey: "accounts") }
        d.set(categories, forKey: "categories")
    }
}

struct ContentView: View {
    @StateObject var store = Store()
    @State var selectedCategory = "All"
    @State var search = ""
    @State var editing: Account?
    @State var showAddCategory = false
    @State var newCategory = ""

    var filtered: [Account] {
        store.accounts.filter { a in
            (selectedCategory == "All" || a.category == selectedCategory) &&
            (search.isEmpty || a.name.localizedCaseInsensitiveContains(search)
             || a.note.localizedCaseInsensitiveContains(search)
             || a.category.localizedCaseInsensitiveContains(search))
        }.sorted { ($0.favorite ? 0 : 1) < ($1.favorite ? 0 : 1) }
    }

    var body: some View {
        NavigationStack {
            VStack(spacing: 10) {
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack {
                        tab("🏠 All", value: "All")
                        ForEach(store.categories, id: \.self) { tab($0, value: $0) }
                        Button("＋ Category") { showAddCategory = true }
                            .buttonStyle(.bordered)
                    }.padding(.horizontal)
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
                            if !a.category.isEmpty {
                                Text(a.category).font(.caption).foregroundColor(.purple)
                            }
                        }
                    }
                }
                .listStyle(.plain)
            }
            .navigationTitle("Multi Muse")
            .searchable(text: $search, prompt: "Naam ya gmail khojo")
            .toolbar {
                Menu("🧰 Menu") {
                    Button("＋ Add Account") {
                        let a = Account(name: "Account \(store.accounts.count + 1)")
                        store.accounts.append(a); store.save(); editing = a
                    }
                    Button("🏷️ Category Banao") { showAddCategory = true }
                }
            }
            .sheet(item: $editing) { a in
                EditView(store: store, account: a)
            }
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
    }

    func tab(_ label: String, value: String) -> some View {
        Button(label) { selectedCategory = value }
            .buttonStyle(.borderedProminent)
            .tint(selectedCategory == value ? .purple : .gray)
    }
}

struct EditView: View {
    @ObservedObject var store: Store
    @State var account: Account
    @Environment(\.dismiss) var dismiss
    var body: some View {
        NavigationStack {
            Form {
                TextField("Account ka naam", text: $account.name)
                TextField("Neeche wala text (Family / gmail)", text: $account.note)
                TextField("Window par dikhne wala naam", text: $account.windowTitle)
                Picker("Category", selection: $account.category) {
                    Text("Koi nahi").tag("")
                    ForEach(store.categories, id: \.self) { Text($0).tag($0) }
                }
                Toggle("Favourite ★", isOn: $account.favorite)
                Button("Account Delete Karo", role: .destructive) {
                    store.accounts.removeAll { $0.id == account.id }
                    store.save(); dismiss()
                }
            }
            .navigationTitle("Account Edit")
            .toolbar {
                Button("Save") {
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
        // Har account ka apna alag login data (iOS 17+)
        if #available(iOS 17.0, *) {
            config.websiteDataStore = WKWebsiteDataStore(forIdentifier: account.id)
        }
        let web = WKWebView(frame: .zero, configuration: config)
        web.allowsBackForwardNavigationGestures = true
        web.customUserAgent = "Mozilla/5.0 (iPhone; CPU iPhone OS 17_0 like Mac OS X) AppleWebKit/605.1.15 (KHTML, like Gecko) Version/17.0 Mobile/15E148 Safari/604.1"
        if let url = URL(string: "https://muse.ai") {
            web.load(URLRequest(url: url))
        }
        return web
    }
    func updateUIView(_ uiView: WKWebView, context: Context) {}
}
