# Terminal title: just the program, no directory. "fish" at the prompt, the
# command's name (e.g. "nvim") while one runs. Rex shows it on tabs and pane
# headers once Prefer Generated Titles is off (chezmoi script 17-rex-settings).
function fish_title
    if set -q argv[1]
        string split -f1 ' ' -- $argv[1]
    else
        status current-command
    end
end
