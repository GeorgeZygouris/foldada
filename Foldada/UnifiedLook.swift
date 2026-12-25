import Foundation
import UniformTypeIdentifiers

/// A kind of item that receives the same icon.
enum LookCategory: String, CaseIterable, Identifiable, Sendable {
    case folder = "Folders/Folder"
    case text = "Files/Text"
    case document = "Files/Document"
    case pdf = "Files/PDF"
    case spreadsheet = "Files/Spreadsheet"
    case presentation = "Files/Presentation"
    case image = "Files/Image"
    case drawing = "Files/Drawing"
    case video = "Files/Video"
    case audio = "Files/Audio"
    case ebook = "Files/E-Book"
    case code = "Files/Source Code"
    case web = "Files/Web Page"
    case data = "Files/Data"
    case font = "Files/Font"
    case calendar = "Files/Calendar"
    case contact = "Files/Contact"
    case email = "Files/Email"
    case model = "Files/3D Model"
    case archive = "Files/Archived File"
    case other = "Files/Other File"

    var id: Self { self }

    /// The raw value names the built-in icon.
    var defaultIcon: LibraryImage? { BuiltInCollection.icon(rawValue) }

    /// Off for kinds where a new icon hides a preview, triggers a macOS check or says little about the file.
    var isSelectedByDefault: Bool {
        switch self {
        case .image, .video, .archive, .other: false
        default: true
        }
    }

    private static let extensions: [LookCategory: Set<String>] = [
        .text: ["txt", "md", "markdown", "log"],
        .document: ["doc", "docx", "odt", "rtf", "pages"],
        .spreadsheet: ["xls", "xlsx", "xlsm", "ods", "csv", "tsv", "numbers"],
        .presentation: ["ppt", "pptx", "odp", "key"],
        .drawing: ["svg", "ai", "eps", "psd", "sketch", "fig", "xd", "indd", "afdesign", "afphoto", "afpub"],
        .ebook: ["epub", "mobi", "azw3"],
        .code: ["ts", "tsx", "jsx", "vue", "go", "rs", "kt"],
        .web: ["html", "htm", "css", "webloc", "url"],
        .data: ["json", "xml", "yaml", "yml", "toml", "plist", "sqlite", "db"],
        .calendar: ["ics"],
        .contact: ["vcf"],
        .email: ["eml", "emlx", "msg"],
        .model: ["obj", "stl", "3mf", "usd", "usda", "usdc", "usdz", "dae", "fbx", "blend", "step", "stp"],
        .archive: ["zip", "rar", "7z", "dmg", "iso", "tar", "gz", "bz2", "xz"],
    ]

    private static let types: [(UTType, LookCategory)] = [
        (.pdf, .pdf), (.font, .font), (.image, .image), (.audio, .audio), (.audiovisualContent, .video),
        (.threeDContent, .model), (.diskImage, .archive), (.archive, .archive),
        (.sourceCode, .code), (.script, .code), (.text, .text),
    ]

    init(pathExtension: String, type: UTType?) {
        let name = pathExtension.lowercased()
        self = Self.extensions.first { $0.value.contains(name) }?.key
            ?? Self.types.first { type?.conforms(to: $0.0) == true }?.1
            ?? .other
    }
}

/// The part of a set that is put on a folder's contents.
enum LookPart: Sendable {
    case everything, folders, files

    func includes(_ category: LookCategory) -> Bool {
        switch self {
        case .everything: true
        case .folders: category == .folder
        case .files: category != .folder
        }
    }
}

struct LookItem: Sendable {
    let url: URL
    /// The chosen folder that gives access to the item.
    let folder: URL
    let category: LookCategory
}

struct LookContents: Sendable {
    var items: [LookItem] = []
    var repositories = 0
    var isTruncated = false
}

enum UnifiedLook {
    static let maximumItems = 5000

