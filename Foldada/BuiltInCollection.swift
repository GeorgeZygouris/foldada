import Foundation

/// The wallpapers and icons that ship with Foldada.
enum BuiltInCollection {
    /// Styles that each draw the same folders and file types.
    static let styles = [
        "Cut Paper", "Daydream", "Black Flag", "Moonlight", "Headlines", "Cabaret", "Blueprint", "Herbarium", "Airmail",
        "Engraving", "Matchbox", "Tintype", "Merz", "Enamel", "Big Heads",
        "Linocut", "Tarot", "Voyage",
        "Chaos", "Keyhole", "Contraption",
    ]

    static let wallpapers = section("Wallpapers", title: String(localized: "Wallpapers"))
    static let icons = styles.flatMap { [folders(in: $0), files(in: $0)] }.compactMap { $0 }
    static let sections = [wallpapers].compactMap { $0 } + icons

    static let sets: [StudioSet] = [
        StudioSet("Daydream", folders: "Daydream", files: "Daydream", wallpapers: [
            "Stairs to Nowhere", "Eye Balloon", "Kept Cloud", "Chance Meeting", "Fish Weather",
            "Egg at Dawn", "House Leaving", "Open Cage", "Field of Eyes", "Eyes Open",
            "Balloon People", "Cacti in Love", "Umbrella Migration", "Not the End",
        ]),
        StudioSet("Black Flag", folders: "Black Flag", files: "Black Flag", wallpapers: [
            "Black Flag", "Black Cat", "No Masters", "Bread and Roses",
            "Wooden Shoe", "Barricade", "Red Wedge", "Loud Silence", "Eyes Open",
            "Broken Chain", "Mutual Aid", "Dandelion Uprising", "Free Press",
        ]),
        StudioSet("Moonlight", folders: "Moonlight", files: "Moonlight", wallpapers: [
            "The Moon", "Moth Hour", "Everyday Stars", "Moon in Bed", "Moon on the Line", "Fish Night Song",
            "Rocket in the Eye", "I Want It", "Piano Pier", "Pea-Green Boat",
            "Fishing for Time", "Candle Range", "Key Forest",
        ]),
        StudioSet("Front Page", folders: "Headlines", files: "Headlines", wallpapers: [
            "Stop Press", "Typewriter Weather", "Poem by Scissors", "Manifesto", "Eye Machine",
            "Alphabet on Strike", "Honest Blot", "Free Press", "Punctuation Party",
        ]),
        StudioSet("Cabaret", folders: "Cabaret", files: "Cabaret", wallpapers: [
            "Elephant Tonight", "Tea for Nobody", "Snail Parade", "Marionettes",
            "Late Rabbit", "Skeleton Evening", "Ace of Nothing", "Not the End",
        ]),
        StudioSet("Cut Paper", folders: "Cut Paper", files: "Cut Paper", wallpapers: [
            "Clock Head", "Dada Evening", "Airship Post", "Gramophone Garden", "Paper City", "And", "Eyes Open",
        ]),
        StudioSet("Machine Age", folders: "Cut Paper", files: "Headlines", wallpapers: [
            "Machine Portrait", "Train to Zero", "Love Parade", "Mechano", "Clockwork Fish",
            "Gear Garden",
        ]),
        StudioSet("Drawing Board", folders: "Blueprint", files: "Blueprint", wallpapers: [
            "Plan for Nothing", "Folding a Cloud", "Anatomy of a Hat", "Underground Nowhere", "Cloud Factory",
        ]),
        StudioSet("Herbarium", folders: "Herbarium", files: "Herbarium", wallpapers: [
            "Herbarium of Things", "Mushroom Parliament", "Cabinet of Wings", "Dandelion Uprising", "Hand Garden",
        ]),
        StudioSet("Airmail", folders: "Airmail", files: "Airmail", wallpapers: [
            "Airmail to Nobody", "Pigeon Post", "Postcard from the Moon", "Stamp Republic", "Ticket Wall",
        ]),
        StudioSet("Loud Room", folders: "Headlines", files: "Cabaret", wallpapers: [
            "Noise Orchestra", "Yes No Perhaps", "Punctuation Party", "Domino Parade", "Sound Poem",
        ]),
        StudioSet("Deep Water", folders: "Moonlight", files: "Daydream", wallpapers: [
            "Medusa Choir", "Paper Wave", "Night Whale", "Piano Pier", "Fish Night Song",
            "Fish at Rush Hour", "Bed at Sea",
        ]),
        StudioSet("Strange Garden", folders: "Cabaret", files: "Cut Paper", wallpapers: [
            "Hand Garden", "Gear Garden", "Market Gentleman", "Field of Eyes",
        ]),
        StudioSet("Bad Weather", folders: "Daydream", files: "Headlines", wallpapers: [
            "Raining Letters", "Rain of Hats", "Kept Cloud", "Typewriter Weather",
            "Chess Storm", "Cloud Factory", "Umbrella Migration",
        ]),
        StudioSet("Night Shift", folders: "Moonlight", files: "Black Flag", wallpapers: [
            "Juggler of Worlds", "Black Cat", "Radio Rings", "Moon on the Line", "Night Whale",
            "Flying Library", "Candle Range",
        ]),
        StudioSet("Sweet Nonsense", folders: "Cabaret", files: "Daydream", wallpapers: [
            "Holy Plumbing", "King Spiral", "Door for Nobody", "Sound Poem", "Turned Heads", "Maze for One",
        ]),
        StudioSet("Old Photographs", folders: "Tintype", files: "Tintype", wallpapers: [
            "Cabinet Card", "Stereo Card", "First of May", "Silent Picture", "Cabinet of Curiosities", "Magic Lantern",
        ]),
        StudioSet("Matchbox", folders: "Matchbox", files: "Matchbox", wallpapers: [
            "Matchbox Wall", "Black Cat Tea", "Tonic Shelf", "Velocipede Club", "Seed Packets",
        ]),
        StudioSet("Engraver’s Desk", folders: "Engraving", files: "Engraving", wallpapers: [
            "Phrenology of a Dream", "Map of Elsewhere", "No Masters Almanac", "Printers Case", "Telegrams",
        ]),
        StudioSet("Travelling Fair", folders: "Matchbox", files: "Tintype", wallpapers: [
            "Circus of Nothing", "Cards of Chance", "Game Without Winners", "Paper Dolls",
            "Waltz for One Shoe", "Magic Lantern",
        ]),
        StudioSet("Grand Tour", folders: "Airmail", files: "Engraving", wallpapers: [
            "Luggage Labels", "Airship Excursion", "Map of Elsewhere", "Telegrams", "Postcard from the Moon",
        ]),
        StudioSet("First of May", folders: "Tintype", files: "Black Flag", wallpapers: [
            "First of May", "Wanted Tomorrow", "No Masters Almanac", "Printers Case", "Velocipede Club", "Bread and Roses",
        ]),
        StudioSet("Faces of Dada", folders: "Big Heads", files: "Big Heads", wallpapers: [
            "Hugo Ball", "Emmy Hennings", "Sophie Taeuber-Arp", "Tristan Tzara",
            "Hannah Höch", "Raoul Hausmann", "Kurt Schwitters", "Marcel Duchamp",
            "Francis Picabia", "The Baroness", "Man Ray", "Hans Arp",
        ]),
        StudioSet("Famous Works", folders: "Merz", files: "Big Heads", wallpapers: [
            "Museum Piece", "The Improved Lady", "Karawane", "Merzbau",
            "Kitchen Knife", "Dada Fair", "Cabaret Voltaire", "Squares by Chance",
            "Dada Evening", "Turned Heads", "Holy Plumbing", "Machine Portrait",
        ]),
        StudioSet("Merz", folders: "Merz", files: "Merz", wallpapers: [
            "Kurt Schwitters", "Merzbau", "And", "Kitchen Knife",
            "Squares by Chance", "Ticket Wall",
        ]),
        StudioSet("Night at the Cabaret", folders: "Cabaret", files: "Big Heads", wallpapers: [
            "Cabaret Voltaire", "Karawane", "Hugo Ball", "Emmy Hennings",
            "Sound Poem", "Marionettes",
        ]),
        StudioSet("Laws of Chance", folders: "Big Heads", files: "Merz", wallpapers: [
            "Poem from a Hat", "Squares by Chance", "Checkmate Tomorrow", "Important Nothing",
            "Clock Without a Boss", "Hans Arp", "Cards of Chance",
        ]),
        StudioSet("Corner Shop", folders: "Enamel", files: "Matchbox", wallpapers: [
            "Corner Shop", "Sardine Club", "Barber of Zürich", "Enamel Street",
            "Tonic Shelf", "Black Cat Tea", "Seed Packets",
        ]),
        StudioSet("Enamel Street", folders: "Enamel", files: "Enamel", wallpapers: [
            "Enamel Street", "Barber of Zürich", "Corner Shop", "Clock Without a Boss",
            "The Reply Typewriter",
        ]),
        StudioSet("Grand Hotel", folders: "Tintype", files: "Enamel", wallpapers: [
            "Hotel of Lost Keys", "Luggage Labels", "The Reply Typewriter", "Fortune Machine",
            "Airship Excursion",
        ]),
        StudioSet("Toy Shop", folders: "Matchbox", files: "Big Heads", wallpapers: [
            "Toy Shop Window", "Fortune Machine", "Circus of Nothing", "Game Without Winners",
            "Paper Dolls",
        ]),
        StudioSet("Travel Bureau", folders: "Voyage", files: "Voyage", wallpapers: [
            "Visit Yesterday", "Nowhere Express", "Ski the Stairs", "Lighthouse Eye",
            "Comet Timetable", "Airship Excursion",
        ]),
        StudioSet("Fortune Tellers", folders: "Tarot", files: "Tarot", wallpapers: [
            "Major Nonsense", "Palm Reading", "Wheel of Perhaps", "Star Map",
            "Fortune Machine", "The Moon", "Cards of Chance",
        ]),
        StudioSet("Street Prints", folders: "Linocut", files: "Linocut", wallpapers: [
            "Machines on Strike", "Birds Without Borders", "Library for Everyone", "Garden Takes the Square",
            "Free Press", "Bread and Roses",
        ]),
        StudioSet("Observatory", folders: "Tarot", files: "Voyage", wallpapers: [
            "Star Map", "Planet Repair Shop", "Comet Timetable", "Call from the Moon",
            "Juggler of Worlds", "Rocket in the Eye",
        ]),
        StudioSet("Paper Zoo", folders: "Voyage", files: "Big Heads", wallpapers: [
            "Animal Registry", "Long-Distance Giraffe", "Flamingo Umbrellas", "Cat Quartet",
            "Birds Without Borders", "Elephant Tonight",
        ]),
        StudioSet("Midnight Kitchen", folders: "Enamel", files: "Linocut", wallpapers: [
            "Supper for Clocks", "Recipe for Rain", "Tea for Nobody", "Egg at Dawn",
            "Corner Shop",
        ]),
        StudioSet("Strange Rooms", folders: "Daydream", files: "Tarot", wallpapers: [
            "Room with Weather", "Drawers of the Sea", "Call from the Moon", "Library for Everyone",
            "Moon in Bed", "Door for Nobody",
        ]),
        StudioSet("Small Orchestra", folders: "Linocut", files: "Merz", wallpapers: [
            "Cat Quartet", "Hammer Symphony", "Noise Orchestra", "Gramophone Garden",
            "Piano Pier",
        ]),
        StudioSet("Beautiful Disorder", folders: "Chaos", files: "Chaos", wallpapers: [
            "Manifesto Whirlpool", "Order and Its Crumbs", "Chance Did It", "Time in Pieces",
            "Noise in Red and Black", "The City Shouts",
        ]),
        StudioSet("Against War", folders: "Linocut", files: "Chaos", wallpapers: [
            "Louder Than Cannons", "Medals for Nothing", "Borders Cut to Pieces", "Birds Without Borders",
            "Broken Chain",
        ]),
        StudioSet("Useless Machines", folders: "Contraption", files: "Contraption", wallpapers: [
            "Machine for Buttering Clouds", "Automatic Politeness", "Thinking Device", "Medals for Nothing",
            "Bicycle for Standing Still", "Museum of Useless Things",
        ]),
        StudioSet("Behind the Keyhole", folders: "Keyhole", files: "Keyhole", wallpapers: [
            "Desert of Keyholes", "Stairs into the Eye", "Coat with a Sky Inside", "The Sea Wears a Suit",
            "The Moon Hatches", "Orchard of Hands",
        ]),
        StudioSet("Logic on Holiday", folders: "Contraption", files: "Keyhole", wallpapers: [
            "Logic Falls Downstairs", "Thinking Device", "Time in Pieces", "Order and Its Crumbs",
            "Major Nonsense",
        ]),
        StudioSet("Vote for Nobody", folders: "Black Flag", files: "Contraption", wallpapers: [
            "A Vote for Nobody", "Payable in Soup", "The Crowd Is a Wave", "Automatic Politeness",
            "Machines on Strike",
        ]),
        StudioSet("Dream Harvest", folders: "Daydream", files: "Keyhole", wallpapers: [
            "Orchard of Hands", "The Moon Hatches", "The Sea Wears a Suit", "Drawers of the Sea",
            "Room with Weather",
        ]),
        StudioSet("Noise Poem", folders: "Chaos", files: "Merz", wallpapers: [
            "Noise in Red and Black", "Louder Than Cannons", "Manifesto Whirlpool", "The City Shouts",
            "Sound Poem", "Hammer Symphony",
        ]),
    ]

