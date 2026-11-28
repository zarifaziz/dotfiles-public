function fish_user_key_bindings
    # Execute this once per mode that emacs bindings should be used in
    fish_default_key_bindings -M insert

    # Then execute the vi-bindings so they take precedence when there's a conflict.
    # Without --no-erase fish_vi_key_bindings will default to
    # resetting all bindings.
    # The argument specifies the initial mode (insert, "default" or visual).
    fish_vi_key_bindings --no-erase insert

    # vi insert mode consumes ESC before alt+backspace (\e\x7f) can be handled
    bind -M insert \e\x7f backward-kill-word
    bind -M insert \eb backward-kill-word
end
