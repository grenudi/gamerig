# NOT VeilidChat (veilid.com/chat). Checked directly on their own site
# before writing this: "there are no official builds yet" and access to
# even the proof-of-concept is gated ("stay tuned for details on how to
# gain access"). Its actual source is on GitLab, not GitHub, and building
# it means cloning two separate repos and a Flutter+Rust+WASM dev toolchain
# — for an app the people making it say isn't ready. Not attempting that.
#
# What's here instead is `veilid` itself — the underlying peer-to-peer
# network framework VeilidChat is built on top of (Rust, "veilid-server" +
# CLI), which IS real and packaged in nixpkgs. This gets you a node capable
# of participating in the Veilid network — nothing with a chat interface to
# actually talk to anyone through, since that part doesn't exist publicly
# yet. Installed as a plain CLI tool, not a running service — nothing here
# starts a background daemon or opens a port; say so if you actually want
# `veilid-server` running as a systemd service once you have a reason to.
{ config, pkgs, lib, constants, ... }:

{
  environment.systemPackages = [
    pkgs.veilid
  ];
}
