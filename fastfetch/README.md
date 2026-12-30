# milkyway-fetch

fastfetch in the look of milkyway-shell: the galaxy of the shell and glass-like
cards, in the colours of the current wallpaper.

Needs `python3`, `fastfetch` and a Nerd Font (Ghostty and kitty bring the icons themselves).

    mkdir -p ~/.local/bin
    ln -s ~/.config/quickshell/milkyway-shell/fastfetch/milkyway-fetch ~/.local/bin/
    echo "alias fastfetch=milkyway-fetch" >> ~/.zshrc     # or ~/.bashrc

If the command is not found, `~/.local/bin` is not on your PATH. Put this above the alias:

    export PATH="$HOME/.local/bin:$PATH"

To greet you in every new terminal, add this to the end of `~/.zshrc` (zsh only):

    if [[ -o interactive && -t 1 && -z $TMUX && $TERM != (linux|dumb) && $MILKYWAY_FETCH_TTY != $TTY ]] && (( $+commands[milkyway-fetch] )); then
        export MILKYWAY_FETCH_TTY=$TTY
        milkyway-fetch
    fi

- The logo is a real picture where the terminal can show one (Ghostty, kitty), and is
  drawn from characters elsewhere, such as in tmux or over ssh. Windows below 98x32 get a compact card with a
  smaller galaxy, those narrower than 78 columns no galaxy.
- Light and dark terminals are recognised by their background.
- Rows that do not apply (battery, music, a separate /home) are left out.
- Without milkyway-shell it runs in the default colours. Arguments go on to fastfetch.
- Your own `~/.config/fastfetch/config.jsonc` is not touched: `command fastfetch` still uses it.
- Drawings are kept in `~/.cache/milkyway-fetch`, the last 12 of them.

| Variable | Value |
|---|---|
| `MILKYWAY_FETCH_LOGO` | `image`, `blocks` or `none` |
| `MILKYWAY_FETCH_LANG` | `hu` or `en` |
| `MILKYWAY_FETCH_ACCENT` | `"#RRGGBB,#RRGGBB"` |
