{
  description = "dotfiles";

  inputs = {
    # Use `github:NixOS/nixpkgs/nixpkgs-26.05-darwin` to use Nixpkgs 26.05.
    nixpkgs.url = "github:NixOS/nixpkgs/nixpkgs-26.05-darwin";
    # Use `github:nix-darwin/nix-darwin/nix-darwin-26.05` to use Nixpkgs 26.05.
    nix-darwin.url = "github:nix-darwin/nix-darwin/nix-darwin-26.05";
    nix-darwin.inputs.nixpkgs.follows = "nixpkgs";

    home-manager.url = "github:nix-community/home-manager/release-26.05";
    home-manager.inputs.nixpkgs.follows = "nixpkgs";

    nix-homebrew.url = "github:zhaofengli/nix-homebrew";

    # Linux only: newer herdr, Pi, Claude Code, Codex and rtk than the stable branch has,
    # close to what Homebrew gives the Mac.
    nixpkgs-unstable.url = "https://channels.nixos.org/nixpkgs-unstable/nixexprs.tar.xz";
  };

  outputs = inputs@{ self, nix-darwin, nix-homebrew, home-manager, nixpkgs, nixpkgs-unstable }:
    let
      # The one username line to change if this isn't your machine.
      # bootstrap.sh offers to rewrite this for you if your macOS username differs.
      user = "toy";

      # Ubuntu on WSL2: the username comes from the environment (needs --impure), so there
      # is nothing to edit. A pure evaluation, as in CI, falls back to a placeholder.
      linux = "x86_64-linux";
      envUser = builtins.getEnv "USER";
      wslUser = if envUser == "" then "wsl" else envUser;
    in
    {
      darwinConfigurations."mac" = nix-darwin.lib.darwinSystem {
        specialArgs = { inherit user; };
        modules = [
          ./configuration.nix
          nix-homebrew.darwinModules.nix-homebrew
          home-manager.darwinModules.home-manager
          {
            home-manager.useGlobalPkgs = true;
            home-manager.useUserPackages = true;
            home-manager.extraSpecialArgs = { inherit user; };
            home-manager.users.${user} = import ./home.nix;
            # ~/.zshrc, ~/.gitconfig and ~/.vimrc already exist as plain
            # files on a machine being migrated to this repo. Without this, the
            # first switch fails instead of adopting them; with it, home-manager
            # renames the pre-existing file to "<name>.hm-backup" before symlinking.
            home-manager.backupFileExtension = "hm-backup";
          }
        ];
      };

      homeConfigurations."wsl" = home-manager.lib.homeManagerConfiguration {
        pkgs = nixpkgs.legacyPackages.${linux};
        extraSpecialArgs = {
          user = wslUser;
          unstable = import nixpkgs-unstable { system = linux; config.allowUnfree = true; };
        };
        modules = [ ./home.nix ./wsl.nix ];
      };

      # So bootstrap.sh and rebuild.sh use the locked home-manager.
      packages.${linux}.home-manager = home-manager.packages.${linux}.default;
    };
}