    /// Lists the folders and files inside the chosen folders without changing them.
    static func scan(
        _ folders: [URL], includingSubfolders: Bool, limit: Int = maximumItems
    ) throws -> LookContents {
        var contents = LookContents()
        for folder in folders {
            let scoped = folder.startAccessingSecurityScopedResource()
            defer { if scoped { folder.stopAccessingSecurityScopedResource() } }
            // A folder icon is a file inside the folder, which would show up as a change in version control.
            guard !isRepository(folder) else {
                contents.repositories += 1
                continue
            }
            var pending = [folder]
            while let current = pending.popLast() {
                try Task.checkCancellation()
                let children: [URL]
                do {
                    children = try list(current)
                } catch {
                    if current == folder { throw error }
                    continue
                }
                for url in children {
                    guard let values = try? url.resourceValues(forKeys: Set(keys)),
                          values.isSymbolicLink != true, values.isAliasFile != true, values.isPackage != true
                    else { continue }
                    let isDirectory = values.isDirectory == true
                    guard isDirectory || values.isRegularFile == true else { continue }
                    if isDirectory, isRepository(url) {
                        contents.repositories += 1
                        continue
                    }
                    guard contents.items.count < limit else {
                        contents.isTruncated = true
                        return contents
                    }
                    contents.items.append(LookItem(
                        url: url, folder: folder,
                        category: isDirectory ? .folder : LookCategory(pathExtension: url.pathExtension, type: values.contentType)
                    ))
                    if isDirectory, includingSubfolders, values.isUbiquitousItem != true { pending.append(url) }
                }
            }
        }
        return contents
    }

    /// The built-in icon that suits a folder's name, in English or Greek.
    static func folderIcon(for name: String, style: String = BuiltInCollection.styles[0]) -> LibraryImage? {
        let key = name.folding(options: [.caseInsensitive, .diacriticInsensitive], locale: Locale(identifier: "en"))
            .replacingOccurrences(of: "ς", with: "σ")
        return folderNames[key].flatMap { BuiltInCollection.icon("Folders/" + $0, style: style) }
    }

    private static let keys: [URLResourceKey] = [
        .isDirectoryKey, .isRegularFileKey, .isSymbolicLinkKey, .isAliasFileKey, .isPackageKey,
        .isUbiquitousItemKey, .contentTypeKey,
    ]

    private static func list(_ folder: URL) throws -> [URL] {
        try FileManager.default.contentsOfDirectory(
            at: folder, includingPropertiesForKeys: keys, options: [.skipsHiddenFiles]
        )
        .sorted { $0.lastPathComponent.localizedStandardCompare($1.lastPathComponent) == .orderedAscending }
    }

    private static func isRepository(_ folder: URL) -> Bool {
        [".git", ".hg", ".svn"].contains {
            FileManager.default.fileExists(atPath: folder.appendingPathComponent($0).path)
        }
    }

