return {
  {
    "nvim-treesitter/nvim-treesitter",
    branch = "main",
    lazy = false,
    build = ":TSUpdate",
    config = function()
      require("nvim-treesitter").setup({
        -- Directory to install parsers and queries to (prepended to `runtimepath` to have priority)
        install_dir = vim.fn.stdpath('data') .. '/site',
      })
      if vim.env.TREE_SITTER_LOGSTASH_PATH and vim.env.TREE_SITTER_LOGSTASH_PATH ~= "" then
        vim.api.nvim_create_autocmd('User', {
          pattern = 'TSUpdate',
          callback = function()
            require('nvim-treesitter.parsers').logstash = {
              install_info = {
                location = vim.env.TREE_SITTER_LOGSTASH_PATH, -- chemin local, pas d'URL
                files = { 'src/parser.c' },
                requires_generate_from_grammar = false,
              },
            }
          end,
        })
      end

      vim.treesitter.language.register('logstash', { 'logstash' })
      require('nvim-treesitter').install {
        "bash",
        "c",
        "css",
        "dockerfile",
        "gitignore",
        "go",
        "html",
        "java",
        "javascript",
        "json",
        "logstash",
        "lua",
        "markdown",
        "markdown_inline",
        "php",
        "python",
        "query",
        "regex",
        "ruby",
        "vim",
        "vimdoc",
        "yaml",
      }
      -- Automatically enable Treesitter highlighting for all regular buffers
      vim.api.nvim_create_autocmd({ "FileType", "BufReadPost", "BufNewFile" }, {
        callback = function(args)
          local bufnr = args.buf
          local bt = vim.bo[bufnr].buftype
          local ft = vim.bo[bufnr].filetype

          -- Skip special buffers
          if bt ~= "" then
            return
          end
          if ft == "" then
            return
          end

          pcall(vim.treesitter.start, bufnr)
          vim.wo.foldexpr = "v:lua.vim.treesitter.foldexpr()"
        end,
      })
    end,
  },
}
