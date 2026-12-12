# Cathedral Gothic — Fish Shell Theme & Prompt
# Palette: Obsidian, Antique Silver (#d8d0ca), Oxblood Crimson (#c93b47), Muted Pewter (#7c7580)

# ---- Syntax Highlighting Colors ----
set -g fish_color_normal d8d0ca
set -g fish_color_command e8e2dc --bold
set -g fish_color_keyword c94a56
set -g fish_color_quote d4b988
set -g fish_color_redirection b87da0
set -g fish_color_end 9e9692
set -g fish_color_error d94e5a --bold
set -g fish_color_param cfc7c0
set -g fish_color_comment 665f6b --italics
set -g fish_color_selection --background=7a1c24
set -g fish_color_operator c94a56
set -g fish_color_escape 8fb5bd
set -g fish_color_autosuggestion 5e5863
set -g fish_color_cwd b5ada8
set -g fish_color_user d8d0ca
set -g fish_color_host 9e9692
set -g fish_color_cancel d94e5a

# Pager completion colors
set -g fish_pager_color_progress 9e9692
set -g fish_pager_color_prefix c94a56 --bold
set -g fish_pager_color_completion d8d0ca
set -g fish_pager_color_description 7c7580
set -g fish_pager_color_selected_background --background=3b141a

# ---- Gothic Left Prompt ----
function fish_prompt
    set -l last_status $status

    # Leading cathedral cross (crimson on error, antique silver on success)
    if test $last_status -eq 0
        set_color b5ada8
        echo -n "✠ "
    else
        set_color d94e5a --bold
        echo -n "✠ "
    end

    # Current directory in bright engraved silver
    set_color e8e2dc --bold
    echo -n (prompt_pwd)

    # Git branch & dirty state
    if command -sq git
        set -l branch (git symbolic-ref --short HEAD 2>/dev/null; or git rev-parse --short HEAD 2>/dev/null)
        if test -n "$branch"
            set_color 6e6670
            echo -n " · "
            set_color c94a56
            echo -n "† $branch"
            set -l dirty (git status --porcelain 2>/dev/null | head -n 1)
            if test -n "$dirty"
                set_color d4b988
                echo -n " *"
            end
        end
    end

    # Prompt arrow
    if test $last_status -eq 0
        set_color 9e9692
        echo -n " › "
    else
        set_color d94e5a
        echo -n " [$last_status] › "
    end
    set_color normal
end

# ---- Subtle Right Prompt (time) ----
function fish_right_prompt
    set_color 5e5863
    echo -n (date "+%H:%M")
    set_color normal
end
