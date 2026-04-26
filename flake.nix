{
  description = "Reusable Home Manager module for mutable dotfile symlinks";

  outputs = { self }: {
    homeManagerModules = rec {
      dotfile-symlinks = import ./modules/dotfile-symlinks.nix;
      default = dotfile-symlinks;
    };
  };
}
