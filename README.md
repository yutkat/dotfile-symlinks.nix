# dotfile-symlinks.nix

Reusable Home Manager module for linking a mutable dotfiles checkout with
`mkOutOfStoreSymlink`.

## Usage

Add this repository as a flake input.

```nix
{
  inputs.dotfile-symlinks.url = "github:<owner>/dotfile-symlinks.nix";

  outputs = { home-manager, dotfile-symlinks, ... }: {
    homeConfigurations.example = home-manager.lib.homeManagerConfiguration {
      modules = [
        dotfile-symlinks.homeManagerModules.default
        {
          dotfiles.symlinks = {
            enable = true;
            path = "/home/alice/dotfiles";
            sourceRoot = ./.;
            directories = [
              {
                source = ".config";
                ignore = [ "systemd" ];
              }
            ];
            files.".zshenv".source = ".zshenv";
          };
        }
      ];
    };
  };
}
```

## Options

`dotfiles.symlinks.path` is the mutable checkout path used as the symlink
source.

`dotfiles.symlinks.sourceRoot` is the evaluation-time source tree used to
enumerate directory entries.

`dotfiles.symlinks.directories` links the immediate children of each configured
directory.

`dotfiles.symlinks.files` links explicitly configured file or directory targets.
