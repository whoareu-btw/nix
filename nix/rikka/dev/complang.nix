{ pkgs, ... }:

{
  environment.systemPackages = with pkgs; [
    nasm
    gcc
    rustc
    cargo
    rust-analyzer
    clang
    clang-tools
    python315
    pyright
    lua
    lua-language-server
    bash-language-server
    nixd
    openjdk25
    jdt-language-server
    ruby_4_0
    rubyPackages.solargraph
  ];
}
