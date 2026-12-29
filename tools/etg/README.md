# ETG asset tools

`slice_sprites.py` cuts the 1,028 Enter the Gungeon sprites out of an AssetRipper
"Export Primary Content" folder (`Sprite/*.json`, `SpriteAtlas/*.json`, `Texture2D/*.png`).
Sprites packed in a SpriteAtlas are cut from the matching `sactx-*-<AtlasName>-*.png` page;
the rest are cut from `Texture2D/<sprite name>.png`.

```sh
python -I -X utf8 tools/etg/slice_sprites.py \
  --extract "<AssetRipper export>/Assets" \
  --out "assets/Gen assets/ETG slices"
```

Output: one PNG per sprite plus `manifest.json` (name, source texture, pixel rect,
pivot, atlas offset, pixels per unit). `assets/Gen assets/` is git-ignored, so only
sprites that are selected for the game are copied into `assets/Chosen assets from raw
assets and gen assets/`.
