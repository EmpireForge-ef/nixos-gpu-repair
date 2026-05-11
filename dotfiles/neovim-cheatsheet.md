# Neovim cheatsheet — gpu-repair bench

Leader = `<Space>`. Press `<Space>` and wait for which-key to pop up.

## Files & search (Telescope)
| Keys           | Action                       |
|----------------|------------------------------|
| `<leader>ff`   | Find files                   |
| `<leader>fg`   | Live grep (text in files)    |
| `<leader>fb`   | Open buffers                 |
| `<leader>fh`   | Help tags                    |
| `<leader>fr`   | Recent files                 |
| `<leader>fc`   | Commands                     |
| `<leader>e`    | Toggle file tree             |

## Buffers
| Keys           | Action                       |
|----------------|------------------------------|
| `<Tab>`        | Next buffer                  |
| `<S-Tab>`      | Previous buffer              |
| `<leader>x`    | Close buffer                 |

## Windows
| Keys           | Action                       |
|----------------|------------------------------|
| `<C-h/j/k/l>`  | Move between splits          |
| `<C-arrows>`   | Resize split                 |

## Git (fugitive + gitsigns)
| Keys           | Action                       |
|----------------|------------------------------|
| `<leader>gg`   | `:Git` status                |
| `<leader>gb`   | Git blame                    |
| `<leader>gd`   | Git diff                     |
| `<leader>gl`   | Git log                      |
| `<leader>gp`   | Git push                     |
| `]h` / `[h`    | Next / prev hunk             |
| `<leader>hs`   | Stage hunk                   |
| `<leader>hr`   | Reset hunk                   |
| `<leader>hp`   | Preview hunk                 |
| `<leader>hb`   | Blame line                   |

## LSP
| Keys           | Action                       |
|----------------|------------------------------|
| `gd`           | Go to definition             |
| `gD`           | Go to declaration            |
| `gi`           | Go to implementation         |
| `gr`           | Find references              |
| `K`            | Hover docs                   |
| `<leader>lr`   | Rename symbol                |
| `<leader>la`   | Code action                  |
| `<leader>lf`   | Format file                  |
| `<leader>d`    | Show diagnostic popup        |
| `[d` / `]d`    | Prev / next diagnostic       |

## Save / quit
| Keys           | Action                       |
|----------------|------------------------------|
| `<leader>w`    | Save                         |
| `<leader>q`    | Quit                         |
| `<leader>wq`   | Save and quit                |
| `<leader>Q`    | Quit all, discard changes    |

## Terminal
| Keys           | Action                       |
|----------------|------------------------------|
| `<leader>t`    | Open terminal in split       |
| `<Esc>` (term) | Exit terminal mode           |