    static func folders(in style: String) -> LibrarySection? { styleSections[style]?.folders }
    static func files(in style: String) -> LibrarySection? { styleSections[style]?.files }

    /// The style and kind of a section of icons, or nothing for wallpapers and library folders.
    static func look(of section: LibrarySection) -> (style: String, part: LookPart)? {
        for style in styles {
            if section.path == folders(in: style)?.path { return (style, .folders) }
            if section.path == files(in: style)?.path { return (style, .files) }
        }
        return nil
    }

    /// Finds an icon by its folder and English name, such as "Files/PDF".
    static func icon(_ name: String, style: String = styles[0]) -> LibraryImage? {
        images[path(name, in: style)]
    }

    static func wallpaper(_ name: String) -> LibraryImage? {
        wallpapers?.images.first { fileTitle($0) == name }
    }

    private static let styleSections = Dictionary(uniqueKeysWithValues: styles.map { style in
        (style, (
            folders: section(path("Folders", in: style), title: String(localized: "Folders · \(style)")),
            files: section(path("Files", in: style), title: String(localized: "File Types · \(style)"))
        ))
    })

    private static let images = Dictionary(uniqueKeysWithValues: icons.flatMap { section in
        section.images.map { ("\(section.path.dropFirst())/\(fileTitle($0))", $0) }
    })

