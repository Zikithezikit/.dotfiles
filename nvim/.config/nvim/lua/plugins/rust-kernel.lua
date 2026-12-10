-- ~/Projects/rustk/rust-kernel: the boot code is NASM, but nvim detects every .asm as GNU as.
-- Rust needs nothing here: the repo's rust-toolchain.toml and .cargo/config.toml set up rust-analyzer.
vim.filetype.add({ pattern = { [".*/rust%-kernel/.*%.asm"] = "nasm" } })

return {
  {
    "nvim-treesitter/nvim-treesitter",
    opts = { ensure_installed = { "nasm", "make", "linkerscript" } },
  },
}
