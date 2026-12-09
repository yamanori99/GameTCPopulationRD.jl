# Julia のインストール

**Julia 1.13 以上**が必要である（[Project.toml](../Project.toml)）。**[JuliaUP](https://github.com/JuliaLang/juliaup)** から入れるのが簡単である。

English: [install_julia.md](install_julia.md)

## Julia を使う理由

[公式サイト (julialang.org)](https://julialang.org/) によれば、Julia は **高速**（LLVM によるネイティブコード生成）、**動的**（対話的・スクリプト的な使い心地）、**科学計算**向けに設計されている。大規模シミュレーションと `Project.toml` による再現性の両方に向く。

### macOS

**ダウンロード** — [julialang.org/downloads](https://julialang.org/downloads/) で Julia **1.13 以上** を選び、インストーラを実行する。

**コマンド** — 次の1行を実行:

```bash
curl -fsSL https://install.julialang.org | sh
```

（`brew install juliaup` でも可。）

### Windows

**ダウンロード** — [julialang.org/downloads](https://julialang.org/downloads/) で Julia **1.13 以上** を選び、インストーラを実行する。

**コマンド** — コマンドプロンプトで、次の1行を実行:

```bat
winget install --name Julia --id 9NJNWW8PVKMN -e -s msstore
```

（[Microsoft Store](https://www.microsoft.com/store/apps/9NJNWW8PVKMN) から入れても同じである。）

### JuliaUP を使った場合（macOS / Windows）

上の **コマンド** で入れた場合は、**次の3行を順に** 実行:

```bash
juliaup add 1.13
```

```bash
juliaup default 1.13
```

```bash
julia --version
```

### バージョン確認

```bash
julia --version
```

`julia --version` で `1.13` 系と出れば OK である。

### スレッド (Julia 1.13 以降)

Julia 1.13 は **default** (`@threads` などの計算用) と **interactive** (REPL / I/O 用) の 2 つのスレッドプールを持つ。素の `julia` は各プール 1 スレッドなので、計算は単一スレッドのままである。

```bash
julia -tauto -e '@show Threads.nthreads(:default) Threads.nthreads(:interactive)'
```

- `-tauto` — default を自動設定 + interactive 1 (対話作業向け)
- `-t4,0` — default 4 スレッド、interactive なし (バッチ・CI 向け)

`--threads=auto` も使えるが、1.13 のドキュメントでは `-t` が推奨される。

---

Julia の詳細は [julialang.org](https://julialang.org/) を参照。
