#!/usr/bin/env nu
# Rewrite sources.json from the newest nvidia-sync in NVIDIA's apt repo.

const repo = "https://workbench.download.nvidia.com/stable/linux/debian"
const arches = { "x86_64-linux": "amd64", "aarch64-linux": "arm64" }

def latest [arch: string] {
  http get --raw $"($repo)/dists/default/proprietary/binary-($arch)/Packages"
  | split row "\n\n"
  | where ($it | str starts-with "Package: nvidia-sync\n")
  | each {|stanza|
      $stanza | lines | parse "{key}: {value}" | transpose -rd
    }
  | sort-by --natural Version
  | last
}

def main [] {
  let entries = $arches | items {|system, arch|
    let pkg = latest $arch
    { system: $system, filename: $pkg.Filename, sha256: $pkg.SHA256 }
  }
  # Filenames carry the upstream version with "~" written as "-".
  let version = $entries.0.filename | parse --regex 'nvidia-sync_(?<v>.+)_\w+\.deb' | get v.0
  let sources = $entries | reduce --fold { version: $version } {|e, acc|
    $acc | insert $e.system { url: $"($repo)/($e.filename)", sha256: $e.sha256 }
  }
  # CWD, not FILE_PWD: under `nix run .#update` this script lives in the store.
  $sources | to json --indent 2 | save --force sources.json
  print $"nvidia-sync ($version)"
}
