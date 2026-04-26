{ config, lib, ... }:

let
  cfg = config.dotfiles.symlinks;

  inherit (lib) mkEnableOption mkIf mkOption;
  inherit (lib.types) attrsOf bool listOf nullOr path str submodule;

  mkOutOfStoreSymlink = config.lib.file.mkOutOfStoreSymlink;

  mkDirectoryLinks = directory:
    let
      sourceRoot = directory.source;
      targetRoot =
        if directory.target == null then directory.source else directory.target;
      dirContents = builtins.readDir (cfg.sourceRoot + "/${sourceRoot}");
      entriesList =
        lib.attrsets.mapAttrsToList (name: type: { inherit name type; })
        dirContents;
      mappedList = lib.lists.map ({ name, type }:
        if lib.elem name directory.ignore then
          null
        else {
          name = "${targetRoot}/${name}";
          value = {
            source = mkOutOfStoreSymlink "${cfg.path}/${sourceRoot}/${name}";
            recursive = type == "directory";
          } // lib.optionalAttrs directory.force { force = true; };
        }) entriesList;
    in builtins.listToAttrs
    (lib.lists.filter (entry: entry != null) mappedList);

  directoryLinks = if cfg.sourceRoot == null then
    { }
  else
    lib.foldl' (acc: directory: acc // mkDirectoryLinks directory) { }
    cfg.directories;

  fileLinks = lib.mapAttrs (_target: file: {
    source = mkOutOfStoreSymlink "${cfg.path}/${file.source}";
    recursive = file.recursive;
    force = file.force;
  }) cfg.files;
in {
  options.dotfiles.symlinks = {
    enable = mkEnableOption "dotfile symlinks managed by Home Manager";

    path = mkOption {
      type = str;
      default = "${config.home.homeDirectory}/dotfiles";
      defaultText = lib.literalExpression ''
        "''${config.home.homeDirectory}/dotfiles"
      '';
      example = "/home/alice/dotfiles";
      description = ''
        Mutable dotfiles checkout used as the source for out-of-store symlinks.
      '';
    };

    sourceRoot = mkOption {
      type = nullOr path;
      default = null;
      example = lib.literalExpression "./.";
      description = ''
        Evaluation-time dotfiles source tree used to enumerate directories.
        Set this when `directories` is not empty.
      '';
    };

    directories = mkOption {
      type = listOf (submodule {
        options = {
          source = mkOption {
            type = str;
            example = ".config";
            description = ''
              Directory under `sourceRoot` to enumerate and link from `path`.
            '';
          };

          target = mkOption {
            type = nullOr str;
            default = null;
            example = ".config";
            description = ''
              Target directory under `$HOME`; defaults to `source`.
            '';
          };

          ignore = mkOption {
            type = listOf str;
            default = [ ];
            example = [ "systemd" ];
            description = "Entry names under `source` to skip.";
          };

          force = mkOption {
            type = bool;
            default = false;
            description = "Whether generated `home.file` entries use force.";
          };
        };
      });
      default = [ ];
      description = ''
        Directories whose immediate children should become `home.file` entries.
      '';
    };

    files = mkOption {
      type = attrsOf (submodule {
        options = {
          source = mkOption {
            type = str;
            example = ".zshenv";
            description = "Path under `path` to link from.";
          };

          recursive = mkOption {
            type = bool;
            default = false;
            description = "Whether Home Manager should link recursively.";
          };

          force = mkOption {
            type = bool;
            default = true;
            description = "Whether the generated `home.file` entry uses force.";
          };
        };
      });
      default = { };
      description = "Explicit `home.file` targets and their dotfiles sources.";
    };
  };

  config = mkIf cfg.enable {
    assertions = [{
      assertion = cfg.directories == [ ] || cfg.sourceRoot != null;
      message =
        "dotfiles.symlinks.sourceRoot must be set when directories is not empty.";
    }];

    home.file = directoryLinks // fileLinks;
  };
}
