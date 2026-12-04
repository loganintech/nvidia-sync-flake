{
  description = "NVIDIA Sync (DGX Spark connector), repackaged from NVIDIA's .deb";

  inputs.nixpkgs.url = "github:NixOS/nixpkgs/nixos-unstable";

  outputs = { self, nixpkgs }:
    let
      systems = [ "x86_64-linux" "aarch64-linux" ];
      forAll = f: nixpkgs.lib.genAttrs systems (system:
        f (import nixpkgs { inherit system; config.allowUnfree = true; }));
    in
    {
      overlays.default = final: _: { nvidia-sync = final.callPackage ./package.nix { }; };

      packages = forAll (pkgs: rec {
        nvidia-sync = pkgs.callPackage ./package.nix { };
        default = nvidia-sync;
      });

      apps = forAll (pkgs: {
        update = {
          type = "app";
          program = toString (pkgs.writeShellScript "nvidia-sync-update"
            ''exec ${pkgs.lib.getExe pkgs.nushell} ${./update.nu} "$@"'');
        };
      });

      formatter = forAll (pkgs: pkgs.nixpkgs-fmt);
    };
}
