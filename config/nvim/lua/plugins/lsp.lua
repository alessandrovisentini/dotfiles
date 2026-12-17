-- Drop the global gr* defaults so plain `gr` fires without a timeoutlen wait.
for _, lhs in ipairs { 'grr', 'gri', 'grn', 'gra', 'grt', 'grx' } do
  pcall(vim.keymap.del, 'n', lhs)
end

vim.api.nvim_create_autocmd('LspAttach', {
  group = vim.api.nvim_create_augroup('lsp-attach', { clear = true }),
  callback = function(event)
    local map = function(keys, func, desc, mode)
      mode = mode or 'n'
      vim.keymap.set(mode, keys, func, { buffer = event.buf, desc = 'LSP: ' .. desc })
    end

    map('gD', vim.lsp.buf.declaration, '[G]oto [D]eclaration')

    local builtin = require 'telescope.builtin'
    map('gd', builtin.lsp_definitions, '[G]oto [D]efinition')
    map('gr', builtin.lsp_references, '[G]oto [R]eferences')
    map('gI', builtin.lsp_implementations, '[G]oto [I]mplementation')
    map('gO', builtin.lsp_document_symbols, 'Open Document Symbols')
    map('gW', builtin.lsp_dynamic_workspace_symbols, 'Open Workspace Symbols')
    map('<leader>D', builtin.lsp_type_definitions, 'Type [D]efinition')
    map('<leader>rn', vim.lsp.buf.rename, '[R]e[n]ame')
    map('<leader>ca', vim.lsp.buf.code_action, '[C]ode [A]ction', { 'n', 'x' })

    -- Highlight the word under the cursor
    local client = vim.lsp.get_client_by_id(event.data.client_id)
    if client and client:supports_method('textDocument/documentHighlight', event.buf) then
      local highlight_augroup = vim.api.nvim_create_augroup('lsp-highlight', { clear = false })
      vim.api.nvim_create_autocmd({ 'CursorHold', 'CursorHoldI' }, {
        buffer = event.buf,
        group = highlight_augroup,
        callback = vim.lsp.buf.document_highlight,
      })

      vim.api.nvim_create_autocmd({ 'CursorMoved', 'CursorMovedI' }, {
        buffer = event.buf,
        group = highlight_augroup,
        callback = vim.lsp.buf.clear_references,
      })

      vim.api.nvim_create_autocmd('LspDetach', {
        group = vim.api.nvim_create_augroup('lsp-detach', { clear = true }),
        callback = function(event2)
          vim.lsp.buf.clear_references()
          vim.api.nvim_clear_autocmds { group = 'lsp-highlight', buffer = event2.buf }
        end,
      })
    end

    if client and client:supports_method('textDocument/inlayHint', event.buf) then
      map('<leader>th', function() vim.lsp.inlay_hint.enable(not vim.lsp.inlay_hint.is_enabled { bufnr = event.buf }) end, '[T]oggle Inlay [H]ints')
    end
  end,
})

---@type table<string, vim.lsp.Config>
local servers = {
  -- TypeScript up to 6, through its tsserver
  ts_ls = {
    init_options = {
      preferences = {
        importModuleSpecifierPreference = 'relative',
      },
    },
  },

  -- TypeScript 7 and later has no tsserver: the project's own tsc is the server
  tsgo = {
    cmd = function(dispatchers, config)
      return vim.lsp.rpc.start({ vim.fs.joinpath(config.root_dir, 'node_modules/.bin/tsc'), '--lsp', '--stdio' }, dispatchers)
    end,
    settings = {
      typescript = {
        preferences = {
          importModuleSpecifierPreference = 'relative',
        },
      },
    },
  },

  lua_ls = {
    on_init = function(client)
      if client.workspace_folders then
        local path = client.workspace_folders[1].name
        if path ~= vim.fn.stdpath 'config' and (vim.uv.fs_stat(path .. '/.luarc.json') or vim.uv.fs_stat(path .. '/.luarc.jsonc')) then return end
      end

      client.config.settings.Lua = vim.tbl_deep_extend('force', client.config.settings.Lua, {
        runtime = {
          version = 'LuaJIT',
          path = { 'lua/?.lua', 'lua/?/init.lua' },
        },
        workspace = {
          checkThirdParty = false,
          library = vim.list_extend(vim.api.nvim_get_runtime_file('', true), {
            '${3rd}/luv/library',
            '${3rd}/busted/library',
          }),
        },
      })
    end,
    ---@type lspconfig.settings.lua_ls
    settings = {
      Lua = {
        format = { enable = false },
      },
    },
  },

  -- Python types and navigation
  basedpyright = {
    settings = {
      basedpyright = {
        -- Import sorting is done by ruff
        disableOrganizeImports = true,
        analysis = { typeCheckingMode = 'standard' },
      },
    },
  },

  -- Python linting and quick fixes
  ruff = {
    -- Leave K to basedpyright
    on_attach = function(client) client.server_capabilities.hoverProvider = false end,
  },

  -- Obsidian links, backlinks and note completion
  markdown_oxide = {
    -- Vaults can be nested, so prefer the one nvim was opened in or is already using
    root_dir = function(bufnr, on_dir)
      local file = vim.api.nvim_buf_get_name(bufnr)
      local dirs = { vim.fn.getcwd() }
      for _, client in ipairs(vim.lsp.get_clients { name = 'markdown_oxide' }) do
        dirs[#dirs + 1] = client.root_dir
      end
      for _, dir in ipairs(dirs) do
        if vim.uv.fs_stat(dir .. '/.obsidian') and vim.fs.relpath(dir, file) then return on_dir(dir) end
      end
      -- Outside a vault, the git repo is the vault
      local vault = vim.fs.root(bufnr, '.obsidian') or vim.fs.root(bufnr, '.git')
      if vault then on_dir(vault) end
    end,
    -- Links to missing notes are shown in red instead, see markdown.lua
    handlers = { ['textDocument/publishDiagnostics'] = function() end },
  },
}

-- Formatters
local tools = { 'stylua', 'prettier' }

vim.pack.add {
  'https://github.com/neovim/nvim-lspconfig',
  'https://github.com/mason-org/mason.nvim',
  'https://github.com/mason-org/mason-lspconfig.nvim',
  'https://github.com/WhoIsSethDaniel/mason-tool-installer.nvim',
}

require('mason').setup {}

-- tsgo runs the project's own TypeScript, so Mason doesn't install it
local ensure_installed = vim.list_extend(vim.tbl_filter(function(name) return name ~= 'tsgo' end, vim.tbl_keys(servers)), tools)
require('mason-tool-installer').setup { ensure_installed = ensure_installed }

--- Returns the major version of the TypeScript installed in a project folder, or 0 without one.
local function typescript_major(root)
  local file = io.open(vim.fs.joinpath(root, 'node_modules/typescript/package.json'))
  if not file then return 0 end
  local ok, package = pcall(vim.json.decode, file:read '*a')
  file:close()
  return ok and tonumber(tostring(package.version):match '^(%d+)') or 0
end

-- Each project gets the TypeScript server that works with the TypeScript it installs. The project's folder is
-- found as nvim-lspconfig finds it.
for name, wanted in pairs { ts_ls = function(major) return major < 7 end, tsgo = function(major) return major >= 7 end } do
  local root_dir = vim.lsp.config[name].root_dir
  servers[name].root_dir = function(bufnr, on_dir)
    root_dir(bufnr, function(root)
      if wanted(typescript_major(root)) then on_dir(root) end
    end)
  end
end

for name, server in pairs(servers) do
  vim.lsp.config(name, server)
  vim.lsp.enable(name)
end
