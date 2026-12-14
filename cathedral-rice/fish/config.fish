if test -f /usr/share/cachyos-fish-config/cachyos-config.fish
    source /usr/share/cachyos-fish-config/cachyos-config.fish
else
    function fish_greeting
        if command -sq fastfetch
            fastfetch
        end
    end
end

if test -d "$HOME/.opencode/bin"
    fish_add_path "$HOME/.opencode/bin"
end

# hyper-spikes — Fish theme & prompt
for dir in "$HOME/hyper-spikes" "$HOME/dotfiles"
    if test -f "$dir/cathedral-rice/fish/cathedral-theme.fish"
        source "$dir/cathedral-rice/fish/cathedral-theme.fish"
        break
    end
end
