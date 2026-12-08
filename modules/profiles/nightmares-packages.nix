{ pkgs, inputs, ... }:

let
  chatgptPkgs = import inputs.chatgpt-nixpkgs {
    system = pkgs.stdenv.hostPlatform.system;
    config.allowUnfree = true;
  };
  
  # Unsloth Desktop is newer than our main Nixpkgs pin. Reuse the
  # already-locked Nixpkgs revision used by Chaotic Nyx.
  unslothPkgs = import inputs.chaotic.inputs.nixpkgs {
    system = pkgs.stdenv.hostPlatform.system;
  };

  analysisPkgs = with pkgs; [
    binwalk
    ghidra
    radare2
    nasm
    wireshark
  ];
  
  in
{
  environment.systemPackages =
    (with pkgs; [
      obsidian
      # ludusavi
      godot
      proton-vpn
      github-desktop
      gh
      prismlauncher
      davinci-resolve
    ])
    ++ [
      chatgptPkgs.chatgpt
      unslothPkgs.unsloth-desktop
    ]
    ++ analysisPkgs;
}