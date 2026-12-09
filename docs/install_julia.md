# Install Julia

This project needs **Julia 1.13 or later** ([Project.toml](../Project.toml)). **[JuliaUP](https://github.com/JuliaLang/juliaup)** is the easiest way to install.

日本語: [install_julia.ja.md](install_julia.ja.md)

## Why Julia?

According to [julialang.org](https://julialang.org/), Julia is **fast** (LLVM-native compilation), **dynamic** (interactive, scripting-like), and built for **scientific computing** — a good fit for large simulations and reproducible projects (`Project.toml`).

### macOS

**Download** — pick Julia **1.13 or later** at [julialang.org/downloads](https://julialang.org/downloads/) and run the installer.

**Command** — run this single line:

```bash
curl -fsSL https://install.julialang.org | sh
```

(Or `brew install juliaup`.)

### Windows

**Download** — pick Julia **1.13 or later** at [julialang.org/downloads](https://julialang.org/downloads/) and run the installer.

**Command** — in Command Prompt, run this single line:

```bat
winget install --name Julia --id 9NJNWW8PVKMN -e -s msstore
```

([Microsoft Store](https://www.microsoft.com/store/apps/9NJNWW8PVKMN) installs the same bundle.)

### After JuliaUP (macOS / Windows)

If you used the **command** steps above, run these **three lines one by one**:

```bash
juliaup add 1.13
```

```bash
juliaup default 1.13
```

```bash
julia --version
```

### Check the version

```bash
julia --version
```

You should see a `1.13.x` version string.

### Threading (Julia 1.13+)

Julia 1.13 uses two thread pools: **default** (for `@threads` in scripts) and **interactive** (REPL and I/O). A plain `julia` starts with one thread in each pool, so compute stays single-threaded until you raise the default pool size.

```bash
julia -tauto -e '@show Threads.nthreads(:default) Threads.nthreads(:interactive)'
```

- `-tauto` — auto-sized default pool plus one interactive thread (good for interactive work).
- `-t4,0` — four default threads, no interactive pool (good for batch scripts and CI).

Longer form `--threads=auto` still works; `-t` is preferred in Julia 1.13 docs.

---

More about Julia: [julialang.org](https://julialang.org/)
