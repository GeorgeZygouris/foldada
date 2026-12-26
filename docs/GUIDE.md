# Foldada guide

## Icon Editor

Drop an image into the window or choose **Choose Image…**, then drag the image to move it and use **Size** to scale it. **Adjust** holds the exact position controls. Use **Save Image…** to save a transparent 512 × 512 PNG. ICNS export is in the **More** (⋯) menu. The editor protects the original image from export replacement.

## Put an icon on a folder or file

Choose **Put on Folder or File…** and select one or more items in your home folder. Foldada lists each item before you choose **Apply Icon**. **Undo** returns the original icon, and **Restore…** at the top of the window does the same later. Foldada can replace an icon it added earlier. Items with a custom icon from another source, iCloud items, apps, programs and scripts are skipped.

A file icon applies to that file alone. The file's contents stay unchanged. macOS marks items changed by Foldada with its quarantine attribute, which remains after undo. Common documents open without a warning. Avoid adding icons to archives or disk images that contain apps, because macOS may check those apps again when they open.

## Wallpaper Studio

Switch to **Wallpaper Studio** and drop or choose an image. The output starts at the size of the current display. **Output size** also offers Full HD through 5K, and **Adjust** accepts a custom width and height from 16 to 7,680 pixels within a 40-megapixel canvas. Drag the image and use **Size** to frame the crop. Enable **Notch coverage** to add a top black bar. Foldada calculates its height from the current display and image, or uses 8.0% when the display has no notch. **Adjust** changes it from 0.0% to 15.0% in 0.1-percentage-point steps. With coverage enabled, choose only the width. The app scales the image proportionally, then adds height for the bar above it. Use **Save Wallpaper…** to save the preview as a PNG. The exported PNG can be selected in macOS System Settings.

**Enhance resolution** makes images of up to 1,920 × 1,920 pixels clearer with the super-resolution model included with macOS. The option appears when the Mac supports it. Foldada asks before macOS downloads the model from Apple the first time. Images are processed on the Mac and the original file stays unchanged. Themes and versions keep the original image and remember the option.

**Set as Wallpaper** applies the preview to the current display and Space. **Restore Previous**, or **Restore…** at the top of the window, returns to the wallpaper it replaced, also after relaunch, while the Foldada wallpaper is still showing and the earlier file is in the same place. Foldada checks for that file before changing anything and asks first when it cannot return to the current wallpaper. Applied wallpapers stay in Foldada's local storage because macOS and other Spaces may still use them.

Both editors work locally. The first image or frame of a supported image file is imported, with a 32 MB and 64-megapixel input limit.

## Library

**Suggested Sets** pairs wallpapers with icons that go well together. Open a set and choose **Use This Set…**. The window has two steps, and each works without the other:

1. **Wallpaper.** Choose a picture and **Set as Wallpaper**. **Restore Previous** brings back the one it replaced.
2. **Icons.** Choose **Desktop**, **Documents**, **Downloads** or **Another Folder…**, then **Use This Folder**. Foldada lists what is inside, and **Apply to … Items** changes the icons.

The folder needs to have folders or files in it, because Foldada changes their icons and leaves the icon of the chosen folder as it is. A new, empty folder has nothing to change. To give one folder an icon, Control-click a design and choose **Put on Folder or File…**.

The parts of a set also work alone. Click a wallpaper to see it large and choose **Set as Wallpaper** below it. **Apply to Folders…** uses only the folder icons and **Apply to Files…** only the file icons. To put a single icon on something, Control-click it and choose **Put on Folder or File…**. **All Sets** returns to the list.

**Foldada Collection** holds 205 wallpapers and twenty-one icon styles, each with 80 folder icons and 20 file type icons. The bar above it shows only wallpapers, folders or file types, in one style or in all of them. **Apply to Folders…** and **Apply to Files…** next to a style use only that part. The tab next to it shows a folder of your own. Choose the folder once. Foldada shows its images and those in its subfolders as thumbnails with their pixel sizes, and remembers the folder after relaunch. Choose a thumbnail to view it large. The ← and → keys, or the arrows at the sides, move through the images shown in the library. Click the image, or press Space, to see it at its full size with one image pixel for each pixel of the display. Scroll to look around and click again to fit it to the window. Small images that already fit are shown at twice their size. Escape or **Library** returns to the thumbnails. **Set as Wallpaper** below a wallpaper puts it on the desktop directly. **Open in Icon Editor** and **Open in Wallpaper Studio** take the image to an editor, where the **Library** button at the top of the window (⌘[) goes back. The shortcut menu of a thumbnail offers either editor, and **Put on Folder or File…** applies the image as an icon without opening it first. The images stay in place and Foldada has read-only access to the folder. An ICNS file is hidden when the library has another image of the same name.

To give several folders or files their own icons in one step, choose **More (⋯) → Different Icon for Each Item…** in the library and select the items. Choose an icon next to each one, then **Apply Icon**. The picker offers the icons that come with Foldada and the square images of your library folder, or every image in it when none is square. **Add Items…** brings in items from other folders, and items without an icon stay unchanged. **Undo** works per item or for all of them.

## Unify Look

**Unify Look…** in the library gives everything inside a folder the icon of its kind. Pick a set at the top of the window to change every icon at once, or combine any **Folder Style** with any **File Style**. Choose one or more folders and Foldada lists what it found by type, such as folders, PDF files, spreadsheets and audio. Clear the types you want to leave alone, or choose another icon for a type by clicking it. **Include subfolders** covers the folders below as well. **Match folder icons to folder names** gives folders with common English or Greek names, such as Music or Έγγραφα, an icon that suits them.

Only items without a custom icon change. New files added later keep the standard icon until you run it again. Four types start switched off. An icon on an image or video hides its Finder preview, an icon on an archive can make macOS check the apps inside it again, and the last type covers files Foldada does not recognize. The chosen folder itself, apps, programs, scripts and iCloud items stay as they are. So do folders with a Git, Mercurial or Subversion repository, because a folder icon is a file that would show up as a change there. One run covers up to 5,000 items and takes about a minute for every 400.

**Undo All** returns the original icons right after a run. Later, **Restore…** at the top of the window lists the run as one entry with a single **Restore…** button, and **Restore All Icons…** returns everything Foldada changed.

## Save and reopen a theme

After editing, choose **More (⋯) → Save Theme…**. The resulting `.foldadatheme` file contains one design with its editable image and settings. Choose **More (⋯) → Open Theme…** from either tab. Foldada opens the theme in the matching editor automatically. A wallpaper theme restores its output settings and notch coverage as well as its crop controls. Theme files are limited to 96 MB.

## Local version history

Open **More (⋯) → Versions…** from either editor and choose **Save Current Version** to keep a local copy of the image and editing settings. Saved versions stay available after relaunch. Choose **Restore** to reopen a saved design in its editor. If a design is already open, Foldada asks before replacing the current editing state. Use **Delete Version…** to remove individual copies.

## Appearance

Choose **Foldada → Settings…** and set **Appearance** to **System**, **Light** or **Dark**. System follows the Mac.

## Languages

Foldada is available in English and Greek and follows the macOS language order. To choose a language for Foldada alone, use **System Settings → General → Language & Region → Applications**.
