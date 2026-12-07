{
  description = "A flake for clash-finite";
  nixConfig = {
    extra-substituters = [ "https://clash-lang.cachix.org" ];
    extra-trusted-public-keys = [ "clash-lang.cachix.org-1:/2N1uka38B/heaOAC+Ztd/EWLmF0RLfizWgC5tamCBg=" ];
  };
  inputs = {
    nixpkgs.url = "github:NixOS/nixpkgs?ref=nixpkgs-unstable";
    flake-utils.url = "github:numtide/flake-utils";
    nix-filter.url = "github:numtide/nix-filter";
    clash-compiler = { url = "github:clash-lang/clash-compiler"; flake = false; };
    ghc-tcplugin-api = { url = "github:sheaf/ghc-tcplugin-api"; flake = false; };
    ghc-typelits-natnormalise = { url = "github:clash-lang/ghc-typelits-natnormalise"; flake = false; };
    ghc-typelits-knownnat = { url = "github:clash-lang/ghc-typelits-knownnat"; flake = false; };
    ghc-typelits-extra = { url = "github:clash-lang/ghc-typelits-extra"; flake = false; };
  };
  outputs =
  { self
  , nixpkgs
  , flake-utils
  , nix-filter
  , clash-compiler
  , ghc-tcplugin-api
  , ghc-typelits-natnormalise
  , ghc-typelits-knownnat
  , ghc-typelits-extra
  , ...
  }: flake-utils.lib.eachDefaultSystem (system:
       let pkgs = nixpkgs.legacyPackages.${system};
           ghcVersions = [ "ghc967" "ghc984" "ghc9103" "ghc9124" ];
           defaultGhcVersion = "ghc9124";
           src = nix-filter.lib {
             root = self;
             exclude = [
               (nix-filter.lib.matchExt "nix")
               "flake.lock"
             ];
           };

           inherit (pkgs) lib;
           inherit (pkgs.haskell.lib) dontCheck doJailbreak overrideCabal markUnbroken;

           overlay = final: prev: {
             clash-prelude = dontCheck (prev.callCabal2nix "clash-prelude"
               (clash-compiler + "/clash-prelude") {});
             clash-prelude-hedgehog = dontCheck (prev.callCabal2nix "clash-prelude-hedgehog"
               (clash-compiler + "/clash-prelude-hedgehog") {});
             clash-lib = dontCheck (prev.callCabal2nix "clash-lib"
               (clash-compiler + "/clash-lib") {});
             clash-ghc = dontCheck (prev.callCabal2nix "clash-ghc"
               (clash-compiler + "/clash-ghc") {});
             ghc-tcplugin-api = dontCheck (prev.callCabal2nix "ghc-tcplugin-api"
               ghc-tcplugin-api {});
             ghc-typelits-natnormalise = dontCheck (prev.callCabal2nix "ghc-typelits-natnormalise"
               ghc-typelits-natnormalise {});
             ghc-typelits-knownnat = dontCheck (prev.callCabal2nix "ghc-typelits-knownnat"
               ghc-typelits-knownnat {});
             ghc-typelits-extra = dontCheck (prev.callCabal2nix "ghc-typelits-extra"
               ghc-typelits-extra {});
             clash-finite = prev.callCabal2nix "clash-finite" src {};
           };

           makeOverlay = compilerVersion:
             pkgs.haskell.packages.${compilerVersion}.extend overlay;

           overlays = nixpkgs.lib.attrsets.genAttrs ghcVersions makeOverlay;

           makeDevShell = compilerVersion:
             with overlays.${compilerVersion};
             shellFor {
               name = compilerVersion;
               packages = p: [ p.clash-finite ];
               nativeBuildInputs = [ cabal-install ];
             };

           shells = pkgs.lib.attrsets.genAttrs ghcVersions makeDevShell;
       in {
         devShells = shells // { default = shells.${defaultGhcVersion}; };
       });
}
