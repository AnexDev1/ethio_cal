# Zare brand kit

**ዛሬ** means today. The Ethiopian day begins at sunrise, so the logo is an adey flower coming up over the highlands like the sun. It has thirteen petals, one for each month.

![Brand sheet](brand_sheet.png)

## What is here

| Folder | Use it for |
| --- | --- |
| `play_store/` | Everything to upload to Google Play, in `english/` and `amharic/`: icon, feature graphic, screenshots and texts |
| `logo/` | The app icon in its three versions, the flower on its own, a one-colour version, and the name in Amharic and Latin letters. Files ending in `on_dark` go on dark backgrounds |
| `social/` | Profile picture, covers for X, Facebook and LinkedIn, seven posts, three stories and five holiday greetings |
| `promo/` | A 1920×1080 image for articles, videos and presentations, and all eight store screenshots joined into one wide picture |
| `source/` | The real screenshots, widget images and landscapes that everything is made from |

## The icon

Sunrise is the main icon. Use it wherever there is only one, including Google Play. On the phone, the icon changes to midday at 10:00 and to evening at 17:00.

## Colours

| Name | Colour | Use it for |
| --- | --- | --- |
| Berry | `#5B1238` | Top of the sky, dark backgrounds |
| Dusk | `#2A0A1C` | The darkest hills |
| Ember | `#F26A2E` | The horizon |
| Sun | `#FFC61A` | The petals, highlights |
| Glow | `#FFE36B` | Light on the petals |
| Cream | `#F8EDE2` | Light backgrounds, text on dark |
| Coffee | `#1D1512` | Text on light |

The sunrise background runs from Berry through `#B3233A` to Ember. Inside the app, each month also has a colour of its own.

## Type

Roboto Flex, wide and heavy, for Latin headings. Noto Serif Ethiopic for Amharic headings and Noto Sans Ethiopic for Amharic text. All three are free to use and are in `assets/fonts`.

## Using the logo

- Leave space around it at least as wide as the flower's centre.
- Do not turn, recolour or stretch the flower.
- For one-colour printing, use `mark_black.svg` or `mark_white.svg`.

## Making the images again

After changing the app, replace the screenshots in `source/` and run:

```
flutter test tool/render_scenes_test.dart
node tool/build_brand.mjs
```

The first command paints the landscapes and is only needed if they changed. The second needs Node and Google Chrome. Add part of a file name to make only some of the images, for example `node tool/build_brand.mjs social/post`.
