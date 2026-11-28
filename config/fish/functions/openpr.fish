function openpr --description "Open GitHub PR for current branch"
    set -l branch (git branch --show-current)

    if test -z "$branch"
        echo "Error: Not on a branch" >&2
        return 1
    end

    # Single API round-trip: grab the URL (and a bit of info) in one shot.
    set -l pr_info (gh pr view --json url,title,number,state 2>/dev/null)

    if test $status -eq 0 -a -n "$pr_info"
        # PR exists. We already have the URL — open it directly instead of
        # `gh pr view --web`, which would make a second (redundant) API call.
        set -l fields (echo $pr_info | jq -r '.number, .state, .title, .url')
        echo "Opening PR #$fields[1] ($fields[2]): $fields[3]"
        open $fields[4] 2>/dev/null || echo "Visit: $fields[4]"
    else
        # No PR exists - open compare page for creating a new PR (no API call).
        set -l remote_url (git remote get-url origin)
        set -l repo (echo $remote_url | sed 's/\.git$//' | sed 's|.*github.com[:/]||' | sed 's|^https://||' | sed 's|^git@github.com:||')
        set -l base (git config branch.$branch.github-pr-base-branch 2>/dev/null)
        if test -n "$base"
            set base (echo $base | sed 's|.*#||')
        else
            set base main
        end

        set -l compare_url "https://github.com/$repo/compare/$base...$branch"
        echo "No PR found. Opening compare page:"
        echo $compare_url
        open $compare_url 2>/dev/null || echo "Visit: $compare_url"
    end
end
