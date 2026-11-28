function cpath
    realpath $argv[1] | pbcopy
    echo "Copied: "(realpath $argv[1])
end
