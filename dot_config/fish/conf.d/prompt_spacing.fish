# Blank line between a command's output and the next prompt, but not above the
# first prompt in a new pane or after clear (starship's add_newline is off).
function __prompt_spacing --on-event fish_postexec
    string match -qr '^\s*clear\b' -- $argv[1]; or echo
end
