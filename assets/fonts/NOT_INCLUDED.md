# このリポジトリに含めていない書体

次の3書体は、配布元の[利用条件](https://moji-waku.com/mj_work_license/)が無断の二次配布を認めていないため、2026-12-09からこのリポジトリに含めていない。配布する版を作る時に、非公開の素材置き場から加える。

- `Makinas4Flat-Regular.otf`
- `Pigmo01-Regular.otf`
- `PopRumCute-Regular.otf`

## ビルドする前に

次を1回実行する。無い書体の代わりに、Noto Sans JPを同じ名前で置く。

```bash
tool/fill_private_assets.sh
```

## Fonts not included

The three fonts above are not in this repository because their licence does not allow redistribution. Run `tool/fill_private_assets.sh` once before building; it puts Noto Sans JP in their place.
