![A collage of a one-eyed figure in a bowler hat with a black flag in one hand and scissors in the other](docs/images/collage.jpg)

# Foldada

Foldada turns your own images into folder icons, file icons and wallpapers on the Mac. It is free, open source and works entirely on your computer.

![Suggested sets of wallpapers and icons in the library](docs/images/library.png)

## What it does

- **Folder and file icons.** Frame an image and put it on one item or many. You can also give each item its own icon in one step.
- **Wallpapers.** Crop an image to your display, hide the notch behind a black bar, make small images clearer and set the result as your wallpaper.
- **Ready-made collection.** Start with 205 wallpapers and 2,100 folder and file type icons in twenty-one styles, drawn from Dada, surreal and anarchist imagery and old printed paper.
- **Suggested sets.** Forty-seven sets pair wallpapers with matching icons. Use a whole set, or only one wallpaper, only the folders or only the file icons from it.
- **Unify Look.** Give a whole folder one style by file type. Items that already have their own icon stay as they are.
- **Library.** Choose a folder of images and browse it as thumbnails. Open any design at its full size and move to the next one with the arrow keys. Your files stay where they are.
- **Undo.** Return an item to its original icon or go back to the previous wallpaper, also after closing the app.
- **Themes and versions.** Save a design with its settings, keep earlier versions and share a theme as one file.

The app is available in English and Greek, with a light and a dark appearance.

| Wallpaper Studio | Icon Editor |
| --- | --- |
| ![The Machine for Buttering Clouds wallpaper in Wallpaper Studio](docs/images/wallpaper-studio.png) | ![A Contraption folder icon in the Icon Editor](docs/images/icon-editor.png) |

## The collection

Dada began in Zurich in 1916, in the middle of a war that everyone called reasonable. Its artists answered with nonsense, chance, noise and laughter, and mocked war, borders, authority and serious art. The collection follows them. Three things meet in it, held together by Dada humor.

- **Anarchism:** black flags, black cats, broken chains, shared bread and no masters.
- **Surrealism:** eyes that watch the sky, stairs to nowhere and a bed that sails at night.
- **Collage:** torn newspapers, ransom letters, tickets, stamps and scissors.

Some pictures are pure disorder with a reason behind it, such as a map cut to pieces or logic falling downstairs. Others are machines that refuse to be useful.

The icons come in twenty-one styles: Cut Paper, Daydream, Black Flag, Moonlight, Headlines, Cabaret, Blueprint, Herbarium, Airmail, Engraving, Matchbox, Tintype, Merz, Enamel, Big Heads, Linocut, Tarot, Voyage, Chaos, Keyhole and Contraption. Each has 80 folders and 20 file types.

![The same icons in all twenty-one styles](docs/images/styles.png)

A set brings wallpapers and icons together. **Use This Set…** puts its wallpaper on your desktop and its icons on what is inside a folder, or only one of the two.

![The Behind the Keyhole set with six wallpapers and folders in the Keyhole style](docs/images/set.png)

![The Use This Set window: choose a wallpaper, then where the icons go](docs/images/use-set.png)

Click a design to see it large, go to the next one with the arrow keys, and click again for its full size.

![The Sea Wears a Suit wallpaper open in the library preview](docs/images/preview.png)

The whole collection can be browsed by kind and style.

![Folder icons in the Chaos style, filtered in the Foldada Collection](docs/images/collection.png)

Every picture is newly drawn for Foldada. The [asset register](docs/ASSET_REGISTER.md) lists the historical works that inspired them.

## Install

Foldada needs macOS 26 or later. There is no ready-made download yet, so build it with a current version of Xcode. Development uses Xcode 27.2.

1. Download or clone [this repository](https://github.com/GeorgeZygouris/foldada).
2. Open `Foldada.xcodeproj` in Xcode.
3. Choose the **Foldada** scheme and **My Mac**, then press **Run**.

No other software or developer account is needed.

## First steps

1. Drop an image into the window.
2. Drag it into place and set its **Size**.
3. Choose **Put on Folder or File…** in the Icon Editor, or **Set as Wallpaper** in Wallpaper Studio.

To undo anything later, choose **Restore…** at the top of the window. It brings back the previous wallpaper and the original icons. The [guide](docs/GUIDE.md) explains every feature.

## Good to know

- Icons work on ordinary folders and files in your home folder. Apps, iCloud items and items with a custom icon from another app are skipped.
- Changing an icon leaves the contents of the file as they are. macOS marks the item with its quarantine attribute, which stays after undo.
- **Restore Previous** needs the earlier wallpaper file to be in the same place. Foldada asks first when it cannot return to the current wallpaper.
- The first use of **Enhance resolution** may need a model that macOS downloads from Apple. Foldada asks before the download starts.
- Foldada has been tested on macOS 27 with Apple silicon and one display. Other setups may behave differently.

## Privacy

Images, themes and history stay on your Mac. Foldada has no account, no analytics and no network access of its own. It runs in the macOS App Sandbox and reaches only the files and folders you choose.

## Project documents

- [Guide](docs/GUIDE.md), [safety rules](docs/SAFETY.md) and [roadmap](ROADMAP.md)
- [Project map](PROJECT_MAP.md), [architecture](docs/ARCHITECTURE.md), [requirements](docs/REQUIREMENTS.md) and [project charter](docs/PROJECT_CHARTER.md)
- [Apple API validation](docs/APPLE_API_VALIDATION.md) and [open-source research](docs/OPEN_SOURCE_RESEARCH.md)
- [Public release checklist](docs/RELEASE.md), [asset register](docs/ASSET_REGISTER.md), [naming review](docs/NAMING_REVIEW.md) and [third-party notices](THIRD_PARTY_NOTICES.md)

## License

Foldada is created by Dadaist and released under the [MIT License](LICENSE).
