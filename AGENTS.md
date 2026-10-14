# AGENTS.md

This file is currently meant to bootstrap the project and can be replaced when bootstrapping is done.

## Project Purpose

The intent of this project is to create a current, modern, fully featureful version of the Linux kernel that incorporates all vendored features into current mainline Linux.  We will start with specifically targeting the ugoos-AM6B+ and then expand to other boards with the same chipset.

A problem with many vendored kernels is that they stem from often very old forks of the linux kernel for android that were never merged into mainline linux. This therefore presents a challenge. The hope is that we can successfully trace, or reverse engineer the traceability of the unique vendored parts of the kernel source that enable the chip's custom features, and port them over to modern Linux.

One way to do this is find a common base for the two trees and then rebasing along the mainline Linux kernel tree, addressing incompatibilities as we go. Another way is to analyze the code and simply port it to modern standards.

It is unlikely that the tree we build will result in submission to mainline Linux, but in the event that we do, I'd like to maintain as best as possible, the contribution standards of the mainline kernel, including the appropriate level of commit atomicity, documentation, backwards compatibility, safety, and coding conventions.

We will likely need a development environment. I probably recommend a Docker or Colima VM that replicates the vendored build environment, which is probably a cross-compile using buildroot or other similar tool. At times, vendor gives us multiple options and we should pick the most suitable one. There may also be u-boot, dts, or other bootloader pieces to take into consideration.

## Environment

Use envrc, flake.nix, and other normal project conventions to contain this environment. Create the VM as necessary and make it low-overhead, low-risk, and simple for the agent to interact with the build environment.

Work autonomously. Stop at major checkpoints to give status updates and human input. Any minor updates worthy of concurrent human review can be written to STATUS.md. If you use it, keep STATUS.md tidy and to the point with current and relevant information. Feedback will be inserted into STATUS.md or communicated as steering in chat.


