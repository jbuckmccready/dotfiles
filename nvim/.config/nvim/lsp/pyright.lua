return {
    filetypes = { "python" },
    settings = {
        python = {
            analysis = {
                -- Ignore all files for analysis to exclusively use Ruff for linting
                ignore = { "*" },
            },
            -- This is the relative path to the python interpreter for the virtualenv
            pythonPath = vim.fn.has("win32") == 1 and ".venv/Scripts/python.exe" or ".venv/bin/python",
        },
        pyright = {
            diagnosticMode = "workspace",
        },
    },
}