    private static let folderNames: [String: String] = Dictionary(uniqueKeysWithValues: [
        "Documents": ["documents", "docs", "εγγραφα"],
        "Downloads": ["downloads", "ληψεισ"],
        "Desktop": ["desktop", "γραφειο", "επιφανεια εργασιασ"],
        "Pictures": ["pictures", "photos", "images", "εικονεσ", "φωτογραφιεσ"],
        "Music": ["music", "audio", "songs", "μουσικη"],
        "Movies": ["movies", "videos", "films", "ταινιεσ", "βιντεο"],
        "Projects": ["projects", "εργα"],
        "Code": ["code", "developer", "development", "source", "src", "κωδικασ"],
        "Work": ["work", "business", "office", "clients", "δουλεια", "εργασια", "πελατεσ"],
        "Archive": ["archive", "archives", "backup", "backups", "old", "αρχειο", "παλια"],
        "Finance": ["finance", "finances", "invoices", "taxes", "bank", "receipts", "οικονομικα", "τιμολογια", "φορολογικα", "αποδειξεισ"],
        "Travel": ["travel", "trips", "holidays", "ταξιδια", "διακοπεσ"],
        "Books": ["books", "library", "reading", "βιβλια"],
        "Home": ["home", "house", "σπιτι"],
        "School": ["school", "university", "studies", "courses", "σχολειο", "πανεπιστημιο", "σπουδεσ", "μαθηματα"],
        "Games": ["games", "παιχνιδια"],
        "Health": ["health", "medical", "υγεια", "ιατρικα"],
        "Ideas": ["ideas", "notes", "ιδεεσ", "σημειωσεισ"],
        "Design": ["design", "designs", "art", "graphics", "σχεδια", "γραφικα"],
        "Private": ["private", "personal", "προσωπικα"],
        "Favorites": ["favorites", "favourites", "αγαπημενα"],
        "Food": ["food", "recipes", "συνταγεσ", "φαγητο"],
        "Nature": ["nature", "garden", "φυση", "κηποσ"],
        "Mail": ["mail", "email", "letters", "αλληλογραφια"],
        "Shopping": ["shopping", "orders", "αγορεσ", "παραγγελιεσ"],
        "Sports": ["sports", "fitness", "training", "αθλητισμοσ", "γυμναστικη"],
        "Science": ["science", "research", "lab", "επιστημη", "ερευνα"],
        "Pets": ["pets", "cats", "dogs", "κατοικιδια", "γατεσ", "σκυλοι"],
        "Theatre": ["theatre", "theater", "events", "tickets", "θεατρο", "εκδηλωσεισ", "εισιτηρια"],
        "Podcasts": ["podcasts", "radio", "recordings", "ραδιοφωνο", "ηχογραφησεισ"],
        "Screenshots": ["screenshots", "captures", "στιγμιοτυπα"],
        "Tools": ["tools", "utilities", "scripts", "εργαλεια"],
        "Family": ["family", "kids", "children", "οικογενεια", "παιδια"],
        "Writing": ["writing", "drafts", "texts", "κειμενα", "προσχεδια"],
        "Cars": ["cars", "car", "vehicles", "αυτοκινητα", "οχηματα"],
        "Maps": ["maps", "places", "χαρτεσ", "μερη"],
        "Plans": ["plans", "planning", "schedule", "calendar", "προγραμμα", "ημερολογιο"],
        "Fashion": ["fashion", "clothes", "μοδα", "ρουχα"],
        "Contracts": ["contracts", "legal", "agreements", "συμβολαια", "νομικα", "συμβασεισ"],
        "Apps": ["apps", "software", "installers", "εφαρμογεσ", "προγραμματα"],
        "Fonts": ["fonts", "typography", "γραμματοσειρεσ", "τυπογραφια"],
        "Wallpapers": ["wallpapers", "backgrounds", "ταπετσαριεσ"],
        "Icons": ["icons", "logos", "branding", "εικονιδια", "λογοτυπα"],
        "Dreams": ["dreams", "inspiration", "moodboard", "ονειρα", "εμπνευση"],
        "Activism": ["activism", "politics", "campaigns", "ακτιβισμοσ", "πολιτικη"],
        "History": ["history", "timeline", "ιστορια"],
        "Space": ["space", "astronomy", "διαστημα", "αστρονομια"],
        "Sea": ["sea", "sailing", "summer", "θαλασσα", "καλοκαιρι"],
        "Drinks": ["drinks", "wine", "cocktails", "ποτα", "κρασια"],
        "Gifts": ["gifts", "birthday", "birthdays", "δωρα", "γενεθλια"],
        "Robots": ["robots", "ai", "automation", "ρομποτ", "τεχνητη νοημοσυνη"],
        "Messages": ["messages", "chats", "comments", "μηνυματα", "σχολια"],
        "Crafts": ["crafts", "diy", "sewing", "χειροτεχνιεσ", "ραπτικη"],
        "Camera": ["camera", "camera roll", "dcim", "φωτογραφικη μηχανη"],
        "Calls": ["calls", "phone", "κλησεισ", "τηλεφωνο"],
        "Weather": ["weather", "climate", "καιροσ"],
        "News": ["news", "newspapers", "articles", "press", "νεα", "αρθρα", "εφημεριδεσ"],
        "Toys": ["toys", "παιχνιδακια"],
        "Reports": ["reports", "statistics", "data", "αναφορεσ", "στατιστικα"],
        "Security": ["security", "passwords", "certificates", "ασφαλεια", "κωδικοι"],
        "Maths": ["maths", "math", "μαθηματικα"],
        "Languages": ["languages", "translations", "γλωσσεσ", "μεταφρασεισ"],
        "Architecture": ["architecture", "buildings", "αρχιτεκτονικη", "κτιρια"],
        "Cycling": ["cycling", "bikes", "ποδηλατα", "ποδηλασια"],
        "Mountains": ["mountains", "hiking", "βουνα", "πεζοπορια"],
        "Camping": ["camping", "outdoors", "κατασκηνωση"],
        "Wedding": ["wedding", "weddings", "γαμοσ"],
        "Magic": ["magic", "μαγεια"],
        "Comics": ["comics", "manga", "κομικσ"],
        "Instruments": ["instruments", "guitar", "sheet music", "μουσικα οργανα", "παρτιτουρεσ"],
        "Postcards": ["postcards", "stamps", "καρτ ποσταλ", "γραμματοσημα"],
        "Electronics": ["electronics", "hardware", "ηλεκτρονικα"],
        "Birds": ["birds", "πουλια"],
        "Insects": ["insects", "εντομα"],
        "Puzzles": ["puzzles", "παζλ", "γριφοι"],
        "Someday": ["someday", "later", "todo", "καποτε", "αργοτερα"],
        "Costumes": ["costumes", "carnival", "στολεσ", "αποκριεσ"],
        "Energy": ["energy", "electricity", "ενεργεια", "ρευμα"],
        "Breakfast": ["breakfast", "brunch", "πρωινο"],
    ].flatMap { icon, names in names.map { ($0, icon) } })
}
