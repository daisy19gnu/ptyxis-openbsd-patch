# Ptyxis for OpenBSD

OpenBSD 向けの [Ptyxis](https://gitlab.gnome.org/chergert/ptyxis) port です。
Ptyxis は GTK4/libadwaita ベースの GNOME ターミナルエミュレータです。

姉妹 port: [ptyxis-miudarwin-patch](https://github.com/daisy19gnu/ptyxis-miudarwin-patch)

## 現在のバージョン

| 項目 | バージョン |
|------|-----------|
| Ptyxis | **50.1** |
| OpenBSD | 8.0 amd64 (2026-12-16 実測、`uname -r`) |
| パッチリビジョン | r3 |
| ビルド確認日 | 2026-12-19 |

## 動作確認済み依存ライブラリ

| パッケージ | バージョン | 状態 |
|-----------|-----------|------|
| GTK4 | 4.20.2 | OK |
| libadwaita | 1.8.0 | OK |
| VTE (GTK4) | 0.80.4 | OK |
| JSON-GLib | 1.10.8 | OK |
| GLib | 2.84.4 | OK |

## リポジトリ構成

```
OpenBSD-Ptyxis/
├── openbsd-port/              # OpenBSD port ファイル群
│   ├── Makefile              # ビルド定義 (V=50.1)
│   ├── distinfo              # チェックサム (SHA256)
│   ├── README.OpenBSD        # OpenBSD 固有のビルド手順
│   ├── patches/              # OpenBSD 用パッチ (24種)
│   │   ├── patch-agent_meson_build                          # Linux専用ビルド制限
│   │   ├── patch-agent_ptyxis-agent_c                       # pledge(2) セキュリティ強化
│   │   ├── patch-agent_ptyxis-process-impl_c                # sysctl(3) プロセス情報取得
│   │   ├── patch-agent_ptyxis-process-impl_c-pid            # 前面のプロセスが無いときは調べない
│   │   ├── patch-meson_build-fix-linker-flags               # リンカフラグ修正
│   │   ├── patch-src_main_c                                 # XDG_RUNTIME_DIR 自動設定
│   │   ├── patch-src_main_c-openbsd-pledge-unveil           # pledge(2)/unveil(2) サンドボックス
│   │   ├── patch-src_main_c-security-toctou                 # ファイル書き込みを CONSISTENT モードに
│   │   ├── patch-src_meson_build-pty-size                   # ptyxis-pty-size.c を OpenBSD でビルド
│   │   ├── patch-src_ptyxis-client_c-security-dbus-auth     # D-Bus 認証チェック
│   │   ├── patch-src_ptyxis-custom-link_c-security-null     # NULL参照防止
│   │   ├── patch-src_ptyxis-palette_c-perf-hashtable        # O(1) パレット検索
│   │   ├── patch-src_ptyxis-pty-size_c                      # 端末の大きさを設定し直すファイルを追加
│   │   ├── patch-src_ptyxis-tab_c                           # sys/wait.h インクルード追加
│   │   ├── patch-src_ptyxis-tab_c-perf-freeze-notify        # freeze-notify 最適化
│   │   ├── patch-src_ptyxis-tab_c-perf-notify-batch        # 複数notify一括化（zoom/title等）
│   │   ├── patch-src_ptyxis-tab_c-pty-size                  # シェル起動後に端末の大きさを設定し直す
│   │   ├── patch-src_ptyxis-terminal_c-perf-list-append     # リストアペンド最適化
│   │   ├── patch-src_ptyxis-terminal_c-pty-size             # 0 列になったら大きさを設定し直す
│   │   ├── patch-src_ptyxis-terminal_c-security-regex-assert # 正規表現コンパイルエラー処理
│   │   ├── patch-src_ptyxis-util_c                          # wordexp(3)無効化 + NULL修正
│   │   ├── patch-z-openbsd-8-runtime                        # OpenBSD 8.0 で起動できるように (TIOCPKT、prot_exec)
│   │   ├── patch-zz-agent-pledge-ps                         # agent の pledge に ps を追加
│   │   ├── patch-zz-agent-util-winsize                      # agent が pty を開いても大きさを保つ
│   │   ├── ptyxis-49.3-r1/                                  # 旧バージョン保存
│   │   ├── ptyxis-49.3-r2/                                  # 旧バージョン保存
│   │   ├── ptyxis-49.3-r3/                                  # 旧バージョン保存
│   │   ├── ptyxis-50.1-r1/                                  # 旧リビジョン保存
│   │   ├── ptyxis-50.1-r2/                                  # 旧リビジョン保存
│   │   └── ptyxis-50.1-r3/                                  # 現行リビジョン保存
│   └── pkg/                  # パッケージメタデータ
│       ├── DESCR             # パッケージ説明文
│       └── PLIST             # インストールファイルリスト
├── upstream-patches/          # 上流へのバグ報告用パッチ
│   ├── 0001-fix-zoom_font_scales-array-typo.patch
│   ├── 0002-fix-null-deref-in-ptyxis_path_expand.patch
│   ├── HOWTO_SUBMIT.md       # 上流へのパッチ提出手順
│   ├── create-issues.sh      # GitLab issue 作成スクリプト
│   ├── create-mr.sh          # GitLab MR 作成スクリプト
│   └── fork-and-prepare.sh   # フォーク準備スクリプト
├── tests/
│   ├── check-session.sh       # インストールした Ptyxis でシェルが動き続け、端末の大きさが見えること
│   ├── check-pty-size.sh      # 端末が 0 列のままにならないことの確認
│   ├── pty-size-harness.c     # check-pty-size.sh の確認用プログラム
│   ├── check-path-expand.sh   # patch-src_ptyxis-util_c と upstream-patches/0002 の確認 (Linux などで実行)
│   └── path-expand-harness.c  # check-path-expand.sh の確認用プログラム
├── build-ptyxis.sh            # SSH経由 自動ビルドスクリプト
├── check-version.sh           # バージョン確認スクリプト
├── BUILD_INSTRUCTIONS.md      # 詳細なビルド手順
└── SUMMARY.md                 # 作業サマリー
```

## ビルド方法

### 自動ビルド（推奨）

Fedora ホストから SSH 経由で OpenBSD にビルド・インストールします。

```sh
./build-ptyxis.sh
```

ソース取得、パッチ適用、meson 設定、コンパイル、インストールを一括実行します。
詳細は `BUILD_INSTRUCTIONS.md` を参照してください。

### 手動 meson ビルド

```sh
# OpenBSD マシンにて
git clone https://gitlab.gnome.org/chergert/ptyxis.git
cd ptyxis
git checkout 50.1

# パッチ適用（24種全て、アルファベット順）
for p in /path/to/openbsd-port/patches/patch-*; do
  patch -p0 < "$p"
done

# ビルド
meson setup build --prefix=/usr/local --buildtype=debugoptimized -Ddevelopment=false
ninja -C build
sudo ninja -C build install
```

### 実行

```sh
ptyxis
```

`XDG_RUNTIME_DIR` は `patch-src_main_c` により自動的に `/tmp/runtime-UID` に設定されます。

## OpenBSD 向けパッチの概要 (24種)

### patch-agent_meson_build

GLIBC 互換レイヤーを Linux 専用に制限します。

```diff
-if target_machine.cpu_family() == 'x86_64'
+if target_machine.cpu_family() == 'x86_64' and target_machine.system() == 'linux'
```

OpenBSD は独自の libc を持つため、Linux 向けの GLIBC 互換シンボルは不要です。

### patch-agent_ptyxis-agent_c

`pledge(2)` を使用して ptyxis-agent の権限を最小化します。

| pledge 権限 | 用途 |
|------------|------|
| `stdio` | 基本 I/O、wait4、kqueue、pipe |
| `rpath` | シェルバイナリ、/etc/passwd の読み取り |
| `wpath` | PTY 設定のための書き込み |
| `cpath` | コンテナストレージディレクトリの作成 (mkdir) |
| `tty` | posix_openpt、grantpt、unlockpt |
| `proc` | fork、setpgid、kill |
| `exec` | ユーザーシェルの起動 |
| `unix` | D-Bus socketpair 通信 |
| `sendfd`/`recvfd` | D-Bus 経由の fd 受け渡し |
| `getpw` | ログインシェル解決 |
| `prot_exec` | pledge の後で GIO モジュールを読み込む (`patch-z-openbsd-8-runtime`) |
| `ps` | 前面のプロセス、そのコマンドと作業ディレクトリを `sysctl(3)` で調べる (`patch-zz-agent-pledge-ps`) |

`cpath` は podman provider が `~/.local/share/containers/storage/overlay-containers/` を
`g_mkdir_with_parents()` で作成する際に必要です。欠如すると pledge 違反で SIGABRT が発生します。

### patch-agent_ptyxis-process-impl_c

OpenBSD では `/proc` が通常マウントされておらず、Linux とはレイアウトも異なります。
`sysctl(3)` を使用してプロセス情報を取得するように置き換えます。

| 機能 | Linux (/proc) | OpenBSD (sysctl) |
|------|---------------|------------------|
| コマンドライン取得 | `/proc/PID/cmdline` | `KERN_PROC_ARGS` + `KERN_PROC_ARGV` |
| プロセス種別判定 | `/proc/PID/exe` readlink | `KERN_PROC` + `kinfo_proc.p_comm` |
| UID 確認 (sudo検出) | `/proc/PID/` GFileInfo | `kinfo_proc.p_uid` |
| 作業ディレクトリ取得 | `/proc/PID/cwd` readlink | `KERN_PROC_CWD` |

これによりタブタイトルの追跡、sudo 検出、ディレクトリ追跡が OpenBSD で正しく動作します。

### patch-agent_ptyxis-process-impl_c-pid、patch-zz-agent-pledge-ps

`pledge(2)` は、`ps` が無いプロセスに `KERN_PROC` などの `sysctl` を許しません。r1 の agent は
`ps` を持たずに上の `sysctl` を呼んでいたため、起動から約 1 秒で SIGABRT で強制終了し、
シェルも一緒に終わっていました (2026-12-16 確認、OpenBSD 8.0)。agent の pledge に `ps` を加えます。
あわせて、端末に前面のプロセスが無い (`tcgetpgrp()` が -1 を返す) ときは、プロセスを調べません。

### patch-src_ptyxis-pty-size_c、patch-src_ptyxis-tab_c-pty-size、patch-src_ptyxis-terminal_c-pty-size、patch-src_meson_build-pty-size、patch-zz-agent-util-winsize

OpenBSD は、擬似端末の端末側 (slave) が初めて開かれたときに、端末の大きさを 0 列 0 行に戻します
(`sys/kern/tty.c` の `ttyopen()`)。VTE が大きさを設定した後で端末側が開かれるため、シェルからは
大きさが 0 に見え、端末も 0 列のままになることがありました。

- agent が端末側を開く前に大きさを読み、開いた後で設定し直します (`patch-zz-agent-util-winsize`)。
  シェルは最初のコマンドから正しい大きさを受け取ります。
- シェルの起動が終わったときに、端末の大きさをもう一度設定します (`patch-src_ptyxis-tab_c-pty-size`)。
- 大きさの計算 (measure と size_allocate) の後に列数か行数が 0 なら、大きさを設定し直します
  (`patch-src_ptyxis-terminal_c-pty-size`)。

確認は `tests/check-pty-size.sh` (修正なしで 0 列になること、修正ありで大きさが保たれること) と
`tests/check-session.sh` で行います。どちらも Xvfb で動くので、画面は要りません。

### patch-z-openbsd-8-runtime

OpenBSD 8.0 で起動できるようにします。VTE は `TIOCPKT` を使いますが、`pledge(2)` はこれを許さないので、
Ptyxis 本体は `pledge` をやめて `unveil(2)` だけで制限します。agent は packet mode を設定せず、
GIO モジュールを読むために `prot_exec` を加えます。

### patch-src_main_c

OpenBSD では systemd が存在しないため `XDG_RUNTIME_DIR` が設定されません。
GTK4 と D-Bus はソケットファイルやキャッシュのためにこのディレクトリを必要とします。

未設定の場合、`/tmp/runtime-UID`（mode 0700）を自動作成して環境変数に設定します。

### patch-src_ptyxis-tab_c

**sys/wait.h インクルード追加**

`WIFEXITED`、`WIFSIGNALED` 等のマクロが OpenBSD では `sys/wait.h` からのみ提供されます。

> 旧リビジョン（49.3 系）では `zoom_font_scales` 配列のカンマ/ピリオドのタイポ修正
> （`1,2` → `1.2`）も含んでいましたが、上流 50.1 で配列が半ステップ実装に
> 書き換えられ、タイポ自体が解消されたため本パッチから削除しました。

### patch-src_ptyxis-util_c

2つの修正を含みます。

**wordexp(3) の無効化**

OpenBSD は `wordexp(3)` を提供しません。`~` と `$HOME` は別途処理済みのため、
OpenBSD では `g_strdup(path)` によるシンプルなフォールバックを使用します。

**NULL ポインタ参照の修正（上流バグ）**

上流では、`wordexp()` が失敗すると `ret` が NULL のまま `g_path_is_absolute()` に渡ります。
展開できなかったときは、`~` と `$HOME` を置き換えた後のパスのコピーを返します。

```c
if (ret == NULL)
  ret = g_strdup (path);

if (!g_path_is_absolute (ret))
```

確認は `tests/check-path-expand.sh <上流の src/ptyxis-util.c>` で行います。パッチを当てた関数を
取り出してビルドし、`wordexp()` が失敗する場合も含めて、展開の結果を確かめます。
`upstream-patches/0002-fix-null-deref-in-ptyxis_path_expand.patch` も同じ検査で確かめます。

### patch-meson_build-fix-linker-flags

リンカフラグ（`-Wl,-z,defs` 等）が `c_args` に誤って渡されていたのを `link_args` に移動します。
`src/meson.build` と `agent/meson.build` の両方を修正します。

### patch-src_main_c-openbsd-pledge-unveil

`pledge(2)` と `unveil(2)` によるサンドボックス化を追加します。

- `--import-palette` パス: `unveil` をパレットファイルと宛先ディレクトリに限定し、
  `pledge("stdio rpath wpath cpath")` で制限
- メインアプリパス: GTK4・フォント・テーマ・シェル等の必要パスを `unveil` し、
  `pledge("stdio rpath wpath cpath fattr inet dns unix proc exec prot_exec tty tmppath")` で制限

### patch-src_main_c-security-toctou

パレットインポート時のファイル書き込みを改善します。

`g_file_set_contents()` を `g_file_set_contents_full(..., G_FILE_SET_CONTENTS_CONSISTENT, 0640, ...)` に
置き換え、一時ファイル経由のアトミック書き込みと明示的なパーミッション (0640) を保証します。

### patch-src_ptyxis-client_c-security-dbus-auth

D-Bus 接続確立前に認証チェックを追加します（OpenBSD 上で検証済み）。

### patch-src_ptyxis-custom-link_c-security-null

カスタムリンク処理での NULL ポインタ参照を防止します。

### patch-src_ptyxis-palette_c-perf-hashtable

`ptyxis_palette_lookup()` の O(n) 線形探索を O(1) ハッシュテーブル検索に置き換えます。

`GHashTable` を `ptyxis_palette_get_all()` 初期化時に構築し、`items-changed` シグナルで更新します。

### patch-src_ptyxis-tab_c-perf-freeze-notify

`freeze-notify` / `thaw-notify` を使用して、`ptyxis_tab_invalidate_progress()` の
3つの `g_object_notify_by_pspec()` 呼び出しを1回の通知サイクルにまとめます。

### patch-src_ptyxis-tab_c-perf-notify-batch

`ptyxis-tab.c` 内の複数プロパティ通知箇所（4箇所）を `freeze-notify` / `thaw-notify` で
バッチ化します。対象は `ptyxis_tab_set_title_prefix()`、`ptyxis_tab_set_zoom()`
（Ctrl+=/- 毎に発火）、`ptyxis_tab_poll_agent_finish()`（コマンド実行毎、最も高頻度）、
`ptyxis_tab_set_ignore_osc_title()` です。

### patch-src_ptyxis-terminal_c-perf-list-append

ターミナルウィジェット初期化時のリストアペンド処理を最適化します。

### patch-src_ptyxis-terminal_c-security-regex-assert

URL 正規表現のコンパイル失敗時に `g_assert` (abort) の代わりに `g_critical + continue` を使用します。
PCRE2 バージョン差異等でコンパイルが失敗してもアプリが起動不能にならないようにします。

## パッチバージョニング

パッチは Ptyxis バージョンに連動したリビジョン番号で管理します。

- 命名規則: `ptyxis-{VERSION}-r{N}`（例: `ptyxis-50.1-r1`）
- 50.1 r1: 最初の版 (16 種、2026-07-16)。r2: OpenBSD 8.0 で起動できるようにし、agent の強制終了と
  端末の大きさが 0 になる問題を直した (2026-12-16)。r3: patch-src_ptyxis-util_c で、
  展開できなかったときに元のパスを返す処理を作り直した (24 種、2026-12-19)。r2 の記載「23 種」は数え誤りで、r2 も 24 種
- 各リビジョンはディレクトリ保存（tar.gz は .gitignore で除外）
- パッチは `diff -u` で生成（OpenBSD の patch は hunk ヘッダーに厳密）
- `patches/patch-*` は常に最新リビジョンのコピーを配置

## 動作確認状況

- [x] ビルド成功（OpenBSD 8.0 amd64、2026-12-19）
- [x] 全24パッチ適用成功
- [x] インストール後のバイナリ起動・バージョン表示確認（`ptyxis --version`）
- [x] シェルが動き続け、agent が強制終了しない。シェルが最初のコマンドから端末の大きさを受け取る
      (`tests/check-session.sh`、r2 で 5 回連続、r3 で 3 回連続 PASS)
- [x] 端末が 0 列のままにならない (`tests/check-pty-size.sh`)
- [x] パスの展開 (`tests/check-path-expand.sh`、Fedora の gcc と ASan で実行)
- [ ] 実機での複数タブ・端末操作の目視確認（未実施、次回引き継ぎ）

## 利用できない機能（Linux 専用）

| 機能 | 理由 |
|------|------|
| Podman/Toolbox/Distrobox 統合 | Linux コンテナランタイム依存 |
| libportal 機能 | Flatpak ポータル依存 |
| systemd スコープ | systemd 依存 |

## Window Maker で F11 が反応しない

Window Maker は、既定で F11 をウィンドウ一覧 (`WindowListKey`) に割り当てています。
F11 は Ptyxis に届かないため、フルスクリーンの切り替えが反応しません。
次のどちらかで、キーが重ならないようにしてください。

- Ptyxis の設定の「ショートカット」で、「全画面表示の切り替え」を別のキーにする
- WPrefs で、Window Maker のウィンドウ一覧のキーを別のキーにする
  (`~/GNUstep/Defaults/WindowMaker` の `WindowListKey`)

2026-12-19 に、Window Maker 0.96.0 と Xvfb で確かめました。F11 では何も起きませんでした。
Ptyxis のキーを Shift+F11 にすると、フルスクリーンになりました。xfwm4 では、どちらのキーでも
フルスクリーンになります。

## 参考リンク

- [Ptyxis 上流リポジトリ](https://gitlab.gnome.org/chergert/ptyxis)
- [Ptyxis リリースタグ](https://gitlab.gnome.org/chergert/ptyxis/-/tags)
- [OpenBSD Ports ガイド](https://www.openbsd.org/faq/ports/)
- [ptyxis-miudarwin-patch](https://github.com/daisy19gnu/ptyxis-miudarwin-patch) — 姉妹 port (Darwin/XNU)
