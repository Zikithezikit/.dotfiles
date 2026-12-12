function idf --description "Activate the newest installed ESP-IDF (also turns on ESP mode in nvim started from here)"
    # EIM writes one activate script per version: pick the highest (v6.1.1 over v6.1)
    set -l script (string join \n $HOME/.espressif/tools/activate_idf_v*.fish 2>/dev/null | sort -V | tail -1)
    if test -z "$script"
        echo "idf: no ESP-IDF installed (install one with eim)" >&2
        return 1
    end
    # The script assigns these with a bare `set`, which inside this function would make them local,
    # leaving ESP_IDF_VERSION empty and crashing idf.py. Pre-declared global, its `set` lands here.
    set -g IDF_VERSION
    set -g IDF_VERSION_MAJOR_MINOR
    # Its ~17 progress lines go to stdout; its errors still reach stderr
    source $script >/dev/null
    or return
    # The script makes idf.py a fish function only; on PATH it also works in nvim (:!, terminals, jobs)
    fish_add_path -gP $IDF_PATH/tools
    echo "ESP-IDF $IDF_VERSION ready"
end
