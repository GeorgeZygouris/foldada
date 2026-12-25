# Asset register

The counts below describe the existing collection as reported at project kickoff. Phase 0.0 records the inventory without inspecting, copying or modifying the source files.

| Collection | Count | Storage | Naming | License | Public distribution rights |
| --- | ---: | --- | --- | --- | --- |
| Folder icons | 40 | Outside the repository | Pending | Pending | Pending |
| File icons | 12 | Outside the repository | Pending | Pending | Pending |
| DADA wallpaper | 1 | Outside the repository | Pending | Pending | Pending |

The collection is kept in the local sibling directory `DADAFORM-assets`, next to the repository. All 53 assets remain excluded from source control and public deliverables pending clearance. Before inclusion, verify item-level names, origin, authorship and rightsholder, record the applicable license and evidence of public redistribution rights, and document attribution and modification terms. Keep uncleared assets outside the repository. Use independently cleared fixtures for future development.

On December 24, 2026 the PNG files were checked for origin data. In the top folder, 14 wallpaper images carry Content Credentials that name OpenAI and mark the image as AI-generated. The 40 folder icons, the 12 file icons and two derived wallpapers carry no origin data, so the owner needs to confirm how they were made. The [OpenAI terms for Europe](https://openai.com/policies/eu-terms-of-use/) updated on January 16, 2026 assign output to the user, note that similar output may be given to others, and prohibit presenting it as human-made. Any source images supplied as input need their own clearance.

Six more wallpapers were generated from code written for Foldada with Claude on the same date. They use no material from the collection and render lettering with fonts installed on macOS. They are kept outside the repository and are not released.

## Collection included with Foldada

| Assets | Count | Location | Origin | License |
| --- | ---: | --- | --- | --- |
| Wallpapers | 125 | `Foldada/Collection/Wallpapers` | Drawn by `design/collection/wallpapers.mjs`, `more-wallpapers.mjs`, `late-wallpapers.mjs`, `last-wallpapers.mjs`, `readme-collage.mjs` and `vintage-wallpapers.mjs` | MIT |
| Folder icons | 80 | `Foldada/Collection/Folders` | Drawn by `design/collection/icons.mjs` | MIT |
| File type icons | 20 | `Foldada/Collection/Files` | Drawn by `design/collection/icons.mjs` | MIT |
| Icons in eleven more styles | 1,100 | `Foldada/Collection/Styles` | Drawn by `design/collection/styles.mjs` | MIT |

These 1,325 images were generated on December 24 and 25, 2026 from code written for Foldada with Claude. Every image is a new collage with English lettering. None contains a photograph, a scan or a copy of an existing artwork. Paper, halftone figures, music sheets and newsprint text are all drawn or invented by the same code. The screenshots in `docs/images` show this collection. The collage at the top of the README is the middle of the wallpaper Eyes Open. Lettering is rendered as pixels with fonts installed on macOS and no font file is included. `design/collection/export.sh` recreates the images with Node.js and Google Chrome.

The wallpapers in `vintage-wallpapers.mjs` and the styles Engraving, Matchbox and Tintype follow the general look of printed paper from about 1860 to 1930, such as cabinet cards, matchbox labels, circus bills, remedy bottles, seed packets and banknote engraving. They copy no particular item. All names, brands and texts on them are invented, apart from the café name Le Chat Noir and common slogans.

### Dada works behind the collection

| Foldada | Reference | What was taken from it |
| --- | --- | --- |
| Dada Evening | Theo van Doesburg and Kurt Schwitters, *Kleine Dada Soirée*, 1922 | Red DADA lettering printed in several directions over small text |
| Sound Poem | Hugo Ball, *Karawane* and his cardboard costume, Cabaret Voltaire, 1916 | Lines of the poem, each set in another typeface, and a newly drawn figure in tubes, cape and hat |
| Turned Heads | Sophie Taeuber-Arp, *Dada Heads*, 1918–1920 | Turned heads divided into painted fields, newly drawn |
| And | Kurt Schwitters, Merz pictures, from 1919 | Found tickets, wood, wheels and a fragment of a word |
| Machine Portrait | Francis Picabia, machine portraits in *291*, 1915 | A person shown as a machine with inscriptions, newly drawn |
| Marionettes | Sophie Taeuber-Arp, marionettes for *King Stag*, 1918 | Puppets of turned cones, cylinders and balls, newly drawn |
| Fish Night Song | Christian Morgenstern, *Fisches Nachtgesang*, 1905 | The poem made only of dashes and curves, in a new sea scene |
| Raining Letters | Guillaume Apollinaire, *Il pleut*, 1916 | Sentences that fall like rain, with new English text |
| Radio Rings | Francis Picabia, *Optophone I*, 1922 | Black and cream rings, with a newly drawn listener |
| Holy Plumbing | Elsa von Freytag-Loringhoven and Morton Schamberg, *God*, 1917 | A plumbing trap raised on a mitre box, newly drawn |
| King Spiral | Alfred Jarry, *Ubu Roi*, 1896 | A pear-shaped king with a spiral, newly drawn |
| Love Parade | Francis Picabia, *Parade amoureuse*, 1917 | Two machines as a couple, newly drawn |
| Mechano | Theo van Doesburg, *Mécano*, 1922 | Plain colors, heavy bars and a saw blade in a new layout |
| Eye Balloon | Odilon Redon, *Eye-Balloon*, 1878 | A floating eye as a balloon, newly drawn |
| Chance Meeting | Lautréamont, *Les Chants de Maldoror*, 1869 | A sewing machine and an umbrella on a table |
| Bread and Roses | The workers' slogan, 1911 | The two words, with a newly drawn loaf and rose |
| No Masters | *Ni Dieu ni Maître*, newspaper of Auguste Blanqui, 1880 | The motto in English, with an added line |
| Black Cat | Théophile Steinlen, posters for *Le Chat Noir*, 1896 | A black cat before a round halo, newly drawn in another pose |
| The Moon | Tarot of Marseille, 18th century | The arrangement of the card with towers and falling drops, newly drawn |
| Juggler of Worlds | J. J. Grandville, *Un autre monde*, 1844 | A juggler of planets, newly drawn |
| Rocket in the Eye | Georges Méliès, *A Trip to the Moon*, 1902 | A capsule in the eye of the moon, newly drawn |
| Market Gentleman | Giuseppe Arcimboldo, composite heads, 16th century | A face made of fruit and vegetables, newly drawn |
| Red Wedge | El Lissitzky, *Beat the Whites with the Red Wedge*, 1919 | A red triangle entering a circle, with a clock and new text |
| Skeleton Evening | José Guadalupe Posada, *La Catrina*, about 1910 | A skull in a flowered hat, newly drawn |
| Paper Wave | Katsushika Hokusai, *The Great Wave off Kanagawa*, about 1831 | A curling wave with a mountain and boat, newly drawn in newsprint |
| Late Rabbit | John Tenniel, *Alice's Adventures in Wonderland*, 1865 | A rabbit with a pocket watch, newly drawn |
| Honest Blot | Hermann Rorschach, ink blots, 1921 | A new symmetrical blot with invented answers |
| Pea-Green Boat | Edward Lear, *The Owl and the Pussy-Cat*, 1871 | An owl and a cat in a green boat, newly drawn |
| Medusa Choir | Ernst Haeckel, *Art Forms in Nature*, 1904 | Jellyfish arranged as on a plate, newly drawn |
| Field of Eyes | Hieronymus Bosch, *The Wood Has Ears, the Field Has Eyes*, about 1500 | The proverb in a new landscape |
| I Want It | William Blake, *I want! I want!*, 1793 | A ladder to the moon, newly drawn, with the words of the title |
| Wooden Shoe | Workers' symbol of sabotage | A clog between two gears |
| Barricade | Street barricades of the Paris Commune, 1871 | A pile of furniture under a black flag |
| Herbarium of Things and the Herbarium style | Edward Lear, *Nonsense Botany*, 1871 | The idea of invented plants with mock Latin names, with new plants and names |
| Mutual Aid | Peter Kropotkin, *Mutual Aid*, 1902 | The title, with a loaf and ten hands |
| Black Flag and its icons | Black flag and circled A | Common symbols of the anarchist movement |
| Other wallpapers and icons | Dada collage and typography in general | Cut letters, torn newsprint, gears, clocks, eyes and pointing hands |

Bosch died in 1516, Arcimboldo in 1593, Blake in 1827, Grandville in 1847, Hokusai in 1849, Lautréamont in 1870, Blanqui in 1881, Lear in 1888, Jarry in 1907, Posada in 1913, Tenniel and Morgenstern in 1914, Redon in 1916, Apollinaire and Schamberg in 1918, Haeckel in 1919, Kropotkin in 1921, Rorschach in 1922, Steinlen in 1923, Ball and Freytag-Loringhoven in 1927, van Doesburg in 1931, Méliès in 1938, Lissitzky in 1941, Taeuber-Arp in 1943, Schwitters in 1948 and Picabia in 1953, so protection for life plus 70 years has ended. The only texts reproduced are from *Karawane* and the wordless signs of *Fisches Nachtgesang*. Works by Hannah Höch, Raoul Hausmann, Marcel Duchamp, Man Ray, Max Ernst, René Magritte and Salvador Dalí are still protected in the European Union. No work of theirs is copied, and only general techniques such as photomontage and shared motifs such as clouds, doors and long shadows appear. Terms can differ in other countries.

## App icon

The app icon in `design/AppIcon.svg` was drawn for Foldada on December 24, 2026 with Claude and uses no material from the collection. Its lettering is rendered with fonts installed on macOS.

The [MIT License](../LICENSE) covers the Foldada source, its app icon, the included collection and the screenshots. It does not cover the external collection. See [Naming review](NAMING_REVIEW.md) and [Third-party notices](../THIRD_PARTY_NOTICES.md).
