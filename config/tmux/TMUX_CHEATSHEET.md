# tmux Cheatsheet

Prefix key: **Ctrl+s** (press first, then the command key)

## The 5 Commands You Actually Need

| Action                  | Keys                  | Notes                      |
| ----------------------- | --------------------- | -------------------------- |
| New pane (side-by-side) | `prefix + v`          | Split vertically           |
| New pane (top/bottom)   | `prefix + s`          | Split horizontally         |
| Switch pane             | `prefix + h/j/k/l`    | Vim-style navigation       |
| New tab                 | `prefix + c`          | Opens in current directory |
| Switch tab left/right   | `prefix + p` / `prefix + n` | Repeatable           |
| Switch tab by number    | `prefix + 1-9`        | Jump directly              |

## Pane Management

| Action                | Keys                      |
| --------------------- | ------------------------- |
| **Fullscreen toggle** | `prefix + z`              |
| Close pane            | `prefix + x`              |
| Resize pane           | `prefix + Arrows` or drag border with mouse |

## Tab (Window) Management

| Action        | Keys                        |
| ------------- | --------------------------- |
| Rename tab    | `prefix + ,`                |
| Next/prev tab | `prefix + n` / `prefix + p` |

## Copy Mode (scrollback)

| Action          | Keys                             |
| --------------- | -------------------------------- |
| Enter copy mode | `prefix + [`                     |
| Navigate        | vim keys (h/j/k/l, Ctrl+u/d)     |
| Start selection | `v`                              |
| Copy & exit     | `y` (copies to system clipboard) |
| Exit copy mode  | `Escape`                         |

## Session Management (from terminal)

```bash
tmux                        # new session
tmux new -s myproject       # new named session
tmux ls                     # list sessions
tmux attach -t myproject    # attach to session
tmux kill-session -t name   # kill session
```

## AI Agent Commands (the reason you switched)

```bash
# Send a command to another pane
tmux send-keys -t 2 "go test ./..." Enter

# Read what's on screen in another pane
tmux capture-pane -t 2 -p

# Read last 100 lines (includes scrollback)
tmux capture-pane -t 2 -p -S -100

# Stream pane output to a file
tmux pipe-pane -t 2 "cat >> /tmp/output.log"

# Stop streaming
tmux pipe-pane -t 2

# List all panes (useful for targeting)
tmux list-panes -a -F "#{session_name}:#{window_name}.#{pane_index}"
```

### Pane targeting syntax

- `1` — pane 1 in current window
- `mywindow.1` — pane 1 in window named "mywindow"
- `mysession:mywindow.1` — fully qualified

## Quick Reference

```
t          → tmux (fish abbreviation)
etmux      → edit tmux config in nvim
prefix + I → install TPM plugins (after adding to config)
prefix + r → reload config (tmux-sensible)
```

## Setup (one-time)

```bash
# Install TPM (plugin manager)
git clone https://github.com/tmux-plugins/tpm ~/.tmux/plugins/tpm

# Then open tmux and press prefix + I to install plugins
```
