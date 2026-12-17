function update_ci_watch_async \
        --description 'Ensure the current repository CI watcher is running'

    set -l worker "$HOME/.local/bin/ci-watch"
    test -x "$worker"; or return 0

    command -q git; or return 0

    set -l gitdir (command git rev-parse \
        --path-format=absolute --git-common-dir 2>/dev/null)
    or return 0

    set -l mode (command git config --get ciwatch.branch 2>/dev/null)
    if test -z "$mode"
        set mode auto
    end

    contains -- "$mode" auto dev main; or return 0

    command "$worker" "$mode" \
        </dev/null >>"$gitdir/ci-watch-$mode.log" 2>&1 &

    set -l worker_pid $last_pid
    disown "$worker_pid"
end
