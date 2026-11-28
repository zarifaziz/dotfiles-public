# dotfiles

My macOS setup: fish, Neovim (LazyVim), Ghostty, Zellij, and a Claude Code config. A small Go CLI fills in a few paths and then runs [Dotbot](https://github.com/anishathalye/dotbot) to symlink everything into place.

This started from the team dotfiles template that [Richard Mathieson](https://github.com/rlch) built. His own version lives at [rlch/dotfiles](https://github.com/rlch/dotfiles).

## Take what you need

You don't have to install the whole thing. Most folders under `config/` work on their own: copy `config/nvim` to `~/.config/nvim`, or copy one fish function, and you're done.

| Folder | What it is |
| --- | --- |
| `config/claude/` | Claude Code: global `CLAUDE.md`, `settings.json`, a guard hook that blocks risky commands (`guard.py`), and `cc-restore` (brings each Zellij pane's Claude conversation back after a reboot) |
| `config/fish/` | Shell config, aliases, `cl`/`cls`/`clf` launchers for Claude Code |
| `config/nvim/` | LazyVim-based Neovim config |
| `config/zellij/` | Zellij config and layouts |
| `config/ghostty/` | Terminal config |

## Full install

Read the warnings first.

> [!WARNING]
> The install does all of the following:
>
> - moves your existing `~/.config/*` folders to `~/.config.bak/`
> - symlinks `~/.claude` to `config/claude` (skipped if `~/.claude` already exists, so move yours first if you want this one)
> - sets fish as your login shell (asks for `sudo`)
> - changes macOS key repeat speed
> - installs everything in `Brewfile`
>
> The Claude Code setup runs with permission prompts off: the `cl` aliases pass `--dangerously-skip-permissions`, and `settings.json` sets `skipDangerousModePermissionPrompt`. Change those if that isn't what you want.

1. Install the basics:

   ```bash
   brew install gh go jq
   ```

2. Clone to `~/dotfiles` (the Claude Code hooks expect that path):

   ```bash
   git clone --recurse-submodules https://github.com/zarifaziz/dotfiles-public ~/dotfiles
   cd ~/dotfiles
   ```

3. Put in your own details:

   - `config.yaml`: set `baseDir` to your home folder, for example `/Users/jane` (no trailing `/`)
   - `config/git/config.ini`: your name, email and GitHub username
   - `config/claude/CLAUDE.md`: these are my coding rules for Claude, edit to taste

4. Run the installer. It is safe to run again.

   ```bash
   go run .
   ```

   If it hangs for more than 30 seconds while installing dependencies, press `Ctrl-C` and run it again.

5. Log out and back in so the key repeat change applies.

## Claude Code extras

`settings.json` refers to a few things that are not in this repo. Install them or delete the setting:

- `statusLine` runs [`ccstatusline`](https://github.com/sirmalloc/ccstatusline)
- `outputStyle` is "Attention-kind" from [attention-span](https://github.com/alexgreensh/attention-span)
- `enabledPlugins` turns on [plannotator](https://github.com/backnotprop/plannotator)

`config/claude/.gitignore` keeps history, sessions, plugins and caches out of git.

## Adding config for a new tool

1. Copy its config from `~/.config/<name>` to `config/<name>`.
2. Add `$BASE_DIR/.config/<name>: config/<name>` under `link:` in `install.dotfiles.yaml`.
3. Run `go run .`.

Secrets go in `~/.config/fish/secrets.fish`. The fish config loads that file if it exists, and `.gitignore` keeps it out of git.
