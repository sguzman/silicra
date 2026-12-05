{
  description = "Silicra hardware engineering lab";
  inputs.nixpkgs.url = "github:NixOS/nixpkgs/64ac961a07ffd23b52f06ae9f6e6fc84dad7906e";
  outputs = { self, nixpkgs }:
    let
      systems = [ "x86_64-linux" "aarch64-linux" ];
      eachSystem = nixpkgs.lib.genAttrs systems;
    in {
      devShells = eachSystem (system:
        let
          pkgs = import nixpkgs { inherit system; };
          core = with pkgs; [ bash coreutils jq iverilog verilator yosys ngspice rustc cargo ];
        in {
          ci = pkgs.mkShell { packages = core; };
          default = pkgs.mkShell { packages = core ++ [ pkgs.kicad pkgs.gtkwave ]; };
        });
    };
}
