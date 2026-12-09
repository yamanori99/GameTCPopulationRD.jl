# GameTCPopulationRD.jl

[English](README.md) | [日本語](README.ja.md)

[![Test](https://img.shields.io/github/actions/workflow/status/yamanori99/GameTCPopulationRD.jl/CI.yml?branch=main&style=flat-square&logo=githubactions&logoColor=white&label=Test)](https://github.com/yamanori99/GameTCPopulationRD.jl/actions/workflows/CI.yml)
[![Julia 1.13+](https://img.shields.io/badge/Julia-1.13+-9558B2?style=flat-square&logo=julia&logoColor=white)](https://julialang.org/)
[![code style: runic](https://img.shields.io/badge/code_style-%E1%9A%B1%E1%9A%A2%E1%9A%BE%E1%9B%81%E1%9A%B2-black?style=flat-square)](https://github.com/fredrikekre/Runic.jl)
[![License](https://img.shields.io/badge/License-MIT-yellow?style=flat-square)](LICENSE)

GameTCPopulationRD.jl は、2つのタイプ (集団) からなる集団で行われるゲームの、離散時間のレプリケーター・ダイナミクスをシミュレートする。タイプごとに戦略と、同じ集団の相手・他集団の相手との利得を定められる。多数の無作為な初期状態から割合を更新し、各タイプに生き残った戦略を数える。各結果に至った初期状態の割合が、その結果の吸引域の推定となる。

> [!NOTE]
> 設定は Bruner (2019) と O'Connor (2019) の2集団の交渉モデルに従う。パッケージは任意の `TwoPopulationGame` を扱える。デモでは、タイプ不変戦略とタイプ別戦略をもつナッシュ要求ゲームを用いる。

## 動き方

```txt
TwoPopulationGame  →  SimulationConfig(initial_state)  →  run_simulation
                                                              │
                         各初期化: 開始時の割合
                         → T 回のレプリケーター更新 → 生き残った戦略 → Dict{Outcome,Int}
```

## セットアップ

Julia 1.13 以上が必要 ([インストール手順](docs/install_julia.ja.md))。

ターミナルで `julia` を実行して Julia の REPL を起動し、`julia>` プロンプトで次を入力する。

```julia-repl
julia> using Pkg

julia> Pkg.add(url = "https://github.com/yamanori99/GameTCPopulationRD.jl", rev = "v1.0.0")
```

または、`julia>` プロンプトで `]` を押して Pkg モードに入り (プロンプトが `pkg>` に変わる)、次を入力する。Backspace で `julia>` に戻る。

```julia-repl
pkg> add https://github.com/yamanori99/GameTCPopulationRD.jl#v1.0.0
```

どちらの方法でも、パッケージは有効な環境 (既定ではグローバル環境 `@v1.13`) に入る。読み込めることを確かめる。

```julia-repl
julia> using GameTCPopulationRD
```

ひとつの作業で版を固定したい場合 (結果を再現する場合など) は、プロジェクト環境に入れる。作業フォルダで `julia` を起動して Pkg モードに入り、そのフォルダを有効にしてから追加する。

```julia-repl
pkg> activate .

pkg> add https://github.com/yamanori99/GameTCPopulationRD.jl#v1.0.0
```

フォルダに `Project.toml` と `Manifest.toml` ができる。次からは、そのフォルダで `julia --project=.` と起動すれば、同じ版を使える。

## 基本的な使い方

```julia
using GameTCPopulationRD

payoff = [4.0 4.0 4.0; 5.0 5.0 0.0; 6.0 0.0 0.0]  # ナッシュ要求ゲームの L, M, H
game = TwoPopulationGame(["L", "M", "H"], ["L", "M", "H"], payoff, payoff, payoff, payoff)

config = SimulationConfig(
    num_time_steps = 5_000,
    populationA_ratio = 0.3,
    polymorphism_threshold = 0.05,
    game = game,
    initial_state = DirichletSource(game; num_initializations = 10_000, random_seed = 42),
)

result = run_simulation(config)
result.outcomes  # Dict: (A に残った戦略, B に残った戦略) => 初期状態の数
```

4つの利得行列は、行プレイヤーの利得で、順に A 対 A、A 対 B、B 対 B、B 対 A である。初期状態の選び方には、ほかに `SimplexLatticeSweep`、`SimplexLatticeSample`、`ExponentialSource`、`with_constraint` がある。詳しくは各 docstring を参照。

## デモ

デモを動かすには、リポジトリを clone する。

```bash
git clone https://github.com/yamanori99/GameTCPopulationRD.jl.git
cd GameTCPopulationRD.jl
julia --project=. -e 'using Pkg; Pkg.instantiate()'
```

```bash
julia --project=. demo.jl                                # 同じ集団と他集団、Dirichlet の初期状態
julia --project=. demo.jl single_population dirichlet
julia --project=. demo.jl outgroup_only lattice_sample
```

すべての設定は [demo.jl](demo.jl) にある。

## テスト

```bash
julia --project=. -e 'using Pkg; Pkg.test()'
```

## 参考文献

1. Bruner, J. P. (2019). Minority (dis)advantage in population games. *Synthese*, 196(1), 413–427. <https://doi.org/10.1007/s11229-017-1487-8>
2. Cochran, C., & O'Connor, C. (2019). Inequality and inequity in the emergence of conventions. *Politics, Philosophy & Economics*, 18(3), 264–281. <https://doi.org/10.1177/1470594X19828371>
3. O'Connor, C. (2019). *The Origins of Unfairness: Social Categories and Cultural Evolution*. Oxford University Press. <https://doi.org/10.1093/oso/9780190876043.001.0001>

## ライセンス

[MIT License](LICENSE)。作者: YAMAMOTO, Takanori。

テスト、CI、書式の整備に AI コーディングエージェントを用いた。