    /// The first style sits directly in the collection folder.
    private static func path(_ name: String, in style: String) -> String {
        style == styles[0] ? name : "Styles/\(style)/\(name)"
    }

    /// Wallpaper files start with a number that sets their order.
    private static func fileTitle(_ image: LibraryImage) -> String {
        image.url.deletingPathExtension().lastPathComponent.replacing(#/^\d+ - /#, with: "")
    }

    private static func section(_ name: String, title: String) -> LibrarySection? {
        guard let folder = Bundle.main.url(forResource: "Collection", withExtension: nil)?.appendingPathComponent(name),
              let found = try? StudioLibrary.scan(folder).sections.first
        else { return nil }
        let images = found.images.map { image in
            let key = fileTitle(image)
            return LibraryImage(
                url: image.url, modified: image.modified,
                title: Bundle.main.localizedString(forKey: key, value: key, table: nil)
            )
        }
        // The leading slash keeps this apart from the relative paths of a library folder.
        return LibrarySection(path: "/" + name, images: images, title: title)
    }
}

/// Wallpapers and icon styles that go well together.
struct StudioSet: Identifiable, Hashable, Sendable {
    let name: String
    let folderStyle: String
    let fileStyle: String
    let wallpaperNames: [String]

    init(_ name: String, folders: String, files: String, wallpapers: [String]) {
        self.name = name
        folderStyle = folders
        fileStyle = files
        wallpaperNames = wallpapers
    }

    var id: String { name }

    var wallpapers: [LibraryImage] { wallpaperNames.compactMap(BuiltInCollection.wallpaper) }

    var sections: [LibrarySection] {
        [
            LibrarySection(path: "/Set/\(name)", images: wallpapers, title: String(localized: "Wallpapers")),
            BuiltInCollection.folders(in: folderStyle),
            BuiltInCollection.files(in: fileStyle),
        ].compactMap { $0 }
    }

    /// Icons that show the character of the set.
    var preview: [LibraryImage] {
        ["Folders/Folder", "Folders/Music", "Files/Text", "Files/Image"].compactMap(icon)
    }

    func icon(_ name: String) -> LibraryImage? {
        BuiltInCollection.icon(name, style: name.hasPrefix("Folders/") ? folderStyle : fileStyle)
    }
}
